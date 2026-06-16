/// {@template sale_details_dialog_file}
/// Provides a dialog widget to display the details of a specific sale.
///
/// Layer: **Presentation**
///
/// This file contains the [SaleDetailsDialog] which is used to view the granular
/// line items of a completed sale transaction. It fetches the detailed items
/// asynchronously using the [salesRepositoryProvider] and displays them in a list.
///
/// Responsibilities:
///   - Display high-level sale information (e.g., Sale ID).
///   - Fetch associated [SaleLineItemModel]s from the repository.
///   - Render the line items in a scrollable list with calculated totals.
///
/// Relationships:
///   - Reads [salesRepositoryProvider] from the providers layer to access data.
///   - Uses [SaleModel] and [SaleLineItemModel] from the domain/data layer.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/data/models/sale_line_item_model.dart';
import 'package:inventori/data/models/sale_model.dart';

/// {@template sale_details_dialog}
/// A dialog widget that displays the details of a specific sale.
///
/// Pattern: **ConsumerStatefulWidget**
///
/// This widget needs to be stateful to manage the local `_isLoading` and `_items`
/// state while it fetches data from the repository on mount. It extends
/// [ConsumerStatefulWidget] to gain access to the Riverpod `ref` for repository reading.
///
/// What it manages:
///   - Asynchronous fetching of sale line items.
///   - Local loading state while fetching.
///   - Rendering of the fetched line items.
///
/// What it does NOT do:
///   - It does not modify or delete sale records.
///   - It does not perform any global state mutations.
///
/// Gotchas:
///   - The dialog assumes `sale.id` is non-null. If `sale.id` is null, the query
///     might fail or throw.
/// {@endtemplate}
class SaleDetailsDialog extends ConsumerStatefulWidget {
  /// The sale model containing details of the sale to display.
  /// Used to identify which sale to fetch line items for.
  final SaleModel sale;

  /// Creates a [SaleDetailsDialog].
  ///
  /// Requires a [sale] object to display its details.
  ///
  /// Parameters:
  ///   [key] - Optional widget key.
  ///   [sale] - Required [SaleModel] instance containing the sale ID.
  const SaleDetailsDialog({super.key, required this.sale});

  @override
  ConsumerState<SaleDetailsDialog> createState() => _SaleDetailsDialogState();
}

class _SaleDetailsDialogState extends ConsumerState<SaleDetailsDialog> {
  /// Holds the fetched list of line items for the sale.
  /// Initially empty until [_loadItems] completes.
  List<SaleLineItemModel> _items = [];

  /// Tracks the loading status to show a [CircularProgressIndicator].
  /// Defaults to true because we immediately start fetching on init.
  bool _isLoading = true;

  /// Initializes the state and starts the data fetching process.
  ///
  /// Returns: void.
  ///
  /// Throws: Nothing.
  ///
  /// NOTE: We kick off [_loadItems] here rather than building a FutureBuilder
  ///       to keep state management simple and explicit within the widget.
  @override
  void initState() {
    super.initState();
    // Kick off the async fetch as soon as the dialog mounts.
    _loadItems();
  }

  /// Fetches the line items for the current sale from the repository.
  ///
  /// Reads the [salesRepositoryProvider] and queries `getLineItemsForSale`.
  /// Updates local state with the results and sets loading to false.
  ///
  /// Returns: void (Future).
  ///
  /// Throws: May throw if the repository call fails, which is currently unhandled
  ///         here (will result in infinite loading or an uncaught exception).
  ///
  /// NOTE: Uses the `mounted` check to prevent calling `setState` if the user
  ///       closes the dialog before the network/database call finishes.
  void _loadItems() async {
    // We use ref.read here because we only need to fetch once, not react to changes.
    final items = await ref.read(salesRepositoryProvider).getLineItemsForSale(widget.sale.id!);
    
    // Guard against the widget being unmounted while awaiting the async call.
    if (mounted) {
      setState(() {
        _items = items;
        _isLoading = false;
      });
    }
  }

  /// Builds the dialog interface.
  ///
  /// Parameters:
  ///   [context] - The build context.
  ///
  /// Returns: An [AlertDialog] containing the sale details.
  ///
  /// Throws: Nothing.
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Sale #${widget.sale.id} Details'),
      // Constrain the width to ensure it looks good on wide screens (desktop/tablet).
      content: SizedBox(
        width: 400,
        child: _isLoading
            // Show a loader while the async fetch is in progress.
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
                // Handle the edge case where a sale has no associated items.
                ? const Text('No line items found for this sale.')
                : ListView.builder(
                    // shrinkWrap is necessary here because ListView is inside an AlertDialog.
                    // Otherwise it might try to take infinite vertical space.
                    shrinkWrap: true,
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      return ListTile(
                        title: Text(item.productName),
                        // Display quantity and unit price. Division by 100 converts kobo to Naira.
                        subtitle: Text('${item.quantitySold} x ₦${item.sellingPrice / 100}'),
                        // Display the total line amount in bold.
                        trailing: Text('₦${item.lineTotal / 100}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      );
                    },
                  ),
      ),
      actions: [
        ShadButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
