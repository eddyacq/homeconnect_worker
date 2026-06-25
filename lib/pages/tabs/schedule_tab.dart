import 'package:flutter/material.dart';
import '../../core/services/api/api_client.dart';
import '../job_detail_page.dart';

class ScheduleTab extends StatefulWidget {
  const ScheduleTab({super.key});

  @override
  State<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<ScheduleTab> {
  Map<String, List<Map<String, dynamic>>> _grouped = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ApiClient.instance.get('/workers/me/jobs');
      final all = (res['data'] as List).cast<Map<String, dynamic>>();

      // Only show upcoming/active jobs — exclude cancelled
      final relevant = all.where((j) =>
      !['cancelled'].contains(j['status'])
      ).toList();

      // Sort by scheduled_at ascending
      relevant.sort((a, b) {
        final aDate = DateTime.parse(a['scheduledAt'] as String);
        final bDate = DateTime.parse(b['scheduledAt'] as String);
        return aDate.compareTo(bDate);
      });

      // Group by date string e.g. "Mon, Jun 25"
      final grouped = <String, List<Map<String, dynamic>>>{};
      for (final job in relevant) {
        final key = _dateKey(job['scheduledAt'] as String);
        grouped.putIfAbsent(key, () => []).add(job);
      }

      setState(() { _grouped = grouped; _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  String _dateKey(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final jobDay = DateTime(dt.year, dt.month, dt.day);

    if (jobDay == today) return 'Today';
    if (jobDay == tomorrow) return 'Tomorrow';

    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${days[dt.weekday - 1]}, ${months[dt.month - 1]} ${dt.day}';
  }

  String _timeLabel(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  Color _statusColor(String status) {
    return switch (status) {
      'confirmed'   => const Color(0xFF185FA5),
      'on_the_way'  => const Color(0xFF185FA5),
      'in_progress' => const Color(0xFF854F0B),
      'completed'   => const Color(0xFF0F6E56),
      _             => const Color(0xFF888780),
    };
  }

  Color _statusBg(String status) {
    return switch (status) {
      'confirmed'   => const Color(0xFFEBF3FC),
      'on_the_way'  => const Color(0xFFEBF3FC),
      'in_progress' => const Color(0xFFFDF3E7),
      'completed'   => const Color(0xFFE1F5EE),
      _             => const Color(0xFFF1EFE8),
    };
  }

  String _statusLabel(String status) {
    return switch (status) {
      'confirmed'   => 'Confirmed',
      'on_the_way'  => 'On the way',
      'in_progress' => 'In progress',
      'completed'   => 'Completed',
      'pending'     => 'Pending',
      _             => status,
    };
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Schedule',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A))),
                Text(
                  '${_grouped.values.fold(0, (sum, list) => sum + list.length)} jobs',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF888780)),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(
                color: Color(0xFF0F6E56), strokeWidth: 2))
                : _grouped.isEmpty
                ? _emptyState()
                : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: _grouped.length,
                itemBuilder: (_, i) {
                  final dateKey = _grouped.keys.elementAt(i);
                  final jobs = _grouped[dateKey]!;
                  final isToday = dateKey == 'Today';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
                        child: Row(
                          children: [
                            if (isToday)
                              Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F6E56),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text('TODAY',
                                    style: TextStyle(fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        letterSpacing: 0.5)),
                              ),
                            Text(dateKey,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: isToday
                                      ? const Color(0xFF0F6E56)
                                      : const Color(0xFF444441),
                                )),
                            const SizedBox(width: 8),
                            Expanded(child: Container(
                                height: 1,
                                color: const Color(0xFFEDEBE3))),
                          ],
                        ),
                      ),
                      ...jobs.map((job) {
                        final status = job['status'] as String? ?? '';
                        final service = job['serviceType'] as String? ?? '';
                        final clientName = job['clientName'] as String? ?? 'Client';
                        final address = job['address'] as String?;
                        final scheduledAt = job['scheduledAt'] as String?;

                        return GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) =>
                                JobDetailPage(jobId: job['id'] as int)),
                          ).then((_) => _load()),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFEDEBE3)),
                              boxShadow: [BoxShadow(
                                color: Colors.black.withOpacity(0.03),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              )],
                            ),
                            child: Row(
                              children: [
                                // Time column
                                SizedBox(
                                  width: 54,
                                  child: Column(
                                    children: [
                                      Text(
                                        scheduledAt != null
                                            ? _timeLabel(scheduledAt) : '--',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0F6E56),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 48,
                                  margin: const EdgeInsets.symmetric(horizontal: 12),
                                  color: const Color(0xFFEDEBE3),
                                ),
                                // Job info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              service.isNotEmpty
                                                  ? service[0].toUpperCase() + service.substring(1)
                                                  : 'Job',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF1A1A1A),
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: _statusBg(status),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(_statusLabel(status),
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: _statusColor(status),
                                                )),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.person_outline_rounded,
                                              size: 12, color: Color(0xFF9B9A92)),
                                          const SizedBox(width: 4),
                                          Text(clientName,
                                              style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color: Color(0xFF888780))),
                                        ],
                                      ),
                                      if (address != null) ...[
                                        const SizedBox(height: 2),
                                        Row(
                                          children: [
                                            const Icon(Icons.location_on_outlined,
                                                size: 12, color: Color(0xFF9B9A92)),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(address,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 12.5,
                                                      color: Color(0xFF888780))),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded,
                                    size: 18, color: Color(0xFFB4B2A9)),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFE1F5EE),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.calendar_today_rounded,
                  size: 28, color: Color(0xFF0F6E56)),
            ),
            const SizedBox(height: 16),
            const Text('No upcoming jobs',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A))),
            const SizedBox(height: 6),
            const Text('Your confirmed and active jobs will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF888780), height: 1.5)),
          ],
        ),
      ),
    );
  }
}