import 'package:inventori/data/models/stock_entry_model.dart';
import 'package:inventori/data/repositories/stock_entry_repository.dart';

class InventoryUseCases {
  final StockEntryRepository stockEntryRepository;

  InventoryUseCases({required this.stockEntryRepository});

  Future<void> addStock({
    required int storeId,
    required int productId,
    required int packages,
    required int looseItems,
    required int costPerPackage,
    required int costPerItem,
    required String recordedBy,
    String? notes,
  }) async {
    if (packages > 0) {
      await stockEntryRepository.createStockEntry(
        StockEntryModel(
          storeId: storeId,
          productId: productId,
          entryType: 'package',
          quantityAdded: packages,
          costPerUnit: costPerPackage,
          recordedBy: recordedBy,
          notes: notes,
        ),
      );
    }

    if (looseItems > 0) {
      await stockEntryRepository.createStockEntry(
        StockEntryModel(
          storeId: storeId,
          productId: productId,
          entryType: 'item',
          quantityAdded: looseItems,
          costPerUnit: costPerItem,
          recordedBy: recordedBy,
          notes: notes,
        ),
      );
    }
  }

  Future<void> voidStockEntry({
    required int storeId,
    required StockEntryModel entry,
    required String recordedBy,
  }) async {
    await stockEntryRepository.voidStockEntry(entry, recordedBy);
  }
}
