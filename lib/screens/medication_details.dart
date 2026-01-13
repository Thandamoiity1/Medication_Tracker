import 'package:flutter/material.dart';
import 'package:medication_tracker/screens/edit_medicattion.dart';
import 'package:medication_tracker/widgets/constants.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/medication.dart';
import '../models/medication_history.dart';
import '../providers/medication_provider.dart';
import '../widgets/status_badge.dart' hide MedicationStatus;

class MedicationDetailScreen extends StatefulWidget {
  final Medication medication;

  const MedicationDetailScreen({super.key, required this.medication});

  @override
  State<MedicationDetailScreen> createState() => _MedicationDetailScreenState();
}

class _MedicationDetailScreenState extends State<MedicationDetailScreen> {
  List<MedicationHistory> _history = [];
  bool _isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final provider = context.read<MedicationProvider>();
    final history = await provider.getMedicationHistory(widget.medication.id!);
    setState(() {
      _history = history;
      _isLoadingHistory = false;
    });
  }

  String _formatTime(String time) {
    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final timeOfDay = TimeOfDay(hour: hour, minute: minute);
    final period = timeOfDay.period == DayPeriod.am ? 'AM' : 'PM';
    final displayHour = timeOfDay.hourOfPeriod == 0
        ? 12
        : timeOfDay.hourOfPeriod;
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (date == today) {
      return 'Today, ${DateFormat('hh:mm a').format(dateTime)}';
    } else if (date == yesterday) {
      return 'Yesterday, ${DateFormat('hh:mm a').format(dateTime)}';
    } else {
      return DateFormat('MMM d, hh:mm a').format(dateTime);
    }
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Medication'),
        content: Text(
          'Are you sure you want to delete ${widget.medication.name}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<MedicationProvider>().deleteMedication(
                widget.medication.id!,
              );
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to home
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.missedDoses),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.medication.name),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      EditMedicationScreen(medication: widget.medication),
                ),
              ).then((_) => Navigator.pop(context));
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Medication Details Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.background,
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Medication Details', style: AppStyles.heading3),
                  const SizedBox(height: AppSpacing.md),
                  _buildDetailRow(
                    icon: Icons.medication,
                    label: 'Dosage',
                    value: widget.medication.dosage,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _buildDetailRow(
                    icon: Icons.repeat,
                    label: 'Frequency',
                    value: widget.medication.frequency,
                  ),
                ],
              ),
            ),

            // Reminder Schedule Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reminder Schedule', style: AppStyles.heading3),
                  const SizedBox(height: AppSpacing.md),
                  ...widget.medication.times.map((time) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.notifications_outlined,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(_formatTime(time), style: AppStyles.bodyLarge),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),

            // Dose History Section
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dose History', style: AppStyles.heading3),
                  const SizedBox(height: AppSpacing.md),
                  _isLoadingHistory
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.lg),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      : _history.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.history,
                                  size: 48,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'No history yet',
                                  style: AppStyles.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _history.length,
                          separatorBuilder: (context, index) => const Divider(),
                          itemBuilder: (context, index) {
                            final historyItem = _history[index];
                            return _buildHistoryItem(historyItem);
                          },
                        ),
                ],
              ),
            ),

            // Delete Button
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _showDeleteDialog,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete Medication'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.missedDoses,
                    side: const BorderSide(color: AppColors.missedDoses),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: AppSpacing.sm),
        Text('$label: ', style: AppStyles.bodyMedium),
        Text(
          value,
          style: AppStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildHistoryItem(MedicationHistory history) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDateTime(history.scheduledTime),
                  style: AppStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (history.takenTime != null &&
                    history.status == MedicationStatus.taken)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Taken at ${DateFormat('hh:mm a').format(history.takenTime!)}',
                      style: AppStyles.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          DoseStatusBadge(status: history.status),
        ],
      ),
    );
  }
}
