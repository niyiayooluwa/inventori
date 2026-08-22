import 'package:supabase_flutter/supabase_flutter.dart';

class ReportUseCases {
  final _supabase = Supabase.instance.client;

  /// Dynamically generates a daily sales report on the fly.
  ///
  /// Since we are using a powerful cloud database, we no longer need to
  /// save "ReportModels" to a table. We just query the live sales data
  /// and aggregate it instantly!
  Future<Map<String, dynamic>> generateDailyReport(
    int storeId,
    String dateIsoString,
  ) async {
    // We filter Postgres for any sales recorded between the start and end of the given day.
    final startDate = '${dateIsoString}T00:00:00.000Z';
    final endDate = '${dateIsoString}T23:59:59.999Z';

    final response = await _supabase
        .from('sales')
        .select()
        .eq('store_id', storeId)
        .gte('recorded_at', startDate)
        .lte('recorded_at', endDate);

    int totalSales = 0;
    int totalCost = 0;
    int grossProfit = 0;

    for (var sale in response as List) {
      totalSales += sale['total_amount'] as int;
      totalCost += sale['total_cost'] as int;
      grossProfit += sale['profit'] as int;
    }

    return {
      'reportDate': dateIsoString,
      'totalSales': totalSales,
      'totalCost': totalCost,
      'grossProfit': grossProfit,
      'transactionCount': response.length,
    };
  }
}
