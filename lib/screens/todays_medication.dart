import 'package:flutter/material.dart';
import 'package:medication_tracker/widgets/constants.dart';
import 'package:provider/provider.dart';
import '../providers/medication_provider.dart';
import '../models/medication.dart';
import '../models/medication_history.dart';
import '../widgets/status_badge.dart' hide MedicationStatus;

class TodayMedicationsScreen extends StatelessWidget {
  const TodayMedicationsScreen({super.key});

  String _formatTime(String time) {
    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final timeOfDay = TimeOfDay(hour: hour, minute: minute);
    final period = timeOfDay.period == DayPeriod.am ? 'AM' : 'PM';
    final displayHour = timeOfDay.hourOfPeriod == 0 ? 12 : timeOfDay.hourOfPeriod;
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  MedicationHistory? _historyFor(
    List<MedicationHistory> todayHistory,
    Medication medication,
    String time,
  ) {
    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    for (final h in todayHistory) {
      if (h.medicationId == medication.id &&
          h.scheduledTime.hour == hour &&
          h.scheduledTime.minute == minute &&
          (h.status == 'taken' || h.status == 'skipped')) {
        return h;
      }
    }
    return null;
  }

  Future<void> _markAsTaken(
    BuildContext context,
    Medication medication,
    String scheduledTime,
  ) async {
    final provider = context.read<MedicationProvider>();
    final timeParts = scheduledTime.split(':');
    final now = DateTime.now();
    final scheduledDateTime = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(timeParts[0]),
      int.parse(timeParts[1]),
    );

    final success = await provider.logMedicationDose(
      medicationId: medication.id!,
      scheduledTime: scheduledDateTime,
      status: 'taken',
      takenTime: DateTime.now(),
    );

    if (success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${medication.name} marked as taken'),
          backgroundColor: AppColors.onTrack,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _markAsSkipped(
    BuildContext context,
    Medication medication,
    String scheduledTime,
  ) async {
    final provider = context.read<MedicationProvider>();
    final timeParts = scheduledTime.split(':');
    final now = DateTime.now();
    final scheduledDateTime = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(timeParts[0]),
      int.parse(timeParts[1]),
    );

    final success = await provider.logMedicationDose(
      medicationId: medication.id!,
      scheduledTime: scheduledDateTime,
      status: 'skipped',
    );

    if (success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${medication.name} marked as skipped'),
          backgroundColor: AppColors.upcoming,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text("Today's medications"),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Consumer<MedicationProvider>(
        builder: (context, provider, child) {
          final medications = provider.activeMedications;

          if (medications.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.medication_outlined, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: AppSpacing.md),
                    Text('No medications for today', style: AppStyles.heading3),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: medications.length,
            itemBuilder: (context, index) {
              final medication = medications[index];

              return Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border, width: 0.75),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: const Icon(
                              Icons.medication,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(medication.name, style: AppStyles.heading3),
                                Text(medication.dosage, style: AppStyles.bodyMedium),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: AppSpacing.lg, color: AppColors.border),
                      ...medication.times.map((time) {
                        final logged = _historyFor(provider.todayHistory, medication, time);
                        return _buildTimeRow(context, medication, time, logged);
                      }),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildTimeRow(
    BuildContext context,
    Medication medication,
    String time,
    MedicationHistory? logged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          const Icon(Icons.access_time, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Text(
            _formatTime(time),
            style: AppStyles.bodyLarge.copyWith(fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          if (logged != null)
            DoseStatusBadge(status: logged.status)
          else ...[
            OutlinedButton.icon(
              onPressed: () => _markAsSkipped(context, medication, time),
              icon: const Icon(Icons.close, size: 16),
              label: const Text('Skip'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            ElevatedButton.icon(
              onPressed: () => _markAsTaken(context, medication, time),
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Take'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.onTrack,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
