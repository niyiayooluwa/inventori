/// {@template route_constants_file}
/// Defines the route constants used for navigation throughout the app.
///
/// Layer: **Core** — This file belongs to the core cross-cutting concerns,
/// providing magic string abstraction for routing paths.
///
/// Responsibilities:
///   - Centralize all GoRouter path strings to avoid typos and hardcoded values.
///   - Act as the single source of truth for screen URLs.
///
/// Relationships:
///   - Consumed primarily by `AppRouter` and any widget that calls `context.go()`.
/// {@endtemplate}

/// {@template route_constants_class}
/// A static utility class containing route paths as constants.
///
/// Pattern: Static Constants Class.
/// 
/// What it does NOT do:
///   - It does not define the routing logic, parameters, or transitions.
/// {@endtemplate}
class RouteConstants {
  /// The route path for the splash screen.
  static const String splash = '/splash';
  
  /// The route path for the onboarding screen.
  static const String onboarding = '/onboarding';
  
  /// The route path for the login screen.
  static const String login = '/login';
  
  /// The route path for the dashboard screen.
  static const String dashboard = '/dashboard';
  
  /// The route path for the inventory screen.
  static const String inventory = '/inventory';
  
  /// The route path for the point of sale (POS) screen.
  static const String pos = '/pos';
  
  /// The route path for the history screen.
  static const String history = '/history';
  
  /// The route path for the settings screen.
  static const String settings = '/settings';
}
