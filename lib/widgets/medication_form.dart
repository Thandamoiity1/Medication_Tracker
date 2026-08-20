import 'package:flutter/material.dart';
import 'package:medication_tracker/widgets/constants.dart';

class MedicationFormData {
  String name;
  String dosage;
  String frequency;
  List<TimeOfDay> reminderTimes;

  MedicationFormData({
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.reminderTimes,
  });
}

const List<String> kFrequencyOptions = [
  'Daily',
  'Twice daily',
  'Three times daily',
  'Custom',
];

/// Shared medication entry form, used by both the Add and Edit screens.
/// Keeping this in one place means schedule/validation changes only
/// need to happen once instead of being kept in sync across two files.
class MedicationForm extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController dosageController;
  final String initialFrequency;
  final List<TimeOfDay> initialTimes;
  final ValueChanged<String> onFrequencyChanged;
  final ValueChanged<List<TimeOfDay>> onTimesChanged;
  final bool isSaving;
  final VoidCallback onSubmit;
  final String submitLabel;

  const MedicationForm({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.dosageController,
    required this.initialFrequency,
    required this.initialTimes,
    required this.onFrequencyChanged,
    required this.onTimesChanged,
    required this.isSaving,
    required this.onSubmit,
    required this.submitLabel,
  });

  @override
  State<MedicationForm> createState() => _MedicationFormState();
}

class _MedicationFormState extends State<MedicationForm> {
  late String _frequency = widget.initialFrequency;
  late List<TimeOfDay> _reminderTimes = List.of(widget.initialTimes);

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Future<void> _selectTime(int index) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTimes[index],
    );
    if (picked != null) {
      setState(() => _reminderTimes[index] = picked);
      widget.onTimesChanged(_reminderTimes);
    }
  }

  void _addReminderTime() {
    setState(() => _reminderTimes.add(TimeOfDay.now()));
    widget.onTimesChanged(_reminderTimes);
  }

  void _removeReminderTime(int index) {
    if (_reminderTimes.length > 1) {
      setState(() => _reminderTimes.removeAt(index));
      widget.onTimesChanged(_reminderTimes);
    }
  }

  InputDecoration _decoration({required String label, required String hint, required IconData icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.textSecondary),
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Medication details', style: AppStyles.heading3),
            const SizedBox(height: AppSpacing.md),

            TextFormField(
              controller: widget.nameController,
              decoration: _decoration(
                label: 'Medication name',
                hint: 'e.g. Aspirin',
                icon: Icons.medication_outlined,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter a medication name';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),

            TextFormField(
              controller: widget.dosageController,
              decoration: _decoration(
                label: 'Dosage',
                hint: 'e.g. 500mg or 2 tablets',
                icon: Icons.monitor_weight_outlined,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter a dosage';
                }
                return null;
              },
            ),

            const SizedBox(height: AppSpacing.xl),
            Text('Schedule', style: AppStyles.heading3),
            const SizedBox(height: AppSpacing.md),

            DropdownButtonFormField<String>(
              value: _frequency,
              decoration: _decoration(
                label: 'Frequency',
                hint: '',
                icon: Icons.repeat,
              ),
              items: kFrequencyOptions
                  .map((freq) => DropdownMenuItem(value: freq, child: Text(freq)))
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() => _frequency = value);
                widget.onFrequencyChanged(value);
              },
            ),

            const SizedBox(height: AppSpacing.lg),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Reminder times',
                  style: AppStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600),
                ),
                TextButton.icon(
                  onPressed: _addReminderTime,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add time'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            ..._reminderTimes.asMap().entries.map((entry) {
              final index = entry.key;
              final time = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.access_time, color: AppColors.primary),
                    title: Text(_formatTime(time), style: AppStyles.bodyLarge),
                    trailing: _reminderTimes.length > 1
                        ? IconButton(
                            icon: const Icon(Icons.delete_outline),
                            color: AppColors.missedDoses,
                            onPressed: () => _removeReminderTime(index),
                          )
                        : null,
                    onTap: () => _selectTime(index),
                  ),
                ),
              );
            }),

            const SizedBox(height: AppSpacing.xl),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: widget.isSaving ? null : widget.onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  elevation: 0,
                ),
                child: widget.isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        widget.submitLabel,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
