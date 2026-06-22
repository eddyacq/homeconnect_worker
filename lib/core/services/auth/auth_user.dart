import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';

@immutable
class AuthUser {
  final String id;
  final String? email;        // nullable — phone auth users have no email
  final String? displayName;  // the name entered during OTP signup
  final String? phoneNumber;  // set by Firebase phone auth
  final bool isEmailVerified;

  const AuthUser({
    required this.id,
    this.email,
    this.displayName,
    this.phoneNumber,
    required this.isEmailVerified,
  });

  factory AuthUser.fromFirebase(User user) => AuthUser(
    id: user.uid,
    email: user.email,
    displayName: user.displayName,
    phoneNumber: user.phoneNumber,
    isEmailVerified: user.emailVerified,
  );
}