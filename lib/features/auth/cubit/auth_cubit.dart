import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/supabase/supabase_service.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(const AuthInitial()) {
    _checkCurrentSession();
  }

  void _checkCurrentSession() {
    if (SupabaseService.isLoggedIn) {
      emit(const AuthAuthenticated());
    } else {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    emit(const AuthLoading());
    try {
      final response = await SupabaseService.signIn(
        email: email.trim(),
        password: password,
      );
      if (response.session != null) {
        emit(const AuthAuthenticated());
      } else {
        emit(const AuthError('Login failed. Please try again.'));
      }
    } catch (e) {
      final message = _parseError(e.toString());
      emit(AuthError(message));
    }
  }

  Future<void> signOut() async {
    await SupabaseService.signOut();
    emit(const AuthUnauthenticated());
  }

  String _parseError(String raw) {
    if (raw.contains('Invalid login credentials')) {
      return 'Invalid email or password.';
    }
    if (raw.contains('Email not confirmed')) {
      return 'Please confirm your email first.';
    }
    if (raw.contains('network')) {
      return 'Network error. Check your connection.';
    }
    return 'An error occurred. Please try again.';
  }
}
