import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import '../config/supabase_config.dart';
import '../network/dio_client.dart';
import 'api_service.dart';
import 'device_context_service.dart';
import 'fast_storage_service.dart';
import 'offline_queue_service.dart';

/// Production-ready Firebase auth service.
/// Supports: Google Sign-In (v7 API), Email/Password.
/// The JWT (ID token) is sent as `Authorization: Bearer <token>`
/// to all backend API calls. Backend verifies with firebase_admin.
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  FirebaseAuth get _auth => FirebaseAuth.instance;
  static const String _webClientId = '745766971944-p6e287vftbuha15938lrcnis87eoaq46.apps.googleusercontent.com';

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: kIsWeb ? _webClientId : null,
    serverClientId: kIsWeb ? null : _webClientId,
    scopes: const <String>[
      'email',
      'profile',
    ],
  );

  // ─── Current state ───────────────────────────────────────
  User? get currentUser {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }
  bool get isLoggedIn => currentUser != null;
  Stream<User?> get authStateChanges {
    try {
      return FirebaseAuth.instance.authStateChanges();
    } catch (_) {
      return const Stream.empty();
    }
  }

  String? _userRole;
  String? get userRole => _userRole;

  void setUserRole(String? role) {
    _userRole = role;
  }

  Future<String?> fetchUserRole(String uid) async {
    try {
      final client = SupabaseConfig.client;

      // Check workers table first — this is the source of truth for worker identity
      final workerDoc = await client
          .from('workers')
          .select('id')
          .eq('id', uid)
          .maybeSingle();
      if (workerDoc != null) {
        _userRole = 'worker';
        debugPrint('Role fetched: $_userRole');
        return _userRole;
      }

      // Fall back to users table role
      final res = await client
          .from('users')
          .select('role')
          .eq('id', uid)
          .maybeSingle();
      if (res != null && res['role'] != null) {
        final dbRole = res['role'] as String;
        if (dbRole == 'employer') {
          _userRole = 'customer';
        } else {
          _userRole = dbRole;
        }
        debugPrint('Role fetched: $_userRole');
        return _userRole;
      }
    } catch (e) {
      debugPrint('[AUTH_SERVICE] Error fetching user role from Supabase: $e');
    }
    debugPrint('Role fetched: null');
    return null;
  }

  // ─── 1. Google Sign-In ────────────────────────────────────
  /// Signs in with Google.
  /// Returns the signed-in [UserCredential], or null if the user cancelled.
  Future<UserCredential?> signInWithGoogle() async {
    try {
      debugPrint('[AUTH] signInWithGoogle: Starting...');
      final UserCredential userCredential;
      if (kIsWeb) {
        debugPrint('[AUTH] signInWithGoogle: Using web popup flow');
        final googleProvider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile')
          ..setCustomParameters({'prompt': 'select_account'});
        try {
          userCredential = await _auth.signInWithPopup(googleProvider);
        } on FirebaseAuthException catch (e) {
          if (e.code == 'popup-closed-by-user' || e.code == 'cancelled-popup-request') {
            debugPrint('[AUTH] signInWithGoogle: Web popup cancelled (${e.code})');
            return null;
          }
          if (e.code == 'popup-blocked') {
            throw FirebaseAuthException(
              code: 'popup-blocked',
              message: 'Google Sign-In pop-up was blocked by your browser. Please allow pop-ups and try again.',
            );
          }
          rethrow;
        }
        debugPrint('[AUTH] signInWithGoogle: Popup completed successfully');
      } else {
        debugPrint('[AUTH] signInWithGoogle: Using native flow');
        try {
          await _googleSignIn.signOut();
        } catch (_) {}
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          debugPrint('[AUTH] signInWithGoogle: User cancelled (native)');
          return null;
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        if (googleAuth.idToken == null && googleAuth.accessToken == null) {
          throw Exception('Google Sign-In failed: neither idToken nor accessToken was returned by Google Play Services.');
        }

        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        userCredential =
            await _auth.signInWithCredential(credential);
        debugPrint('[AUTH] signInWithGoogle: Native credential sign-in completed');
      }

      final user = userCredential.user;
      debugPrint('[AUTH] signInWithGoogle: Firebase auth SUCCESS — uid=${user?.uid}');

      if (user != null) {
        await _syncUserToBackend(user, provider: 'google');
        await DeviceContextService.instance.loadForUser(user.uid);
      }

      return userCredential;
    } on PlatformException catch (e) {
      debugPrint('Google Sign-In PlatformException: ${e.code} - ${e.message}');
      if (e.code == 'sign_in_failed') {
        throw PlatformException(
          code: 'sign_in_failed',
          message: 'Sign-in failed. Please check SHA configuration.',
        );
      } else if (e.code == 'sign_in_cancelled') {
        throw PlatformException(
          code: 'sign_in_cancelled',
          message: 'User cancelled',
        );
      }
      rethrow;
    } on FirebaseAuthException catch (e) {
      debugPrint('Google Sign-In FirebaseAuthException: ${e.code} - ${e.message}');
      if (e.code == 'account-exists-with-different-credential') {
        throw FirebaseAuthException(
          code: 'account-exists-with-different-credential',
          message: 'An account already exists with a different credential. Please use email/password login.',
        );
      } else if (e.code == 'unauthorized-domain') {
        throw FirebaseAuthException(
          code: 'unauthorized-domain',
          message: 'This host is not authorized for Google Sign-In. Open the app using http://localhost:3000/ (or add this domain in Firebase Console → Authentication → Settings → Authorized domains).',
        );
      } else if (e.code == 'operation-not-allowed') {
        throw FirebaseAuthException(
          code: 'operation-not-allowed',
          message: 'Google Sign-In is disabled in Firebase Console. Enable Google under Authentication → Sign-in method.',
        );
      }
      rethrow;
    } catch (e) {
      debugPrint('Google Sign-In Error: $e');
      rethrow;
    }
  }

  Future<void> _syncUserToBackend(User user, {String provider = 'email', String? explicitName}) async {
    try {
      final phone = (user.phoneNumber?.isNotEmpty == true) ? user.phoneNumber : null;
      final name = (explicitName != null && explicitName.isNotEmpty)
          ? explicitName
          : (user.displayName ?? '');
      await ApiService.client.post(
        '/v1/users/sync',
        data: {
          'uid': user.uid,
          'email': user.email,
          'name': name,
          'phone': ?phone,
          'photo_url': ?user.photoURL,
          'provider': provider,
        },
      );
    } catch (e) {
      // Don't block sign-in if backend sync fails — ensure_db_user middleware provisions on next API call.
      debugPrint('[AUTH] Backend sync failed (non-fatal): $e');
    }
  }

  // ─── 2. Email/Password Sign-In ────────────────────────────
  /// Signs in with email and password. Returns the signed-in [User].
  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (result.user == null) throw Exception('Sign-in returned null user');
      await _syncUserToBackend(result.user!, provider: 'email');
      await DeviceContextService.instance.loadForUser(result.user!.uid);
      return result.user!;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          throw Exception('No account found with this email');
        case 'wrong-password':
          throw Exception('Incorrect password');
        case 'invalid-email':
          throw Exception('Invalid email address');
        case 'user-disabled':
          throw Exception('This account has been disabled');
        case 'invalid-credential':
          throw Exception('Invalid email or password');
        default:
          throw Exception(e.message ?? 'Sign-in failed');
      }
    }
  }

  // ─── 3. Email/Password Sign-Up ────────────────────────────
  /// Creates a new account with email and password.
  Future<User> signUpWithEmail({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (result.user == null) throw Exception('Sign-up returned null user');
      
      // Update display name in Firebase Auth
      await result.user!.updateDisplayName(name.trim());
      await result.user!.reload();
      
      final updatedUser = _auth.currentUser ?? result.user!;
      await _syncUserToBackend(updatedUser, provider: 'email', explicitName: name.trim());
      await DeviceContextService.instance.loadForUser(updatedUser.uid);
      return updatedUser;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          throw Exception('An account already exists with this email');
        case 'weak-password':
          throw Exception('Password is too weak. Use at least 6 characters.');
        case 'invalid-email':
          throw Exception('Invalid email address');
        default:
          throw Exception(e.message ?? 'Sign-up failed');
      }
    }
  }

  // ─── 4. Password Reset ────────────────────────────────────
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          throw Exception('No account found with this email');
        case 'invalid-email':
          throw Exception('Invalid email address');
        default:
          throw Exception(e.message ?? 'Failed to send reset email');
      }
    }
  }

  // ─── 5. Get JWT (for backend API calls) ───────────────────
  /// Returns a fresh Firebase ID token (JWT).
  Future<String?> getIdToken({bool forceRefresh = false}) async {
    return await _auth.currentUser?.getIdToken(forceRefresh);
  }

  /// Convenience: returns the full Authorization header value.
  Future<Map<String, String>> getAuthHeaders() async {
    final token = await getIdToken();
    if (token == null) throw Exception('Not authenticated');
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  // ─── 6. Sign out ──────────────────────────────────────────
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    _userRole = null;
    try {
      DioClient.invalidateCache();
    } catch (_) {}
    try {
      await DeviceContextService.instance.resetForAccountSwitch();
    } catch (_) {}
    try {
      await OfflineQueueService().resetForAccountSwitch();
    } catch (_) {}
    try {
      FastStorageService.instance.clearSessionCache();
    } catch (_) {}
    await _auth.signOut();
  }
}
