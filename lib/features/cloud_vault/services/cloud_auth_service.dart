import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';
import 'dart:math';
import 'dart:convert';

/// Cloud Authentication Service
/// Handles user sign up, sign in, and password management for cloud vault using Supabase
class CloudAuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get current user
  User? get currentUser => _supabase.auth.currentUser;

  /// Check if user is signed in
  bool get isSignedIn => _supabase.auth.currentUser != null;

  /// Sign up new user
  Future<User?> signUp({
    required String email,
    required String password,
  }) async {
    try {
      // Create Supabase account
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user != null) {
        // Generate unique encryption salt for this user
        final salt = _generateSalt();

        // Store user data including salt in user_profiles table
        await _supabase.from('user_profiles').insert({
          'id': response.user!.id,
          'email': email,
          'encryption_salt': base64Encode(salt),
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      return response.user;
    } on AuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Sign up failed: $e');
    }
  }

  /// Sign in existing user
  Future<User?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return response.user;
    } on AuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Sign in failed: $e');
    }
  }

  /// Sign out
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  /// Get user's encryption salt from database
  Future<Uint8List> getUserSalt() async {
    final userId = currentUser?.id;
    if (userId == null) throw Exception('User not signed in');

    final response = await _supabase
        .from('user_profiles')
        .select('encryption_salt')
        .eq('id', userId)
        .single();

    if (response == null) throw Exception('User data not found');

    final saltString = response['encryption_salt'] as String;
    return base64Decode(saltString);
  }

  /// Generate random salt for encryption key derivation
  Uint8List _generateSalt() {
    return Uint8List.fromList(
      List.generate(32, (_) => Random.secure().nextInt(256)),
    );
  }

  /// Handle Supabase auth exceptions
  String _handleAuthException(AuthException e) {
    // Map Supabase error messages to user-friendly messages
    final message = e.message.toLowerCase();
    
    if (message.contains('password') && message.contains('weak')) {
      return 'Password is too weak. Use at least 6 characters.';
    } else if (message.contains('already registered') || message.contains('already exists')) {
      return 'An account already exists with this email.';
    } else if (message.contains('invalid login credentials') || message.contains('user not found')) {
      return 'Invalid email or password.';
    } else if (message.contains('invalid email')) {
      return 'Invalid email address.';
    } else if (message.contains('email not confirmed')) {
      return 'Please verify your email address.';
    } else {
      return 'Authentication error: ${e.message}';
    }
  }

  /// Reset password via email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Password reset failed: $e');
    }
  }

  /// Listen to auth state changes
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;
  
  /// Get user stream (compatible with old Firebase API)
  Stream<User?> get userChanges => _supabase.auth.onAuthStateChange.map(
    (state) => state.session?.user,
  );
}
