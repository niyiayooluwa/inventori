/// {@template app_constants_file}
/// Defines global constants used throughout the application.
///
/// Layer: **Core** — This file holds primitive values and magic strings 
/// needed across multiple architectural layers.
///
/// Responsibilities:
///   - Centralize app-wide settings (e.g. app name, DB schema names).
///   - Standardize role strings and alert types to prevent typo bugs.
/// {@endtemplate}

/// {@template app_constants_class}
/// A static utility class containing configuration constants.
///
/// Pattern: Static Constants Class.
///
/// What it does NOT do:
///   - Does not store mutable state or runtime configuration.
/// {@endtemplate}
class AppConstants {
  /// The human-readable name of the application.
  static const String appName = 'Inventori';
  
  /// The filename used by SQLite for the local database.
  static const String dbName = 'inventori.db';
  
  /// The schema version of the local database.
  /// 
  /// NOTE: Increment this value when making schema changes to trigger `onUpgrade`.
  static const int dbVersion = 1;

  /// The role identifier for an owner (admin level access).
  static const String roleOwner = 'owner';
  
  /// The role identifier for an attendant (restricted access).
  static const String roleAttendant = 'attendant';

  /// The alert type for low stock warnings (used in the alerts table).
  static const String alertTypeLowStock = 'low_stock';
  
  /// The alert type for product expiry warnings (used in the alerts table).
  static const String alertTypeExpiry = 'expiry';
}
