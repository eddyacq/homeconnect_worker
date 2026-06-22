import 'package:flutter/material.dart';
import '../core/services/auth/auth_service.dart';
import 'phone_entry_page.dart';
import 'home_shell.dart';
import '../core/services/api/api_client.dart';
import 'not_registered_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    final user = AuthService.firebase().currentUser;
    if (user == null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PhoneEntryPage()),
      );
      return;
    }

    // Already logged into Firebase — re-confirm the worker profile still
    // exists (e.g. in case an admin removed them since their last session).
    try {
      final response = await ApiClient.instance.get('/workers/me', tag: 'SPLASH');
      if (!mounted) return;

      if (response['data'] == null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const NotRegisteredPage()),
        );
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()),
      );
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const NotRegisteredPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F6E56),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.work_outline_rounded, size: 44, color: Color(0xFF0F6E56)),
            ),
            const SizedBox(height: 20),
            const Text(
              'HomeCare Connect',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.5),
            ),
            const SizedBox(height: 6),
            const Text('For Workers', style: TextStyle(color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 48),
            const CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
          ],
        ),
      ),
    );
  }
}