import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:medication_tracker/widgets/constants.dart';
import '../models/medication.dart';
import 'status_badge.dart';

class MedicationCard extends StatelessWidget {
  final Medication medication;
  final VoidCallback onTap;

  const MedicationCard({
    super.key,
    required this.medication,
    required this.onTap,
  });

  MedicationStatus _getStatus() {
    // Get the next scheduled time
    final now = DateTime.now();
    final currentTime = TimeOfDay.now();

    // Find next dose time
    for (String time in medication.times) {
      final parts = time.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final doseTime = TimeOfDay(hour: hour, minute: minute);

      // If dose is in the future today
      if (doseTime.hour > currentTime.hour ||
          (doseTime.hour == currentTime.hour &&
              doseTime.minute > currentTime.minute)) {
        // Check if it's within next 2 hours
        final difference =
            (doseTime.hour * 60 + doseTime.minute) -
            (currentTime.hour * 60 + currentTime.minute);
        if (difference <= 120) {
          return MedicationStatus.upcoming;
        }
      }
    }

    return MedicationStatus.onTrack;
  }

  String _getNextReminderText(BuildContext context) {
    final now = DateTime.now();
    final currentTime = TimeOfDay.now();

    // Find next dose time
    for (String time in medication.times) {
      final parts = time.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final doseTime = TimeOfDay(hour: hour, minute: minute);

      // If dose is in the future today
      if (doseTime.hour > currentTime.hour ||
          (doseTime.hour == currentTime.hour &&
              doseTime.minute > currentTime.minute)) {
        return 'Today, ${_formatTime(doseTime)}';
      }
    }

    // Next dose is tomorrow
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

  @override
  Widget build(BuildContext context) {
    final status = _getStatus();

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(medication.name, style: AppStyles.heading3),
                  ),
                  StatusBadge(status: status),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  const Icon(
                    Icons.schedule,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text('Next Reminder:', style: AppStyles.bodySmall),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const SizedBox(width: 20),
                  Text(
                    _getNextReminderText(context),
                    style: AppStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: AppColors.textLight,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
