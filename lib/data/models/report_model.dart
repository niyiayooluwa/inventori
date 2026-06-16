/// {@template report_model}
/// A model class representing a sales report.
/// 
/// Layer: **Data** — This class maps directly to the analytics and report tables
/// in the SQLite database.
///
/// It can be used for Daily, Weekly, or Monthly reports, as their schema is
/// mostly identical except for the period definitions.
///
/// Responsibilities:
///   - Store aggregated sales data for a specific time period.
///   - Convert to and from database rows for daily, weekly, and monthly tables.
///
/// What it does NOT do:
///   - It does not calculate these aggregations itself. The domain/SQL layer
///     handles the SUM() and COUNT() logic.
/// {@endtemplate}
class ReportModel {
  /// The unique identifier of the report.
  /// 
  /// Null if the report is just generated in memory or hasn't been saved yet.
  final int? id;
  
  /// The date or period identifier of the report.
  ///
  /// Format depends on report type:
  /// - Daily: 'YYYY-MM-DD'
  /// - Weekly: 'YYYY-Www' (or week start date)
  /// - Monthly: 'YYYY-MM' (or month start date)
  final String reportDate;
  
  /// The total sales amount for the period.
  /// 
  /// Stored as an integer (e.g., in kobo/cents) to prevent rounding errors.
  final int totalSales;
  
  /// The total cost amount for the period.
  /// 
  /// Stored as an integer. Useful for margin calculations.
  final int totalCost;
  
  /// The gross profit for the period.
  /// 
  /// Typically equals ([totalSales] - [totalCost]).
  final int grossProfit;
  
  /// The number of transactions (sales) made during the period.
  final int transactionCount;
  
  /// Synchronization status flag.
  /// 
  /// 0 for not synced to the cloud/backend, 1 for synced.
  final int synced;
  
  /// The ISO 8601 timestamp when the report was generated or calculated.
  final String generatedAt;

  /// Creates a new [ReportModel] instance.
  ///
  /// Requires most fields to be explicitly defined. [id] is optional, and
  /// [synced] defaults to 0 (unsynced).
  ReportModel({
    this.id,
    required this.reportDate,
    required this.totalSales,
    required this.totalCost,
    required this.grossProfit,
    required this.transactionCount,
    this.synced = 0,
    required this.generatedAt,
  });

  /// Converts this [ReportModel] to a [Map] representation for daily reports.
  ///
  /// Returns: A [Map<String, dynamic>] mapping properties to the daily report
  /// table columns.
  Map<String, dynamic> toMapDaily() {
    return {
      // Omit ID if null to let SQLite auto-increment or handle conflicts.
      if (id != null) 'id': id,
      'report_date': reportDate,
      'total_sales': totalSales,
      'total_cost': totalCost,
      'gross_profit': grossProfit,
      'transaction_count': transactionCount,
      'synced': synced,
      'generated_at': generatedAt,
    };
  }

  /// Converts this [ReportModel] to a [Map] representation for weekly reports.
  ///
  /// Returns: A [Map<String, dynamic>] mapping properties to the weekly report
  /// table columns.
  /// 
  /// NOTE: Reuses [reportDate] for both week_start and week_end. In a production
  /// scenario, actual week bounds should be calculated explicitly.
  Map<String, dynamic> toMapWeekly() {
    return {
      if (id != null) 'id': id,
      // Assuming reportDate stores week_start for weekly reports
      'week_start': reportDate, 
      // In a real app we'd calculate the actual end date
      'week_end': reportDate, 
      'total_sales': totalSales,
      'total_cost': totalCost,
      'gross_profit': grossProfit,
      'transaction_count': transactionCount,
      'synced': synced,
      'generated_at': generatedAt,
    };
  }

  /// Converts this [ReportModel] to a [Map] representation for monthly reports.
  ///
  /// Returns: A [Map<String, dynamic>] mapping properties to the monthly report
  /// table columns.
  /// 
  /// NOTE: Reuses [reportDate] for both month_start and month_end. In a production
  /// scenario, actual month bounds should be calculated explicitly.
  Map<String, dynamic> toMapMonthly() {
    return {
      if (id != null) 'id': id,
      // Assuming reportDate stores month_start for monthly reports
      'month_start': reportDate, 
      // In a real app we'd calculate the actual end date
      'month_end': reportDate, 
      'total_sales': totalSales,
      'total_cost': totalCost,
      'gross_profit': grossProfit,
      'transaction_count': transactionCount,
      'synced': synced,
      'generated_at': generatedAt,
    };
  }

  /// Creates a [ReportModel] from a daily report [Map].
  ///
  /// [param] map The database row from the daily reports table.
  ///
  /// Returns: A [ReportModel] hydrated with daily data.
  factory ReportModel.fromMapDaily(Map<String, dynamic> map) {
    return ReportModel(
      id: map['id'],
      reportDate: map['report_date'],
      totalSales: map['total_sales'],
      totalCost: map['total_cost'],
      grossProfit: map['gross_profit'],
      transactionCount: map['transaction_count'],
      synced: map['synced'],
      generatedAt: map['generated_at'],
    );
  }

  /// Creates a [ReportModel] from a weekly report [Map].
  ///
  /// [param] map The database row from the weekly reports table.
  ///
  /// Returns: A [ReportModel] hydrated with weekly data.
  ///
  /// NOTE: Maps 'week_start' into [reportDate] since [reportDate] is the
  /// unified identifier in this class.
  factory ReportModel.fromMapWeekly(Map<String, dynamic> map) {
    return ReportModel(
      id: map['id'],
      // Using start date as the unique identifier for the period
      reportDate: map['week_start'], 
      totalSales: map['total_sales'],
      totalCost: map['total_cost'],
      grossProfit: map['gross_profit'],
      transactionCount: map['transaction_count'],
      synced: map['synced'],
      generatedAt: map['generated_at'],
    );
  }

  /// Creates a [ReportModel] from a monthly report [Map].
  ///
  /// [param] map The database row from the monthly reports table.
  ///
  /// Returns: A [ReportModel] hydrated with monthly data.
  ///
  /// NOTE: Maps 'month_start' into [reportDate] since [reportDate] is the
  /// unified identifier in this class.
  factory ReportModel.fromMapMonthly(Map<String, dynamic> map) {
    return ReportModel(
      id: map['id'],
      // Using start date as the unique identifier for the period
      reportDate: map['month_start'],
      totalSales: map['total_sales'],
      totalCost: map['total_cost'],
      grossProfit: map['gross_profit'],
      transactionCount: map['transaction_count'],
      synced: map['synced'],
      generatedAt: map['generated_at'],
    );
  }
}
