import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:inventori/data/repositories/user_repository.dart';
import 'package:inventori/domain/usecases/auth_usecases.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:inventori/data/models/product_model.dart';
import 'package:inventori/data/models/sale_model.dart';
import 'package:inventori/data/repositories/product_repository.dart';
import 'package:inventori/data/repositories/sales_repository.dart';

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository();
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository();
});

final productsFutureProvider = FutureProvider<List<ProductModel>>((ref) {
  final repo = ref.watch(productRepositoryProvider);
  return repo.getActiveProducts();
});

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository();
});

final salesFutureProvider = FutureProvider.family<List<SaleModel>, String>((ref, dateIsoString) {
  final repo = ref.watch(salesRepositoryProvider);
  return repo.getSalesForDay(dateIsoString);
});

final overviewAnalyticsProvider = FutureProvider.family<List<SaleModel>, String>((ref, timeframe) {
  final repo = ref.watch(salesRepositoryProvider);
  final now = DateTime.now();
  final todayIso = now.toIso8601String().substring(0, 10);
  
  String startIso = todayIso;
  if (timeframe == 'Weekly') {
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    startIso = startOfWeek.toIso8601String().substring(0, 10);
  } else if (timeframe == 'Monthly') {
    final startOfMonth = DateTime(now.year, now.month, 1);
    startIso = startOfMonth.toIso8601String().substring(0, 10);
  }
  return repo.getSalesBetweenDates(startIso, todayIso);
});

final authUseCasesProvider = Provider<AuthUseCases>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return AuthUseCases(userRepository: repository);
});

final firstLaunchProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool('is_first_launch') ?? true;
});
