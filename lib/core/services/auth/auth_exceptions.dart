// — Existing exceptions —
class UserNotLoggedInAuthException implements Exception {}
class GenericAuthException implements Exception {}
class WeakPasswordAuthException implements Exception {}
class EmailAlreadyInUseAuthException implements Exception {}
class InvalidEmailAuthException implements Exception {}
class InvalidCredentialsAuthException implements Exception {}

// — Phone OTP exceptions —
class InvalidOTPAuthException implements Exception {}
class OTPExpiredAuthException implements Exception {}
class InvalidPhoneNumberAuthException implements Exception {}
class TooManyRequestsAuthException implements Exception {}