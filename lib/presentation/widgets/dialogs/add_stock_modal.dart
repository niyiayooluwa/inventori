/// {@template add_stock_dialog_file}
/// Provides a dialog widget to add inventory stock for a specific product.
///
/// Layer: **Presentation**
///
/// This file defines the [AddStockDialog], which captures user input for adding
/// new stock quantities to an existing product. It validates input locally and
/// delegates the actual stock addition to the domain layer via `inventoryUseCasesProvider`.
///
/// Responsibilities:
///   - Present form fields for quantity, cost price, and optional expiry date.
///   - Validate user inputs (e.g., ensuring quantity and cost are > 0).
///   - Convert user-friendly currency values (Naira) to storage format (Kobo).
///   - Call the inventory usecase to persist the new stock level.
///
/// Relationships:
///   - Reads [authProvider] to determine which user is recording the stock.
///   - Reads [inventoryUseCasesProvider] to execute the domain logic.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/data/models/product_model.dart';

/// {@template add_stock_dialog}
/// A dialog widget for adding stock to a specific product.
///
/// Pattern: **ConsumerStatefulWidget**
///
/// This widget needs to be stateful to manage text editing controllers for the
/// input fields. It extends [ConsumerStatefulWidget] to read Riverpod providers
/// for authentication and usecase execution.
///
/// What it manages:
///   - Three [TextEditingController] instances for form inputs.
///   - Form validation logic.
///   - Asynchronous submission flow.
///
/// What it does NOT do:
///   - It does not directly write to the database.
///   - It does not update the global product list state (handled by the usecase/repository).
///
/// Gotchas:
///   - Cost price is displayed in Naira but passed to the usecase in Kobo.
///   - Date formatting is not strictly validated beyond string passing, relying
///     on the backend or usecase to parse 'YYYY-MM-DD'.
/// {@endtemplate}
class AddStockDialog extends ConsumerStatefulWidget {
  /// The product to which stock will be added.
  /// Used to prepopulate default values and to identify the target product.
  final ProductModel product;

  /// Creates an [AddStockDialog].
  ///
  /// Requires the [product] model to add stock to.
  ///
  /// Parameters:
  ///   [key] - Optional widget key.
  ///   [product] - Required [ProductModel] representing the target product.
  const AddStockDialog({super.key, required this.product});

  @override
  ConsumerState<AddStockDialog> createState() => _AddStockDialogState();
}

class _AddStockDialogState extends ConsumerState<AddStockDialog> {
  /// Controller for the quantity input field.
  final _quantityController = TextEditingController();
  
  /// Controller for the unit cost price input field (in Naira).
  final _costPriceController = TextEditingController();
  
  /// Controller for the optional expiry date input field.
  final _expiryDateController = TextEditingController();

  /// Initializes state and prepopulates the cost price field.
  ///
  /// Returns: void.
  ///
  /// Throws: Nothing.
  ///
  /// NOTE: We divide the product's `costPrice` (stored in Kobo) by 100 to show
  ///       the Naira equivalent to the user.
  @override
  void initState() {
    super.initState();
    // Default to current cost price in Naira.
    // toStringAsFixed(0) drops decimal places, which is typical for Naira values here.
    _costPriceController.text = (widget.product.costPrice / 100).toStringAsFixed(0);
  }

  /// Cleans up resources when the dialog is dismissed.
  ///
  /// NOTE: Disposing of controllers is crucial to prevent memory leaks, especially
  ///       in dialogs which are frequently created and destroyed.
  @override
  void dispose() {
    _quantityController.dispose();
    _costPriceController.dispose();
    _expiryDateController.dispose();
    super.dispose();
  }

  /// Validates inputs and submits the stock addition to the domain layer.
  ///
  /// Parses text inputs into numeric types. If valid, reads the current user
  /// from the auth provider and calls `addStock` on the inventory usecase.
  /// Shows success or error toasts based on the result and dismisses the dialog.
  ///
  /// Returns: void (Future).
  ///
  /// Throws: Nothing directly, any exceptions from the usecase should be caught
  ///         or handled safely by the usecase itself returning false.
  void _submit() async {
    // Parse inputs, defaulting to 0 on failure to trigger validation error.
    final quantity = double.tryParse(_quantityController.text) ?? 0;
    final costPrice = int.tryParse(_costPriceController.text) ?? 0;
    final expiryDate = _expiryDateController.text;

    // Client-side validation: must add > 0 stock with a valid > 0 cost price.
    if (quantity <= 0 || costPrice <= 0) {
      ShadToaster.of(context).show(
        const ShadToast.destructive(
          title: Text('Validation Error'),
          description: Text('Please enter a valid quantity and cost price.'),
        ),
      );
      return;
    }

    // Determine who is recording this stock addition.
    final user = ref.read(authProvider).user;
    if (user == null) return; // Silent fail if somehow unauthenticated.

    final usecases = ref.read(inventoryUseCasesProvider);
    
    // Delegate to the domain layer.
    // Note: We multiply costPrice by 100 here to convert Naira back to Kobo before saving.
    final success = await usecases.addStock(
      productId: widget.product.id!,
      quantityAdded: quantity,
      costPerUnit: costPrice * 100, // Kobo
      expiryDate: expiryDate.isEmpty ? null : expiryDate,
      recordedBy: user.id!,
    );

    // Ensure dialog is still open before interacting with UI.
    if (mounted) {
      if (success) {
        ShadToaster.of(context).show(
          const ShadToast(description: Text('Stock added successfully!')),
        );
        // Pop true to indicate success to the caller.
        Navigator.of(context).pop(true);
      } else {
        ShadToaster.of(context).show(
          const ShadToast.destructive(description: Text('Failed to add stock')),
        );
      }
    }
  }

  /// Builds the dialog interface.
  ///
  /// Parameters:
  ///   [context] - The build context.
  ///
  /// Returns: An [AlertDialog] containing a form for stock addition.
  ///
  /// Throws: Nothing.
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add Stock: ${widget.product.name}'),
      // SingleChildScrollView ensures the dialog is scrollable when keyboard appears.
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ShadInput(controller: _quantityController, placeholder: const Text('Quantity Added'), keyboardType: TextInputType.number),
            const SizedBox(height: 8),
            ShadInput(controller: _costPriceController, placeholder: const Text('Cost Per Unit (₦)'), keyboardType: TextInputType.number),
            const SizedBox(height: 8),
            // Expiry date is text input; ideally should be a date picker in the future.
            ShadInput(controller: _expiryDateController, placeholder: const Text('Expiry Date (YYYY-MM-DD) - Optional')),
          ],
        ),
      ),
      actions: [
        ShadButton.outline(
          // Pop false to indicate cancellation.
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ShadButton(
          onPressed: _submit,
          child: const Text('Save Stock'),
        ),
      ],
    );
  }
}
