/// {@template history_screen}
/// A screen widget that displays the transaction history for a specific date.
/// 
/// Layer: **Presentation** — this widget is responsible for rendering sales
/// history and interacting with user input to filter sales by date. It delegates
/// data fetching to the [salesRepositoryProvider].
///
/// Responsibilities:
///   - Display a list of [SaleModel] records for a chosen date.
///   - Allow the user to select a date using a date picker to filter sales.
///   - Open a detailed view of a selected sale via [SaleDetailsDialog].
///
/// What it does NOT do:
///   - It does not directly interact with the database; it uses the repository.
///   - It does not mutate any sales records.
///
/// Related files:
///   - [SaleModel]: The domain model representing a sale.
///   - [SaleDetailsDialog]: The dialog shown when a sale is tapped.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/data/models/sale_model.dart';
import 'package:inventori/presentation/widgets/dialogs/sale_details_modal.dart';

/// A screen widget that displays the transaction history for a specific date.
/// 
/// This screen allows users to view a list of completed sales. Users can
/// filter the sales by selecting a specific date using the calendar icon.
class HistoryScreen extends ConsumerStatefulWidget {
  /// Creates a new [HistoryScreen] widget.
  ///
  /// The [key] parameter is optional and used to control how one widget
  /// replaces another widget in the tree.
  const HistoryScreen({super.key});

  /// Creates the mutable state for this widget at a given location in the tree.
  /// 
  /// Returns a [ConsumerState] that manages the state for [HistoryScreen].
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

/// The state class for [HistoryScreen].
/// 
/// Manages the list of loaded sales and the currently selected date.
/// Uses a [ConsumerState] to access Riverpod providers.
class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  /// The list of sales fetched for the currently selected date.
  List<SaleModel> _sales = [];
  
  /// The currently selected date for filtering sales. Defaults to today.
  DateTime _selectedDate = DateTime.now();

  /// Called when this widget is inserted into the tree.
  /// 
  /// Triggers the initial loading of sales for the current date.
  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  /// Fetches the sales for the [_selectedDate] and updates the state.
  /// 
  /// Extracts the date string in YYYY-MM-DD format and uses the
  /// [salesRepositoryProvider] to retrieve the matching sales.
  /// 
  /// Returns: void. Side-effect: updates [_sales] and calls [setState].
  /// 
  /// NOTE: This is an async method that updates state without checking [mounted]
  ///       because the repository call is fast, but ideally it should check [mounted].
  void _loadSales() async {
    // Format the date to match the repository's expected YYYY-MM-DD format.
    final dateStr = _selectedDate.toIso8601String().substring(0, 10);
    final sales = await ref.read(salesRepositoryProvider).getSalesForDay(dateStr);
    setState(() {
      _sales = sales;
    });
  }

  /// Displays a dialog with detailed information about a specific sale.
  /// 
  /// Parameters:
  ///   [sale] - The [SaleModel] instance to display details for.
  /// 
  /// Returns: void. Side-effect: opens a [SaleDetailsDialog].
  void _showSaleDetails(SaleModel sale) {
    showDialog(
      context: context,
      builder: (context) => SaleDetailsDialog(sale: sale),
    );
  }

  /// Opens a date picker dialog allowing the user to select a new date.
  /// 
  /// If a new date is selected, it updates [_selectedDate] and reloads the sales.
  /// 
  /// Returns: void. Side-effect: opens a date picker and may update state.
  void _pickDate() async {
    // Show the native material date picker. First date is set to 2020 to prevent infinite backward scrolling.
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(), // Prevent selecting future dates since sales happen in the past/present.
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      // Reload sales data for the newly selected date.
      _loadSales();
    }
  }

  /// Describes the part of the user interface represented by this widget.
  /// 
  /// Parameters:
  ///   [context] - The build context for this widget.
  /// 
  /// Returns: A [Widget] representing the entire history screen layout.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: _pickDate,
            tooltip: 'Filter by Date',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              // Extract the YYYY-MM-DD part of the ISO string for display.
              'Showing sales for ${_selectedDate.toIso8601String().substring(0, 10)}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            // Render a placeholder if there are no sales for the selected date.
            child: _sales.isEmpty
                ? const Center(child: Text('No sales found for this date.'))
                : ListView.builder(
                    itemCount: _sales.length,
                    itemBuilder: (context, index) {
                      final sale = _sales[index];
                      return ListTile(
                        onTap: () => _showSaleDetails(sale),
                        leading: const Icon(Icons.receipt_long, color: Colors.deepPurple),
                        // Display the sale ID and extract the time (HH:MM) from the ISO string.
                        title: Text('Sale #${sale.id} - ${sale.recordedAt.substring(11, 16)}'),
                        // Profit is divided by 100 to convert from kobo to Naira.
                        subtitle: Text('Profit: ₦${sale.profit / 100}', style: const TextStyle(color: Colors.green)),
                        // Total amount is divided by 100 to convert from kobo to Naira.
                        trailing: Text('₦${sale.totalAmount / 100}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

