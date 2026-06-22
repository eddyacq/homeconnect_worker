import 'package:flutter/material.dart';
import '../../core/services/auth/auth_service.dart';
import '../../core/services/api/api_client.dart';
import '../phone_entry_page.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _isLoading = true;
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final response = await ApiClient.instance.get('/workers/me', tag: 'PROFILE_TAB');
      setState(() {
        _profile = response['data'];
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF0F6E56)));
    }

    final profile = _profile;
    final name = profile?['name'] as String? ?? 'Worker';
    final phone = profile?['phone'] as String? ?? '';
    final rating = double.tryParse(profile?['ratingAverage']?.toString() ?? '0') ?? 0;
    final ratingCount = profile?['ratingCount'] ?? 0;
    final jobsCompleted = profile?['jobsCompleted'] ?? 0;
    final skills = (profile?['skills'] as String? ?? '').split(',').where((s) => s.isNotEmpty).toList();
    final languages = (profile?['languages'] as String? ?? '').split(',').where((s) => s.isNotEmpty).toList();
    final isChildcareVerified = profile?['isChildcareVerified'] == true;
    final adminRemark = profile?['adminRemark'] as String?;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
            const SizedBox(height: 20),

            Center(
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(color: const Color(0xFFE1F5EE), borderRadius: BorderRadius.circular(32)),
                    alignment: Alignment.center,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'W',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Color(0xFF0F6E56)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  if (phone.isNotEmpty) Text(phone, style: const TextStyle(fontSize: 13, color: Color(0xFF888780))),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.star_rounded, size: 16, color: Color(0xFFEF9F27)),
                      const SizedBox(width: 3),
                      Text(rating > 0 ? rating.toStringAsFixed(1) : 'New', style: const TextStyle(fontSize: 13, color: Color(0xFF888780))),
                      if (ratingCount > 0) Text(' ($ratingCount reviews)', style: const TextStyle(fontSize: 13, color: Color(0xFF888780))),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: const Color(0xFFF8F7F2), borderRadius: BorderRadius.circular(14)),
                    child: Column(
                      children: [
                        Text('$jobsCompleted', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                        const Text('Jobs completed', style: TextStyle(fontSize: 11.5, color: Color(0xFF888780))),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            if (skills.isNotEmpty || languages.isNotEmpty) const SizedBox(height: 20),
            if (skills.isNotEmpty) ...[
              const Text('Skills', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441))),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ...skills.map((s) => _Chip(label: s[0].toUpperCase() + s.substring(1))),
                  if (isChildcareVerified) const _Chip(label: 'Childcare verified ✓', isVerified: true),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (languages.isNotEmpty) ...[
              const Text('Languages', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441))),
              const SizedBox(height: 6),
              Text(languages.join(', '), style: const TextStyle(fontSize: 14, color: Color(0xFF2C2C2A))),
            ],

            if (adminRemark != null && adminRemark.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFF8F7F2), borderRadius: BorderRadius.circular(14)),
                child: Text(
                  '"$adminRemark"',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF666560), fontStyle: FontStyle.italic, height: 1.5),
                ),
              ),
            ],

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await AuthService.firebase().logOut();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const PhoneEntryPage()),
                        (route) => false,
                  );
                },
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Log out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF888780),
                  side: const BorderSide(color: Color(0xFFE5E3D9)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool isVerified;

  const _Chip({required this.label, this.isVerified = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isVerified ? const Color(0xFFEAF3DE) : const Color(0xFFE1F5EE),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: isVerified ? const Color(0xFF3B6D11) : const Color(0xFF0F6E56)),
      ),
    );
  }
}