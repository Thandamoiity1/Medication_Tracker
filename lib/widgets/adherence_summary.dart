import 'package:flutter/material.dart';
import 'package:medication_tracker/widgets/constants.dart';
import '../providers/medication_provider.dart';

class AdherenceSummary extends StatelessWidget {
  final MedicationProvider provider;

  const AdherenceSummary({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final taken = provider.getTodayTakenCount();
    final scheduled = provider.getTodayScheduledCount();
    final adherence = provider.getTodayAdherence();

    return Row(
      children: [
        Expanded(
          child: MetricTile(
            label: "Today's adherence",
            value: scheduled == 0 ? '—' : '${adherence.toStringAsFixed(0)}%',
            icon: Icons.insights_outlined,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: MetricTile(
            label: 'Doses taken',
            value: '$taken / $scheduled',
            icon: Icons.check_circle_outline,
            color: AppColors.onTrack,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: MetricTile(
            label: 'Active meds',
            value: '${provider.activeMedications.length}',
            icon: Icons.medication_outlined,
            color: AppColors.upcomingAccent,
          ),
        ),
      ],
    );
  }
}
