import 'package:flutter/material.dart';
import 'package:medication_tracker/widgets/constants.dart';

enum MedicationStatus { onTrack, upcoming, missedDoses }

class StatusBadge extends StatelessWidget {
  final MedicationStatus status;

  const StatusBadge({super.key, required this.status});

  Color get _textColor {
    switch (status) {
      case MedicationStatus.onTrack:
        return AppColors.onTrack;
      case MedicationStatus.upcoming:
        return AppColors.upcoming;
      case MedicationStatus.missedDoses:
        return AppColors.missedDoses;
    }
  }

  Color get _bgColor {
    switch (status) {
      case MedicationStatus.onTrack:
        return AppColors.onTrackBg;
      case MedicationStatus.upcoming:
        return AppColors.upcomingBg;
      case MedicationStatus.missedDoses:
        return AppColors.missedDosesBg;
    }
  }

  String get label {
    switch (status) {
      case MedicationStatus.onTrack:
        return 'On track';
      case MedicationStatus.upcoming:
        return 'Upcoming';
      case MedicationStatus.missedDoses:
        return 'Missed dose';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: _textColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: AppStyles.badge.copyWith(color: _textColor)),
        ],
      ),
    );
  }
}

class DoseStatusBadge extends StatelessWidget {
  final String status;

  const DoseStatusBadge({super.key, required this.status});

  Color get _textColor {
    switch (status.toLowerCase()) {
      case 'taken':
        return AppColors.taken;
      case 'skipped':
        return AppColors.skipped;
      case 'missed':
        return AppColors.missedDoses;
      default:
        return AppColors.textSecondary;
    }
  }

  Color get _bgColor {
    switch (status.toLowerCase()) {
      case 'taken':
        return AppColors.onTrackBg;
      case 'skipped':
        return AppColors.upcomingBg;
      case 'missed':
        return AppColors.missedDosesBg;
      default:
        return AppColors.border;
    }
  }

  IconData get icon {
    switch (status.toLowerCase()) {
      case 'taken':
        return Icons.check_circle_outline;
      case 'skipped':
        return Icons.remove_circle_outline;
      case 'missed':
        return Icons.cancel_outlined;
      default:
        return Icons.help_outline;
    }
  }

  String get _label {
    switch (status.toLowerCase()) {
      case 'taken':
        return 'Taken';
      case 'skipped':
        return 'Skipped';
      case 'missed':
        return 'Missed';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _textColor),
          const SizedBox(width: 4),
          Text(_label, style: AppStyles.badge.copyWith(color: _textColor)),
        ],
      ),
    );
  }
}
