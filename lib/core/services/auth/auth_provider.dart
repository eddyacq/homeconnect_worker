import 'auth_user.dart';

abstract class AuthProvider {
  Future<void> initialize();

  AuthUser? get currentUser;

  // Phone OTP — Step 1
  Future<void> sendOTP({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  });

  // Phone OTP — Step 2
  Future<AuthUser> verifyOTP({
    required String smsCode,
    required String name,
    required String phone,
    String? verificationId,
  });

  Future<void> logOut();

  Future<void> reloadUser();
}