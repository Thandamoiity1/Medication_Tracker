import 'package:flutter/material.dart';
import 'package:medication_tracker/widgets/constants.dart';
import '../models/medication.dart';
import '../models/medication_history.dart' hide MedicationStatus;
import 'status_badge.dart';

class MedicationCard extends StatelessWidget {
  final Medication medication;
  final List<MedicationHistory> todayHistory;
  final VoidCallback onTap;

  const MedicationCard({
    super.key,
    required this.medication,
    required this.onTap,
    this.todayHistory = const [],
  });

  /// Finds today's logged history entry (if any) matching a given
  /// scheduled HH:mm string for this medication.
  MedicationHistory? _historyFor(String time) {
    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    for (final h in todayHistory) {
      if (h.medicationId == medication.id &&
          h.scheduledTime.hour == hour &&
          h.scheduledTime.minute == minute) {
        return h;
      }
    }
    return null;
  }

  /// Determines the card's overall status by checking whether any of
  /// today's already-passed scheduled times were never logged as taken
  /// or skipped (missed), otherwise whether a dose is due soon.
  MedicationStatus _getStatus() {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;

    bool hasMissed = false;
    int? soonestUpcomingMinutes;

    for (final time in medication.times) {
      final parts = time.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final doseMinutes = hour * 60 + minute;

      final history = _historyFor(time);
      final alreadyLogged = history != null &&
          (history.status == 'taken' || history.status == 'skipped');

      if (doseMinutes < currentMinutes) {
        if (!alreadyLogged) hasMissed = true;
      } else {
        final untilDose = doseMinutes - currentMinutes;
        if (soonestUpcomingMinutes == null || untilDose < soonestUpcomingMinutes) {
          soonestUpcomingMinutes = untilDose;
        }
      }
    }

    if (hasMissed) return MedicationStatus.missedDoses;
    if (soonestUpcomingMinutes != null && soonestUpcomingMinutes <= 120) {
      return MedicationStatus.upcoming;
    }
    return MedicationStatus.onTrack;
  }

  String _getNextReminderText() {
    final now = DateTime.now();
    final currentTime = TimeOfDay.now();

    for (String time in medication.times) {
      final parts = time.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final doseTime = TimeOfDay(hour: hour, minute: minute);

      if (doseTime.hour > currentTime.hour ||
          (doseTime.hour == currentTime.hour && doseTime.minute > currentTime.minute)) {
        return 'Today, ${_formatTime(doseTime)}';
      }
    }

    if (medication.times.isNotEmpty) {
      final parts = medication.times.first.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final doseTime = TimeOfDay(hour: hour, minute: minute);
      return 'Tomorrow, ${_formatTime(doseTime)}';
    }

    return 'No upcoming reminders';
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Color _accentFor(MedicationStatus status) {
    switch (status) {
      case MedicationStatus.onTrack:
        return AppColors.onTrack;
      case MedicationStatus.upcoming:
        return AppColors.upcomingAccent;
      case MedicationStatus.missedDoses:
        return AppColors.missedAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _getStatus();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AccentCard(
        accentColor: _accentFor(status),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(medication.name, style: AppStyles.heading3),
                      const SizedBox(height: 2),
                      Text(medication.dosage, style: AppStyles.bodyMedium),
                    ],
                  ),
                ),
                StatusBadge(status: status),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(height: 0.75, color: AppColors.border),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Icon(Icons.schedule, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text('Next reminder', style: AppStyles.bodySmall),
                const Spacer(),
                Text(
                  _getNextReminderText(),
                  style: AppStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 18, color: AppColors.textLight),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
