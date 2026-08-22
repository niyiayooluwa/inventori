import 'package:inventori/data/models/sale_model.dart';
import 'package:inventori/data/models/stock_entry_model.dart';

sealed class ActivityEntry {
  DateTime get timestamp;
  bool get isVoided;
}

class SaleActivity extends ActivityEntry {
  final SaleModel sale;
  SaleActivity(this.sale);

  @override
  DateTime get timestamp => DateTime.parse(
    sale.recordedAt ?? DateTime.now().toIso8601String(),
  ).toLocal();

  @override
  bool get isVoided => sale.isVoided == 1;
}

class RestockActivity extends ActivityEntry {
  final StockEntryModel entry;
  final String productName;
  final String packageType;
  final int itemsPerPackage;

  RestockActivity({
    required this.entry,
    required this.productName,
    required this.packageType,
    required this.itemsPerPackage,
  });

  @override
  DateTime get timestamp => DateTime.parse(
    entry.recordedAt ?? DateTime.now().toIso8601String(),
  ).toLocal();

  @override
  bool get isVoided => entry.isVoided == 1;
}
