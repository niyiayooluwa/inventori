/// {@template failures_file}
/// Contains the core failure types for the application.
///
/// Layer: **Core / Domain** — This file belongs to the core cross-cutting 
/// concerns, serving as the standard error representation across the app.
///
/// Responsibilities:
///   - Define a base [Failure] class for handling expected errors gracefully.
///   - Provide specific failure subtypes to map exceptions into domain-level errors.
///
/// Relationships:
///   - Used by repositories and usecases across the domain and data layers to return 
///     typed errors instead of throwing raw exceptions.
/// {@endtemplate}

/// {@template failure_class}
/// Represents a generic failure within the application.
///
/// Pattern: Base exception/error class.
/// 
/// This class ensures that all failures have a consistent structure (a readable message)
/// so that UI components can display meaningful error states without knowing the 
/// underlying implementation details of the error.
/// {@endtemplate}
abstract class Failure {
  /// The error message associated with the failure.
  final String message;

  /// Creates a new [Failure] with the given [message].
  const Failure(this.message);
}

/// {@template server_failure_class}
/// Represents a failure that occurred during a server or network operation.
///
/// Useful for encapsulating HTTP errors like 500s or network timeouts.
/// {@endtemplate}
class ServerFailure extends Failure {
  /// Creates a new [ServerFailure] with the given [message].
  const ServerFailure(super.message);
}

/// {@template cache_failure_class}
/// Represents a failure that occurred during a caching or local storage operation.
///
/// Useful for encapsulating SharedPreferences or SQLite read/write errors.
/// {@endtemplate}
class CacheFailure extends Failure {
  /// Creates a new [CacheFailure] with the given [message].
  const CacheFailure(super.message);
}

/// {@template validation_failure_class}
/// Represents a failure due to data validation errors.
///
/// Used when domain logic rejects input, such as an invalid email format 
/// or a negative quantity.
/// {@endtemplate}
class ValidationFailure extends Failure {
  /// Creates a new [ValidationFailure] with the given [message].
  const ValidationFailure(super.message);
}

/// {@template database_failure_class}
/// Represents a failure that occurred during a database operation.
///
/// Useful for encapsulating SQLite constraints, missing tables, or query errors.
/// {@endtemplate}
class DatabaseFailure extends Failure {
  /// Creates a new [DatabaseFailure] with the given [message].
  const DatabaseFailure(super.message);
}
