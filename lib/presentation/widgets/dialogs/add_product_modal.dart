/// {@template add_product_dialog_file}
/// Provides a dialog widget to create a new product in the inventory.
///
/// Layer: **Presentation**
///
/// This file defines the [AddProductDialog], which renders a form for defining
/// the fundamental properties of a new product (name, unit, pricing, threshold).
/// It handles local validation and converts presentation-friendly values (like Naira)
/// into storage-friendly values (like Kobo) before delegating the creation
/// to the domain repository.
///
/// Responsibilities:
///   - Capture user input for a new product.
///   - Validate required fields and constraints (e.g., prices must be > 0).
///   - Convert user inputs into a [ProductModel].
///   - Interact with [productRepositoryProvider] to save the product.
///
/// Relationships:
///   - Reads [productRepositoryProvider] from the provider layer.
///   - Instantiates [ProductModel] from the domain layer.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/data/models/product_model.dart';

/// {@template add_product_dialog}
/// A dialog widget for creating a new product.
///
/// Pattern: **ConsumerStatefulWidget**
///
/// This widget needs to be stateful to manage text editing controllers for the
/// product attributes. It extends [ConsumerStatefulWidget] to gain access to
/// the Riverpod `ref` for repository reading.
///
/// What it manages:
///   - Five [TextEditingController] instances for form fields.
///   - Form validation and conversion logic.
///   - Asynchronous submission to the repository.
///
/// What it does NOT do:
///   - It does not automatically refresh the product list (this is usually handled
///     by Riverpod providers invalidating or refreshing on success).
///   - It does not generate the product ID (the database/backend handles this).
///
/// Gotchas:
///   - Prices are inputted in Naira but stored in Kobo.
///   - The new product is initialized with a `currentQty` of 0.0. Stock must be
///     added separately using the `AddStockDialog`.
/// {@endtemplate}
class AddProductDialog extends ConsumerStatefulWidget {
  /// Creates an [AddProductDialog].
  ///
  /// Parameters:
  ///   [key] - Optional widget key.
  const AddProductDialog({super.key});

  @override
  ConsumerState<AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends ConsumerState<AddProductDialog> {
  /// Controller for the product's human-readable name.
  final _nameController = TextEditingController();
  
  /// Controller for the product's unit of measurement (e.g., "piece", "kg").
  final _unitController = TextEditingController();
  
  /// Controller for the product's wholesale cost price in Naira.
  final _costPriceController = TextEditingController();
  
  /// Controller for the product's retail selling price in Naira.
  final _sellingPriceController = TextEditingController();
  
  /// Controller for the low stock alert threshold quantity.
  final _lowStockController = TextEditingController();

  /// Cleans up text controllers when the dialog is dismissed.
  ///
  /// NOTE: Disposing controllers is critical in a dialog to prevent memory leaks.
  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    _costPriceController.dispose();
    _sellingPriceController.dispose();
    _lowStockController.dispose();
    super.dispose();
  }

  /// Validates inputs and creates a new product via the repository.
  ///
  /// Extracts values from the text controllers, verifies they are not empty
  /// or invalid, and constructs a new [ProductModel]. It then uses the
  /// [productRepositoryProvider] to save the product to the data layer.
  ///
  /// Returns: void (Future).
  ///
  /// Throws: May throw if the repository call fails. Currently, errors from the
  ///         repository are not explicitly caught here, which may result in an
  ///         unhandled exception if the database operation fails.
  ///
  /// NOTE: Both prices are multiplied by 100 to convert from Naira to Kobo,
  ///       which prevents floating-point rounding errors in the database.
  void _submit() async {
    // Read and trim inputs.
    final name = _nameController.text.trim();
    final unit = _unitController.text.trim();
    
    // Parse numeric fields, defaulting to 0 on invalid input to fail validation.
    final costPrice = int.tryParse(_costPriceController.text) ?? 0;
    final sellingPrice = int.tryParse(_sellingPriceController.text) ?? 0;
    final lowStock = double.tryParse(_lowStockController.text) ?? 0;

    // Client-side validation: ensure text fields are not empty and prices are > 0.
    if (name.isEmpty || unit.isEmpty || costPrice <= 0 || sellingPrice <= 0) {
      ShadToaster.of(context).show(
        const ShadToast.destructive(
          title: Text('Validation Error'),
          description: Text('Please fill all fields with valid data.'),
        ),
      );
      return;
    }

    final repo = ref.read(productRepositoryProvider);
    
    // Construct the domain model. We intentionally omit the `id` field since
    // it will be assigned by the backend or local database.
    final product = ProductModel(
      name: name,
      unit: unit,
      costPrice: costPrice * 100, // store as kobo
      sellingPrice: sellingPrice * 100, // store as kobo
      currentQty: 0.0, // New products always start with zero stock.
      lowStockThreshold: lowStock,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
    );

    // Persist the product to the database.
    await repo.createProduct(product);
    
    // Ensure the dialog is still open before displaying the toast and popping.
    if (mounted) {
      ShadToaster.of(context).show(
        const ShadToast(description: Text('Product added successfully!')),
      );
      // Return true to the caller to indicate successful creation.
      Navigator.of(context).pop(true);
    }
  }

  /// Builds the dialog interface.
  ///
  /// Parameters:
  ///   [context] - The build context.
  ///
  /// Returns: An [AlertDialog] containing a form for new product details.
  ///
  /// Throws: Nothing.
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add New Product'),
      // SingleChildScrollView ensures the dialog is scrollable when keyboard appears.
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ShadInput(controller: _nameController, placeholder: const Text('Product Name')),
            const SizedBox(height: 8),
            ShadInput(controller: _unitController, placeholder: const Text('Unit (e.g. piece, kg)')),
            const SizedBox(height: 8),
            ShadInput(controller: _costPriceController, placeholder: const Text('Cost Price (₦)'), keyboardType: TextInputType.number),
            const SizedBox(height: 8),
            ShadInput(controller: _sellingPriceController, placeholder: const Text('Selling Price (₦)'), keyboardType: TextInputType.number),
            const SizedBox(height: 8),
            ShadInput(controller: _lowStockController, placeholder: const Text('Low Stock Threshold (Quantity)'), keyboardType: TextInputType.number),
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
          child: const Text('Save Product'),
        ),
      ],
    );
  }
}
