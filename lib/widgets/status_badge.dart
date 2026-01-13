import 'package:flutter/material.dart';
import 'package:medication_tracker/widgets/constants.dart';

enum MedicationStatus { onTrack, upcoming, missedDoses }

class StatusBadge extends StatelessWidget {
  final MedicationStatus status;

  const StatusBadge({super.key, required this.status});

  Color get backgroundColor {
    switch (status) {
      case MedicationStatus.onTrack:
        return AppColors.onTrack;
      case MedicationStatus.upcoming:
        return AppColors.upcoming;
      case MedicationStatus.missedDoses:
        return AppColors.missedDoses;
    }
  }

  String get label {
    switch (status) {
      case MedicationStatus.onTrack:
        return 'On Track';
      case MedicationStatus.upcoming:
        return 'Upcoming';
      case MedicationStatus.missedDoses:
        return 'Missed Doses';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(label, style: AppStyles.badge),
    );
  }
}

class DoseStatusBadge extends StatelessWidget {
  final String status;

  const DoseStatusBadge({super.key, required this.status});

  Color get backgroundColor {
    switch (status.toLowerCase()) {
      case 'taken':
        return AppColors.taken;
      case 'skipped':
        return AppColors.skipped;
      case 'missed':
        return AppColors.missedDoses;
      default:
        return AppColors.textLight;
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: backgroundColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: backgroundColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: backgroundColor),
          const SizedBox(width: 4),
          Text(status, style: AppStyles.badge.copyWith(color: backgroundColor)),
        ],
      ),
    );
  }
}
