import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';

/// A repository class that handles authentication and multi-tenant store access.
///
/// Layer: **Data** — Maps to Supabase Auth and `stores` / `store_staff` tables.
class AuthRepository {
  final _supabase = Supabase.instance.client;

  /// Gets the current logged in user (if any).
  User? get currentUser => _supabase.auth.currentUser;

  /// Listens to auth state changes (e.g. for Riverpod providers to listen to).
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  /// Signs in an existing user with Email and Password.
  Future<AuthResponse> signIn(String email, String password) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Signs out the current user.
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  /// Generates a random 6-character alphanumeric invite code for new stores.
  String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXY3456789';
    final rnd = Random.secure();
    return String.fromCharCodes(
      Iterable.generate(6, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))),
    );
  }

  /// Signs up a new Owner and automatically creates their first store.
  Future<void> signUpOwner({
    required String email,
    required String password,
    required String storeName,
  }) async {
    // 1. Sign up the user in Supabase Auth
    final response = await _supabase.auth.signUp(
      email: email,
      password: password,
    );

    final user = response.user;
    if (user == null) throw Exception('Signup failed: No user returned.');

    // 2. Create the store for this owner
    final inviteCode = _generateInviteCode();
    await _supabase.from('stores').insert({
      'name': storeName,
      'owner_id': user.id,
      'invite_code': inviteCode,
    });
  }

  /// Looks up store name by invite code without requiring auth.
  /// Uses the get_store_preview_by_invite_code SECURITY DEFINER RPC.
  Future<Map<String, dynamic>?> getStorePreviewByInviteCode(
    String inviteCode,
  ) async {
    final result = await _supabase.rpc(
      'get_store_preview_by_invite_code',
      params: {'invite_code_input': inviteCode.toUpperCase()},
    );
    final list = result as List;
    return list.isEmpty ? null : Map<String, dynamic>.from(list.first as Map);
  }

  /// Signs up a new Staff member and links them to a store via an invite code.
  Future<void> signUpStaff({
    required String email,
    required String password,
    required String inviteCode,
  }) async {
    // 1. Validate the invite code first (throws if not found)
    final storePreview = await getStorePreviewByInviteCode(inviteCode);
    if (storePreview == null) {
      throw Exception('Invalid invite code. Store not found.');
    }

    // 2. Sign up the user in Supabase Auth
    final authResponse = await _supabase.auth.signUp(
      email: email,
      password: password,
    );

    final user = authResponse.user;
    if (user == null) throw Exception('Signup failed: No user returned.');

    // 3. Link the staff member to the store using the RPC
    await _supabase.rpc(
      'join_store_with_invite_code',
      params: {'invite_code_input': inviteCode.toUpperCase()},
    );
  }

  /// Retrieves the stores the current user has access to.
  ///
  /// Used by Riverpod to populate the Owner's dropdown or lock the Staff to a specific store context.
  Future<List<Map<String, dynamic>>> getUserStores() async {
    final user = currentUser;
    if (user == null) {
      print('getUserStores: User is null');
      throw Exception('User not logged in');
    }
    
    print('getUserStores: Starting fetch for user ${user.id}');

    try {
      // First check if they own any stores
      final ownedStores = await _supabase
          .from('stores')
          .select()
          .eq('owner_id', user.id);
          
      print('getUserStores: ownedStores returned: $ownedStores');

      if ((ownedStores as List).isNotEmpty) {
        return List<Map<String, dynamic>>.from(ownedStores);
      }

      // If they don't own stores, they must be staff. Fetch the stores they are linked to.
      final staffStores = await _supabase
          .from('store_staff')
          .select('stores(*)')
          .eq('user_id', user.id);
          
      print('getUserStores: staffStores returned: $staffStores');

      return (staffStores as List)
          .map((e) => e['stores'] as Map<String, dynamic>)
          .toList();
    } catch (e, stack) {
      print('getUserStores: ERROR CAUGHT: $e\n$stack');
      rethrow;
    }
  }

  /// Gets the full store details and the user's role in a single call.
  Future<({Map<String, dynamic> store, String role})> getStoreContext(
    String userId,
    int storeId,
  ) async {
    final store = await _supabase
        .from('stores')
        .select()
        .eq('id', storeId)
        .single();
    if (store['owner_id'] == userId) {
      return (store: Map<String, dynamic>.from(store), role: 'owner');
    }
    final staffRow = await _supabase
        .from('store_staff')
        .select('role')
        .eq('store_id', storeId)
        .eq('user_id', userId)
        .maybeSingle();
    return (
      store: Map<String, dynamic>.from(store),
      role: staffRow?['role'] as String? ?? 'staff',
    );
  }
}
