import 'package:flutter/material.dart';
import '../core/services/auth/auth_service.dart';
import 'phone_entry_page.dart';

/// Shown when Firebase phone verification succeeds but no matching
/// `workers` row exists in Postgres for this phone number. This is the
/// expected outcome for anyone who isn't an onboarded worker — not an
/// error state, just a dead end with clear next steps.
class NotRegisteredPage extends StatelessWidget {
  const NotRegisteredPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFFAEEDA),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.person_search_rounded,
                  size: 36,
                  color: Color(0xFF854F0B),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Not registered yet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your phone number was verified, but you don\'t have a worker profile with HomeCare Connect yet.\n\nPlease contact your administrator to get set up.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14.5, color: Color(0xFF888780), height: 1.6),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () async {
                    await AuthService.firebase().logOut();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const PhoneEntryPage()),
                          (route) => false,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F6E56),
                    side: const BorderSide(color: Color(0xFF0F6E56)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Try a different number', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}