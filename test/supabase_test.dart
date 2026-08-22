import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Supabase Signup Test', () async {
    await Supabase.initialize(
      url: 'https://gltaqktvsyekxxcznmme.supabase.co',
      publishableKey: 'sb_publishable_XNpxiOF5PVXA0fgCDCoODg_6F70dJ18',
    );

    final supabase = Supabase.instance.client;

    try {
      final response = await supabase.auth.signUp(
        email: 'test_error_catcher@example.com',
        password: 'password12345',
      );

      await supabase.from('stores').insert({
        'name': 'My Test Store',
        'owner_id': response.user?.id,
        'invite_code': 'ABCDEF_TEST',
      });
    } catch (e) {
      fail('Signup/Insert failed: $e');
    }
  });
}
