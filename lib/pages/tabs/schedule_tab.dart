import 'package:flutter/material.dart';

/// Placeholder for now — a calendar/date-grouped view of confirmed jobs.
/// The Jobs tab already shows active jobs in list form; this is meant to
/// become a proper calendar view once there's enough job volume to need one.
class ScheduleTab extends StatelessWidget {
  const ScheduleTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Text('Schedule', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
              ],
            ),
          ),
          const Expanded(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'Calendar view coming soon.\nSee your active jobs on the Jobs tab for now.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: Color(0xFF888780), height: 1.6),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}