import 'package:flutter/material.dart';
import '../../core/services/api/api_client.dart';
import '../job_detail_page.dart';

class JobsTab extends StatefulWidget {
  const JobsTab({super.key});

  @override
  State<JobsTab> createState() => _JobsTabState();
}

class _JobsTabState extends State<JobsTab> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _allJobs = [];

  static const _activeStatuses = ['confirmed', 'on_the_way', 'in_progress'];

  @override
  void initState() {
    super.initState();
    _loadJobs();
  }

  Future<void> _loadJobs() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await ApiClient.instance.get('/workers/me/jobs', tag: 'JOBS_TAB');
      final data = (response['data'] as List).map((j) => j as Map<String, dynamic>).toList();
      setState(() {
        _allJobs = data;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Couldn\'t load your jobs. Please try again.';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _pendingJobs =>
      _allJobs.where((j) => j['status'] == 'pending').toList();

  List<Map<String, dynamic>> get _activeJobs =>
      _allJobs.where((j) => _activeStatuses.contains(j['status'])).toList();

  Future<void> _respondToJob(int bookingId, String action) async {
    try {
      await ApiClient.instance.patch(
        '/bookings/$bookingId/respond',
        body: {'action': action},
        tag: 'JOB_RESPOND',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(action == 'accept' ? 'Job accepted!' : 'Job declined'),
          backgroundColor: action == 'accept' ? const Color(0xFF3B6D11) : const Color(0xFF888780),
        ),
      );
      _loadJobs();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: const Color(0xFFA32D2D)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong. Please try again.'), backgroundColor: Color(0xFFA32D2D)),
      );
    }
  }

  Future<void> _confirmDecline(int bookingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Decline this job?'),
        content: const Text('The client will be notified and this job won\'t be assigned to you.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Decline', style: TextStyle(color: Color(0xFFA32D2D))),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _respondToJob(bookingId, 'decline');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadJobs,
        color: const Color(0xFF0F6E56),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF0F6E56)));
    }

    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const Icon(Icons.error_outline_rounded, size: 32, color: Color(0xFFA32D2D)),
                  const SizedBox(height: 12),
                  Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: Color(0xFF888780))),
                  const SizedBox(height: 16),
                  TextButton(onPressed: _loadJobs, child: const Text('Try again')),
                ],
              ),
            ),
          ),
        ],
      );
    }

    final pending = _pendingJobs;
    final active = _activeJobs;

    if (pending.isEmpty && active.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(color: const Color(0xFFF1EFE8), borderRadius: BorderRadius.circular(18)),
                    child: const Icon(Icons.work_outline_rounded, size: 28, color: Color(0xFFB4B2A9)),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No jobs right now',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'New job requests will appear here for you to accept or decline.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Color(0xFF888780), height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const Text(
          'Jobs',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
        ),
        const SizedBox(height: 20),

        if (pending.isNotEmpty) ...[
          Row(
            children: [
              const Text('Needs your response', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFFFAEEDA), borderRadius: BorderRadius.circular(10)),
                child: Text(
                  '${pending.length}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF854F0B)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...pending.map((job) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _PendingJobCard(
              job: job,
              onAccept: () => _respondToJob(job['id'], 'accept'),
              onDecline: () => _confirmDecline(job['id']),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => JobDetailPage(jobId: job['id'])))
                  .then((_) => _loadJobs()),
            ),
          )),
          const SizedBox(height: 12),
        ],

        if (active.isNotEmpty) ...[
          const Text('Your active jobs', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
          const SizedBox(height: 12),
          ...active.map((job) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ActiveJobCard(
              job: job,
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => JobDetailPage(jobId: job['id'])))
                  .then((_) => _loadJobs()),
            ),
          )),
        ],
      ],
    );
  }
}

class _PendingJobCard extends StatelessWidget {
  final Map<String, dynamic> job;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onTap;

  const _PendingJobCard({required this.job, required this.onAccept, required this.onDecline, required this.onTap});

  static const _serviceIcons = {
    'cleaning': Icons.cleaning_services_rounded,
    'laundry': Icons.local_laundry_service_rounded,
    'housekeeping': Icons.home_rounded,
    'nanny': Icons.child_care_rounded,
    'babysitter': Icons.favorite_rounded,
  };

  String _formatDate(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final serviceType = job['serviceType'] as String? ?? 'cleaning';
    final clientName = job['clientName'] as String? ?? 'Client';
    final address = job['address'] as String? ?? '';
    final scheduledAt = job['scheduledAt'] as String?;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAEEDA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0D9A8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    alignment: Alignment.center,
                    child: Icon(_serviceIcons[serviceType] ?? Icons.work_outline_rounded, size: 20, color: const Color(0xFF854F0B)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          serviceType[0].toUpperCase() + serviceType.substring(1),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          clientName,
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B5A3A)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (scheduledAt != null)
                  Row(
                    children: [
                      const Icon(Icons.access_time_rounded, size: 14, color: Color(0xFF6B5A3A)),
                      const SizedBox(width: 6),
                      Text(_formatDate(scheduledAt), style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B5A3A))),
                    ],
                  ),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF6B5A3A)),
                      const SizedBox(width: 6),
                      Expanded(child: Text(address, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B5A3A)), overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: OutlinedButton(
                          onPressed: onDecline,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFA32D2D),
                            side: const BorderSide(color: Color(0xFFA32D2D)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            backgroundColor: Colors.white,
                          ),
                          child: const Text('Decline', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: ElevatedButton(
                          onPressed: onAccept,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF3B6D11),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                          child: const Text('Accept', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveJobCard extends StatelessWidget {
  final Map<String, dynamic> job;
  final VoidCallback onTap;

  const _ActiveJobCard({required this.job, required this.onTap});

  static const _serviceIcons = {
    'cleaning': Icons.cleaning_services_rounded,
    'laundry': Icons.local_laundry_service_rounded,
    'housekeeping': Icons.home_rounded,
    'nanny': Icons.child_care_rounded,
    'babysitter': Icons.favorite_rounded,
  };

  static const _statusLabels = {
    'confirmed': 'Confirmed',
    'on_the_way': 'On the way',
    'in_progress': 'In progress',
  };

  String _formatDate(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final serviceType = job['serviceType'] as String? ?? 'cleaning';
    final status = job['status'] as String? ?? 'confirmed';
    final clientName = job['clientName'] as String? ?? 'Client';
    final scheduledAt = job['scheduledAt'] as String?;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F7F2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEDEBE3)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: const Color(0xFFE1F5EE), borderRadius: BorderRadius.circular(12)),
              alignment: Alignment.center,
              child: Icon(_serviceIcons[serviceType] ?? Icons.work_outline_rounded, size: 20, color: const Color(0xFF0F6E56)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    serviceType[0].toUpperCase() + serviceType.substring(1),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [clientName, if (scheduledAt != null) _formatDate(scheduledAt)].join(' · '),
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF888780)),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(color: const Color(0xFFE6F1FB), borderRadius: BorderRadius.circular(10)),
              child: Text(
                _statusLabels[status] ?? status,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xFF185FA5)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}