import 'package:flutter/material.dart';
import '../core/services/api/api_client.dart';

class JobDetailPage extends StatefulWidget {
  final int jobId;

  const JobDetailPage({super.key, required this.jobId});

  @override
  State<JobDetailPage> createState() => _JobDetailPageState();
}

class _JobDetailPageState extends State<JobDetailPage> {
  bool _isLoading = true;
  bool _isResponding = false;
  String? _error;
  Map<String, dynamic>? _job;

  @override
  void initState() {
    super.initState();
    _loadJob();
  }

  Future<void> _loadJob() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await ApiClient.instance.get('/workers/me/jobs', tag: 'JOB_DETAIL');
      final all = (response['data'] as List).map((j) => j as Map<String, dynamic>).toList();
      final match = all.firstWhere((j) => j['id'] == widget.jobId, orElse: () => <String, dynamic>{});

      if (match.isEmpty) {
        setState(() {
          _error = 'Job not found.';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _job = match;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Couldn\'t load this job. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _respond(String action) async {
    if (action == 'decline') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Decline this job?'),
          content: const Text('The client will be notified.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Decline', style: TextStyle(color: Color(0xFFA32D2D))),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _isResponding = true);

    try {
      await ApiClient.instance.patch('/bookings/${widget.jobId}/respond', body: {'action': action});
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _isResponding = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: const Color(0xFFA32D2D)),
      );
    } catch (_) {
      setState(() => _isResponding = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong.'), backgroundColor: Color(0xFFA32D2D)),
      );
    }
  }

  Future<void> _advanceStatus(String nextStatus) async {
    setState(() => _isResponding = true);
    try {
      await ApiClient.instance.patch('/bookings/${widget.jobId}/advance', body: {'status': nextStatus});
      await _loadJob(); // refresh in place — stay on this screen to show next action
    } on ApiException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: const Color(0xFFA32D2D)),
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong.'), backgroundColor: Color(0xFFA32D2D)),
      );
    } finally {
      if (mounted) setState(() => _isResponding = false);
    }
  }

  String _formatDateTime(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} · $hour:$minute $period';
  }

  String _nextStatusFor(String status) {
    const transitions = {
      'confirmed': 'on_the_way',
      'on_the_way': 'in_progress',
      'in_progress': 'completed',
    };
    return transitions[status] ?? status;
  }

  String _actionLabelFor(String status) {
    const labels = {
      'confirmed': "I'm on my way",
      'on_the_way': 'Start job',
      'in_progress': 'Mark as completed',
    };
    return labels[status] ?? 'Update status';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2C2C2A)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Job details', style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600, fontSize: 16)),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF0F6E56)));
    }

    if (_error != null || _job == null) {
      return Center(child: Text(_error ?? 'Something went wrong.', style: const TextStyle(color: Color(0xFF888780))));
    }

    final job = _job!;
    final status = job['status'] as String? ?? 'pending';
    final serviceType = job['serviceType'] as String? ?? 'cleaning';
    final clientName = job['clientName'] as String?;
    final clientPhone = job['clientPhone'] as String?;
    final address = job['address'] as String?;
    final notes = job['notes'] as String?;
    final scheduledAt = job['scheduledAt'] as String?;
    final isPending = status == 'pending';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              serviceType[0].toUpperCase() + serviceType.substring(1),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
            ),
            if (scheduledAt != null) ...[
              const SizedBox(height: 4),
              Text(_formatDateTime(scheduledAt), style: const TextStyle(fontSize: 13.5, color: Color(0xFF888780))),
            ],

            const SizedBox(height: 24),

            if (clientName != null) ...[
              const Text('Client', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441))),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFF8F7F2), borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: const Color(0xFFE6F1FB), borderRadius: BorderRadius.circular(20)),
                      alignment: Alignment.center,
                      child: Text(
                        clientName.isNotEmpty ? clientName[0].toUpperCase() : 'C',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF185FA5)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(clientName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          if (clientPhone != null) Text(clientPhone, style: const TextStyle(fontSize: 12.5, color: Color(0xFF888780))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            if (address != null) ...[
              const Text('Address', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441))),
              const SizedBox(height: 6),
              Text(address, style: const TextStyle(fontSize: 14, color: Color(0xFF2C2C2A), height: 1.4)),
              const SizedBox(height: 20),
            ],

            if (notes != null && notes.isNotEmpty) ...[
              const Text('Notes from client', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441))),
              const SizedBox(height: 6),
              Text(notes, style: const TextStyle(fontSize: 14, color: Color(0xFF2C2C2A), height: 1.4)),
              const SizedBox(height: 20),
            ],

            if (isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _isResponding ? null : () => _respond('decline'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFA32D2D),
                          side: const BorderSide(color: Color(0xFFA32D2D)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Decline', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isResponding ? null : () => _respond('accept'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B6D11),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: _isResponding
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('Accept', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (status == 'confirmed' || status == 'on_the_way' || status == 'in_progress') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isResponding ? null : () => _advanceStatus(_nextStatusFor(status)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F6E56),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isResponding
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_actionLabelFor(status), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                ),
              ),
            ] else if (status == 'completed') ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFEAF3DE), borderRadius: BorderRadius.circular(12)),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF3B6D11)),
                    SizedBox(width: 8),
                    Text('Job completed', style: TextStyle(fontSize: 13.5, color: Color(0xFF3B6D11), fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}