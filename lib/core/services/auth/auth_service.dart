import 'auth_provider.dart';
import 'auth_user.dart';
import 'firebase_auth_provider.dart';

class AuthService implements AuthProvider {
  final AuthProvider provider;
  const AuthService(this.provider);

  factory AuthService.firebase() => AuthService(FirebaseAuthProvider());

  @override
  Future<void> initialize() => provider.initialize();

  @override
  AuthUser? get currentUser => provider.currentUser;

  // Phone OTP — Step 1: send OTP to phone number
  @override
  Future<void> sendOTP({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) =>
      provider.sendOTP(
        phoneNumber: phoneNumber,
        onCodeSent: onCodeSent,
        onError: onError,
      );

  // Phone OTP — Step 2: verify the code and sign in
  @override
  Future<AuthUser> verifyOTP({
    required String smsCode,
    required String name,
    required String phone,
    String? verificationId,
  }) =>
      provider.verifyOTP(
        smsCode: smsCode,
        name: name,
        phone: phone,
        verificationId: verificationId,
      );

  @override
  Future<void> logOut() => provider.logOut();

  @override
  Future<void> reloadUser() => provider.reloadUser();
}