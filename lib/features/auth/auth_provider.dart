import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider = StreamProvider<AuthState>((ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.authStateChanges;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.whenOrNull(
        data: (state) => state.session != null,
      ) ??
      false;
});

final approvalCheckProvider = FutureProvider<bool>((ref) async {
  final authState = ref.watch(authStateProvider);
  final session = authState.valueOrNull?.session;
  if (session == null) return false;

  final result = await Supabase.instance.client
      .from('profiles')
      .select('approved')
      .eq('id', session.user.id)
      .maybeSingle();

  return result?['approved'] == true;
});

final isApprovedProvider = Provider<bool>((ref) {
  return ref.watch(approvalCheckProvider).valueOrNull ?? false;
});
