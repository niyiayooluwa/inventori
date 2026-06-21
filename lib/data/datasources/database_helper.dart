/// {@template database_helper}
/// Provides a centralized singleton instance for managing the SQLite database connection.
///
/// Layer: **Infrastructure** (Data Source)
/// 
/// Responsibilities:
///   - Initialize the local SQLite database at app startup.
///   - Define table schemas, constraints, and initial indices.
///   - Handle version migrations via `_onUpgrade`.
///   - Expose a single `Database` instance to repositories to avoid concurrent lock issues.
///
/// Relationships:
///   - Used by all `Repository` classes (e.g., `ProductRepository`, `SalesRepository`)
///     in the data layer.
///   - Relies on the `sqflite` package for native database operations.
/// {@endtemplate}

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:inventori/core/constants/app_constants.dart';

/// A singleton helper class that manages the SQLite database.
/// 
/// Pattern: **Singleton**
/// 
/// What it manages:
///   - The connection lifecycle of the SQLite database.
///   - Table creation and schema updates.
/// 
/// What it does NOT do:
///   - Provide query methods for domain entities (that is the job of the Repositories).
///   - Maintain domain logic or state.
/// 
/// Gotchas:
///   - Accessing `database` getter initializes the DB lazily. If initialization fails,
///     it will throw an exception that must be handled by the caller or app startup logic.
///   - Do not instantiate multiple connections. Use the singleton via `DatabaseHelper()`.
class DatabaseHelper {
  /// The single, static instance of the database helper.
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  
  /// Factory constructor to return the singleton instance of [DatabaseHelper].
  /// 
  /// Returns:
  ///   The single [_instance] of the database helper.
  /// 
  /// NOTE: Calling this multiple times returns the same memory reference.
  factory DatabaseHelper() => _instance;
  
  /// Internal private constructor used to create the singleton instance.
  DatabaseHelper._internal();

  /// The cached active database connection.
  static Database? _database;

  /// Retrieves the active [Database] instance.
  /// 
  /// If the database has not been initialized yet, it will call [_initDatabase]
  /// to open or create it.
  /// 
  /// Returns:
  ///   A [Future] completing with the ready-to-use [Database] instance.
  /// 
  /// Throws:
  ///   Can throw platform exceptions if database creation or opening fails.
  /// 
  /// NOTE: This getter ensures only a single DB connection is opened.
  /// 
  /// Example:
  /// ```dart
  /// final db = await DatabaseHelper().database;
  /// await db.query('users');
  /// ```
  Future<Database> get database async {
    // Return early if the database is already initialized to avoid redundant setup.
    if (_database != null) return _database!;
    
    // Otherwise, initialize it and cache the connection.
    _database = await _initDatabase();
    return _database!;
  }

  /// Initializes the SQLite database file on disk.
  /// 
  /// Determines the path for the database and opens it using `openDatabase`.
  /// Registers lifecycle callbacks for creation, upgrade, and configuration.
  /// 
  /// Returns:
  ///   A [Future] containing the opened [Database].
  /// 
  /// Throws:
  ///   Platform exceptions if the file path is invalid or inaccessible.
  Future<Database> _initDatabase() async {
    // Determine the platform-specific directory where databases are stored.
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, AppConstants.dbName);

    // Open the database, triggering creation or upgrade logic if necessary.
    return await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
  }

  /// Configures database settings before it is fully opened.
  /// 
  /// [param] db The database instance being configured.
  /// 
  /// Returns:
  ///   A [Future] that completes when configuration is done.
  /// 
  /// NOTE: Foreign keys are disabled by default in SQLite. We must explicitly enable them.
  Future<void> _onConfigure(Database db) async {
    // Enable foreign key constraints so that cascading deletes and integrity checks work.
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Callback executed when the database is created for the first time.
  /// 
  /// Creates all required tables and indices.
  /// 
  /// [param] db The newly created database instance.
  /// [param] version The version number of the database.
  /// 
  /// Returns:
  ///   A [Future] that completes when all tables and indices are created.
  Future<void> _onCreate(Database db, int version) async {
    // Sequentially create all domain entity tables.
    await _createUsersTable(db);
    await _createProductsTable(db);
    await _createStockEntriesTable(db);
    await _createSalesTable(db);
    await _createSaleLineItemsTable(db);
    await _createAlertsTable(db);
    await _createDailyReportsTable(db);
    await _createWeeklyReportsTable(db);
    await _createMonthlyReportsTable(db);
    
    // Create indices to speed up common queries (like fetching active products or filtering by date).
    await db.execute('CREATE INDEX idx_products_is_active ON products(is_active)');
    await db.execute('CREATE INDEX idx_stock_entries_product_id ON stock_entries(product_id)');
    await db.execute('CREATE INDEX idx_sales_recorded_by ON sales(recorded_by)');
    await db.execute('CREATE INDEX idx_sales_recorded_at ON sales(recorded_at)');
    await db.execute('CREATE INDEX idx_sale_line_items_sale_id ON sale_line_items(sale_id)');
    await db.execute('CREATE INDEX idx_alerts_is_read ON alerts(is_read)');
  }

  /// Callback executed when the database version is increased.
  /// 
  /// Used for migrating schemas between app versions.
  /// 
  /// [param] db The database instance.
  /// [param] oldVersion The previous version number.
  /// [param] newVersion The newly requested version number.
  /// 
  /// Returns:
  ///   A [Future] that completes when the migration is done.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database migrations here if dbVersion increases
  }

  /// Creates the users table.
  /// 
  /// [param] db The database instance.
  Future<void> _createUsersTable(Database db) async {
    // We store pin_hash instead of plain PINs for security.
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        pin_hash TEXT NOT NULL,
        role TEXT NOT NULL,
        recovery_code TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        last_login_at TEXT
      )
    ''');
  }

  /// Creates the products table.
  /// 
  /// [param] db The database instance.
  Future<void> _createProductsTable(Database db) async {
    // Prices are stored as integers (kobo) to avoid floating-point inaccuracies.
    await db.execute('''
      CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        unit TEXT NOT NULL,
        cost_price INTEGER NOT NULL,
        selling_price INTEGER NOT NULL,
        current_qty REAL NOT NULL DEFAULT 0,
        low_stock_threshold REAL NOT NULL DEFAULT 5,
        is_active INTEGER NOT NULL DEFAULT 1,
        synced INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  /// Creates the stock entries table.
  /// 
  /// [param] db The database instance.
  Future<void> _createStockEntriesTable(Database db) async {
    // Links to products and users via foreign keys.
    await db.execute('''
      CREATE TABLE stock_entries(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        quantity_added REAL NOT NULL,
        cost_per_unit INTEGER NOT NULL,
        expiry_date TEXT,
        recorded_by INTEGER NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        recorded_at TEXT NOT NULL,
        FOREIGN KEY(product_id) REFERENCES products(id),
        FOREIGN KEY(recorded_by) REFERENCES users(id)
      )
    ''');
  }

  /// Creates the sales table.
  /// 
  /// [param] db The database instance.
  Future<void> _createSalesTable(Database db) async {
    // Pre-calculates total amounts and profits to speed up reporting queries.
    await db.execute('''
      CREATE TABLE sales(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        recorded_by INTEGER NOT NULL,
        total_amount INTEGER NOT NULL,
        total_cost INTEGER NOT NULL,
        profit INTEGER NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        recorded_at TEXT NOT NULL,
        FOREIGN KEY(recorded_by) REFERENCES users(id)
      )
    ''');
  }

  /// Creates the sale line items table.
  /// 
  /// [param] db The database instance.
  Future<void> _createSaleLineItemsTable(Database db) async {
    // Stores historical product name and prices to ensure reports remain accurate
    // even if the product's current name or price changes later.
    await db.execute('''
      CREATE TABLE sale_line_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        quantity_sold REAL NOT NULL,
        selling_price INTEGER NOT NULL,
        cost_price INTEGER NOT NULL,
        line_total INTEGER NOT NULL,
        FOREIGN KEY(sale_id) REFERENCES sales(id),
        FOREIGN KEY(product_id) REFERENCES products(id)
      )
    ''');
  }

  /// Creates the alerts table.
  /// 
  /// [param] db The database instance.
  Future<void> _createAlertsTable(Database db) async {
    // Uses a generic `type` field to distinguish between low stock, expiring items, etc.
    await db.execute('''
      CREATE TABLE alerts(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        product_id INTEGER,
        message TEXT NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0,
        synced INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY(product_id) REFERENCES products(id)
      )
    ''');
  }

  /// Creates the daily reports table.
  /// 
  /// [param] db The database instance.
  Future<void> _createDailyReportsTable(Database db) async {
    // UNIQUE constraint on report_date prevents duplicate aggregation rows.
    await db.execute('''
      CREATE TABLE daily_reports(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        report_date TEXT NOT NULL UNIQUE,
        total_sales INTEGER NOT NULL,
        total_cost INTEGER NOT NULL,
        gross_profit INTEGER NOT NULL,
        transaction_count INTEGER NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        generated_at TEXT NOT NULL
      )
    ''');
  }

  /// Creates the weekly reports table.
  /// 
  /// [param] db The database instance.
  Future<void> _createWeeklyReportsTable(Database db) async {
    await db.execute('''
      CREATE TABLE weekly_reports(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        week_start TEXT NOT NULL,
        week_end TEXT NOT NULL,
        total_sales INTEGER NOT NULL,
        total_cost INTEGER NOT NULL,
        gross_profit INTEGER NOT NULL,
        transaction_count INTEGER NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        generated_at TEXT NOT NULL
      )
    ''');
  }

  /// Creates the monthly reports table.
  /// 
  /// [param] db The database instance.
  Future<void> _createMonthlyReportsTable(Database db) async {
    await db.execute('''
      CREATE TABLE monthly_reports(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        month_start TEXT NOT NULL,
        month_end TEXT NOT NULL,
        total_sales INTEGER NOT NULL,
        total_cost INTEGER NOT NULL,
        gross_profit INTEGER NOT NULL,
        transaction_count INTEGER NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        generated_at TEXT NOT NULL
      )
    ''');
  }

  /// Clears all data from the database.
  /// 
  /// Used for resetting the app to a fresh installation state.
  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('monthly_reports');
      await txn.delete('weekly_reports');
      await txn.delete('daily_reports');
      await txn.delete('alerts');
      await txn.delete('sale_line_items');
      await txn.delete('sales');
      await txn.delete('stock_entries');
      await txn.delete('products');
      await txn.delete('users');
    });
  }
}
