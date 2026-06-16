/// {@template app_providers_file}
/// Centralized dependency injection container for repositories and usecases.
///
/// Layer: **Core / Dependency Injection** — This file acts as the wiring layer,
/// connecting data sources, repositories, and domain usecases together using Riverpod.
///
/// Responsibilities:
///   - Declare all singleton-like providers for the app's services.
///   - Handle dependency injection (e.g., injecting a repository into a usecase).
///
/// Relationships:
///   - Consumed by UI controllers (Presentation) to access business logic.
///   - Depends on the Data and Domain layers to instantiate the classes.
/// {@endtemplate}

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/repositories/user_repository.dart';
import 'package:inventori/data/repositories/product_repository.dart';
import 'package:inventori/data/repositories/stock_entry_repository.dart';
import 'package:inventori/data/repositories/sales_repository.dart';
import 'package:inventori/data/repositories/alerts_repository.dart';
import 'package:inventori/data/repositories/reports_repository.dart';
import 'package:inventori/domain/usecases/auth_usecases.dart';
import 'package:inventori/domain/usecases/inventory_usecases.dart';
import 'package:inventori/domain/usecases/sales_usecases.dart';
import 'package:inventori/domain/usecases/report_usecases.dart';

/// {@template database_helper_provider}
/// A provider that provides a singleton-like instance of [DatabaseHelper].
///
/// State Managed: [DatabaseHelper] instance.
/// Who should use it: Repositories needing raw SQLite access.
/// Auto-dispose: False. Kept alive for the app's duration.
/// {@endtemplate}
final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper();
});

/// {@template user_repository_provider}
/// A provider that provides an instance of [UserRepository].
///
/// State Managed: [UserRepository] instance.
/// Who should use it: UseCases related to users and authentication.
/// Auto-dispose: False.
/// {@endtemplate}
final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository();
});

/// {@template product_repository_provider}
/// A provider that provides an instance of [ProductRepository].
///
/// State Managed: [ProductRepository] instance.
/// Who should use it: UseCases related to products and catalog management.
/// Auto-dispose: False.
/// {@endtemplate}
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository();
});

/// {@template stock_entry_repository_provider}
/// A provider that provides an instance of [StockEntryRepository].
///
/// State Managed: [StockEntryRepository] instance.
/// Who should use it: UseCases related to inventory ledgers and restocks.
/// Auto-dispose: False.
/// {@endtemplate}
final stockEntryRepositoryProvider = Provider<StockEntryRepository>((ref) {
  return StockEntryRepository();
});

/// {@template sales_repository_provider}
/// A provider that provides an instance of [SalesRepository].
///
/// State Managed: [SalesRepository] instance.
/// Who should use it: UseCases related to processing orders and transaction history.
/// Auto-dispose: False.
/// {@endtemplate}
final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository();
});

/// {@template alerts_repository_provider}
/// A provider that provides an instance of [AlertsRepository].
///
/// State Managed: [AlertsRepository] instance.
/// Who should use it: Background tasks and UI displaying notifications.
/// Auto-dispose: False.
/// {@endtemplate}
final alertsRepositoryProvider = Provider<AlertsRepository>((ref) {
  return AlertsRepository();
});

/// {@template reports_repository_provider}
/// A provider that provides an instance of [ReportsRepository].
///
/// State Managed: [ReportsRepository] instance.
/// Who should use it: UseCases aggregating data for the dashboard.
/// Auto-dispose: False.
/// {@endtemplate}
final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository();
});

/// {@template auth_usecases_provider}
/// A provider that provides an instance of [AuthUseCases].
///
/// State Managed: [AuthUseCases] instance.
/// Who should use it: Controllers and ViewModels handling login logic.
/// Dependencies: Requires [userRepositoryProvider] injected at creation.
/// Auto-dispose: False.
/// {@endtemplate}
final authUseCasesProvider = Provider<AuthUseCases>((ref) {
  // Inject the user repository dependency into the usecase.
  return AuthUseCases(
    userRepository: ref.read(userRepositoryProvider),
  );
});

/// {@template inventory_usecases_provider}
/// A provider that provides an instance of [InventoryUseCases].
///
/// State Managed: [InventoryUseCases] instance.
/// Who should use it: Controllers managing stock addition and product editing.
/// Auto-dispose: False.
/// {@endtemplate}
final inventoryUseCasesProvider = Provider<InventoryUseCases>((ref) {
  return InventoryUseCases();
});

/// {@template sales_usecases_provider}
/// A provider that provides an instance of [SalesUseCases].
///
/// State Managed: [SalesUseCases] instance.
/// Who should use it: The POS controller to finalize checkout.
/// Auto-dispose: False.
/// {@endtemplate}
final salesUseCasesProvider = Provider<SalesUseCases>((ref) {
  return SalesUseCases();
});

/// {@template report_usecases_provider}
/// A provider that provides an instance of [ReportUseCases].
///
/// State Managed: [ReportUseCases] instance.
/// Who should use it: The dashboard and background worker.
/// Auto-dispose: False.
/// {@endtemplate}
final reportUseCasesProvider = Provider<ReportUseCases>((ref) {
  return ReportUseCases();
});

