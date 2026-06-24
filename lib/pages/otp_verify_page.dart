import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/services/auth/auth_service.dart';
import '../core/services/auth/auth_exceptions.dart';
import '../core/services/api/api_client.dart';
import '../core/services/fcm/fcm_service.dart';
import '../core/services/socket/socket_service.dart';
import 'home_shell.dart';
import 'not_registered_page.dart';

class OtpVerifyPage extends StatefulWidget {
  final String phoneNumber;
  final String verificationId;

  const OtpVerifyPage({
    super.key,
    required this.phoneNumber,
    required this.verificationId,
  });

  @override
  State<OtpVerifyPage> createState() => _OtpVerifyPageState();
}

class _OtpVerifyPageState extends State<OtpVerifyPage> {
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  bool _isLoading = false;
  bool _canResend = false;
  int _secondsLeft = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNodes[0].requestFocus());
  }

  @override
  void dispose() {
    for (var c in _controllers) c.dispose();
    for (var f in _focusNodes) f.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    setState(() {
      _secondsLeft = 60;
      _canResend = false;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft == 0) {
        timer.cancel();
        setState(() => _canResend = true);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  String get _otpCode => _controllers.map((c) => c.text).join();

  Future<void> _verifyOTP() async {
    final code = _otpCode;
    if (code.length < 6) {
      _showError('Please enter the complete 6-digit code');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Note: name/phone params are still required by verifyOTP's signature
      // (shared with the client app's auth provider), but for workers the
      // name is irrelevant here — their real name already lives in Postgres,
      // set by the admin when their profile was created.
      await AuthService.firebase().verifyOTP(
        smsCode: code,
        name: '', // not used for workers — Postgres already has their name
        phone: widget.phoneNumber,
        verificationId: widget.verificationId,
      );

      // Link this Firebase account to the worker's pre-existing Postgres
      // row (created by an admin with a placeholder firebase_uid). Safe
      // to call every login — no-ops if already linked. Must happen
      // BEFORE /workers/me, since that route looks up the user by the
      // real firebase_uid, which won't match yet on a worker's very
      // first login until this runs.
      await ApiClient.instance.post('/workers/link-account', tag: 'LINK_ACCOUNT');

      await FcmService.registerToken();
      await SocketService.instance.connect();

      // Check whether this phone number has a real worker profile.
      // No /auth/sync call here — workers don't self-create accounts.
      final response = await ApiClient.instance.get('/workers/me', tag: 'OTP_VERIFY');

      if (!mounted) return;

      if (response['data'] == null) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const NotRegisteredPage()),
              (route) => false,
        );
        return;
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeShell()),
            (route) => false,
      );
    } on InvalidOTPAuthException {
      setState(() => _isLoading = false);
      _showError('Incorrect code. Please check and try again.');
      _clearBoxes();
    } on OTPExpiredAuthException {
      setState(() => _isLoading = false);
      _showError('Code has expired. Please request a new one.');
      _clearBoxes();
    } on ApiException catch (e) {
      // 404 here can come from either /workers/link-account (no matching
      // phone number at all — never onboarded) or /workers/me (onboarded
      // but somehow still unmatched, which shouldn't happen post-link but
      // is handled the same way defensively either way).
      if (e.statusCode == 404) {
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const NotRegisteredPage()),
              (route) => false,
        );
        return;
      }
      setState(() => _isLoading = false);
      _showError('Verified, but couldn\'t reach the server: ${e.message}');
    } catch (_) {
      setState(() => _isLoading = false);
      _showError('Something went wrong. Please try again.');
    }
  }

  Future<void> _resendOTP() async {
    if (!_canResend) return;
    _clearBoxes();

    await AuthService.firebase().sendOTP(
      phoneNumber: widget.phoneNumber,
      onCodeSent: (verificationId) {
        _startTimer();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('New code sent!'), backgroundColor: Color(0xFF3B6D11)),
        );
      },
      onError: (error) => _showError(error),
    );
  }

  void _clearBoxes() {
    for (var c in _controllers) c.clear();
    _focusNodes[0].requestFocus();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: const Color(0xFFA32D2D)),
    );
  }

  void _onDigitEntered(String value, int index) {
    if (value.isNotEmpty) {
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
        _verifyOTP();
      }
    }
  }

  void _onKeyPressed(RawKeyEvent event, int index) {
    if (event is RawKeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final maskedPhone = widget.phoneNumber.replaceRange(
      widget.phoneNumber.length - 4,
      widget.phoneNumber.length,
      '****',
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2C2C2A)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const Text(
                'Enter verification\ncode',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A), height: 1.2, letterSpacing: -0.5),
              ),
              const SizedBox(height: 10),
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 15, color: Color(0xFF888780)),
                  children: [
                    const TextSpan(text: 'We sent a 6-digit code to '),
                    TextSpan(text: maskedPhone, style: const TextStyle(color: Color(0xFF2C2C2A), fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              const SizedBox(height: 48),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) {
                  return RawKeyboardListener(
                    focusNode: FocusNode(),
                    onKey: (event) => _onKeyPressed(event, index),
                    child: SizedBox(
                      width: 46,
                      height: 56,
                      child: TextFormField(
                        controller: _controllers[index],
                        focusNode: _focusNodes[index],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 1,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF0F6E56)),
                        decoration: InputDecoration(
                          counterText: '',
                          filled: true,
                          fillColor: const Color(0xFFF1EFE8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFF0F6E56), width: 2),
                          ),
                        ),
                        onChanged: (value) => _onDigitEntered(value, index),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 32),
              Center(
                child: _canResend
                    ? GestureDetector(
                  onTap: _resendOTP,
                  child: const Text('Resend code', style: TextStyle(fontSize: 14, color: Color(0xFF0F6E56), fontWeight: FontWeight.w500)),
                )
                    : Text('Resend code in $_secondsLeft seconds', style: const TextStyle(fontSize: 14, color: Color(0xFF888780))),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _verifyOTP,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F6E56),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFF0F6E56).withOpacity(0.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Verify & continue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}