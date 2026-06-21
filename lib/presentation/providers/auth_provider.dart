import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:inventori/data/models/user_model.dart';

class AuthState {
  final bool isLoading;
  final UserModel? user;

  const AuthState({
    this.isLoading = false,
    this.user,
  });
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    return const AuthState(isLoading: false);
  }

  void setUser(UserModel user) {
    state = AuthState(isLoading: false, user: user);
  }

  void logout() {
    state = const AuthState(isLoading: false, user: null);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});
