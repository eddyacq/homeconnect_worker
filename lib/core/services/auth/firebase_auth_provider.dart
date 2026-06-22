import 'package:firebase_auth/firebase_auth.dart'
    show
    FirebaseAuth,
    FirebaseAuthException,
    PhoneAuthCredential,
    PhoneAuthProvider;
import 'package:firebase_core/firebase_core.dart';
import '../../../firebase_options.dart';
import 'auth_exceptions.dart';
import 'auth_provider.dart';
import 'auth_user.dart' show AuthUser;
import '../firestore/firestore_service.dart';

class FirebaseAuthProvider implements AuthProvider {
  // Holds the verificationId between sendOTP and verifyOTP calls
  String? _verificationId;

  // ─── Initialize Firebase ───────────────────────────────────────────────────

  @override
  Future<void> initialize() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  // ─── Current User ──────────────────────────────────────────────────────────

  @override
  AuthUser? get currentUser {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      return AuthUser.fromFirebase(user);
    } else {
      return null;
    }
  }

  // ─── Phone OTP — Step 1: Send OTP ─────────────────────────────────────────
  // phoneNumber must include country code e.g. '+233201234567'

  Future<void> sendOTP({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phoneNumber,

      // Android only: auto-reads the SMS and signs in without user input
      verificationCompleted: (PhoneAuthCredential credential) async {
        try {
          await FirebaseAuth.instance.signInWithCredential(credential);
        } catch (_) {
          onError('Auto-verification failed. Please enter the code manually.');
        }
      },

      verificationFailed: (FirebaseAuthException e) {
        if (e.code == 'invalid-phone-number') {
          onError('Invalid phone number. Use format: +233XXXXXXXXX');
        } else if (e.code == 'too-many-requests') {
          onError('Too many attempts. Please wait before trying again.');
        } else {
          onError('Failed to send OTP: ${e.message}');
        }
      },

      codeSent: (String verificationId, int? resendToken) {
        _verificationId = verificationId;
        onCodeSent(verificationId);
      },

      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
      },

      timeout: const Duration(seconds: 60),
    );
  }

  // ─── Phone OTP — Step 2: Verify OTP & sign in ─────────────────────────────

  Future<AuthUser> verifyOTP({
    required String smsCode,
    required String name,
    required String phone,
    String? verificationId, // optional override; uses stored _verificationId
  }) async {
    final id = verificationId ?? _verificationId;
    if (id == null) throw GenericAuthException();

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: id,
        smsCode: smsCode,
      );

      final userCredential =
      await FirebaseAuth.instance.signInWithCredential(credential);

      final user = userCredential.user;
      if (user == null) throw UserNotLoggedInAuthException();

      // Save display name on the Firebase Auth profile
      await user.updateDisplayName(name);

      // Create or update the Firestore user document
      // final firestore = FirestoreService();
      // await firestore.createUserDocument(
      //   uid: user.uid,
      //   name: name,
      //   phone: phone,
      //   email: user.email ?? '',
      // );

      return AuthUser.fromFirebase(user);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-verification-code') {
        throw InvalidOTPAuthException();
      } else if (e.code == 'session-expired') {
        throw OTPExpiredAuthException();
      } else {
        throw GenericAuthException();
      }
    } catch (_) {
      throw GenericAuthException();
    }
  }

  // ─── Log Out ───────────────────────────────────────────────────────────────

  @override
  Future<void> logOut() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseAuth.instance.signOut();
      _verificationId = null;
    } else {
      throw UserNotLoggedInAuthException();
    }
  }

  // ─── Reload User ───────────────────────────────────────────────────────────

  @override
  Future<void> reloadUser() async {
    await FirebaseAuth.instance.currentUser?.reload();
  }

// ─── Removed — not needed for phone auth ──────────────────────────────────
// createUser (email/password) → replaced by verifyOTP
// logIn (email/password)      → replaced by verifyOTP
// sendEmailVerification       → not applicable for phone auth
}