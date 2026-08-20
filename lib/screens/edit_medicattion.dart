import 'package:flutter/material.dart';
import 'package:medication_tracker/widgets/constants.dart';
import 'package:provider/provider.dart';
import '../models/medication.dart';
import '../providers/medication_provider.dart';
import '../widgets/medication_form.dart';

class EditMedicationScreen extends StatefulWidget {
  final Medication medication;

  const EditMedicationScreen({super.key, required this.medication});

  @override
  State<EditMedicationScreen> createState() => _EditMedicationScreenState();
}

class _EditMedicationScreenState extends State<EditMedicationScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _dosageController;

  late String _frequency;
  late List<TimeOfDay> _reminderTimes;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.medication.name);
    _dosageController = TextEditingController(text: widget.medication.dosage);
    _frequency = widget.medication.frequency;
    _reminderTimes = widget.medication.times.map((timeStr) {
      final parts = timeStr.split(':');
      return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }).toList();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    super.dispose();
  }

  String _timeToString(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _updateMedication() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final provider = context.read<MedicationProvider>();
    final updatedMedication = widget.medication.copyWith(
      name: _nameController.text.trim(),
      dosage: _dosageController.text.trim(),
      frequency: _frequency,
      times: _reminderTimes.map(_timeToString).toList(),
      updatedAt: DateTime.now(),
    );

    final success = await provider.updateMedication(updatedMedication);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medication updated successfully'),
          backgroundColor: AppColors.onTrack,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Failed to update medication'),
          backgroundColor: AppColors.missedDoses,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Edit medication'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: MedicationForm(
        formKey: _formKey,
        nameController: _nameController,
        dosageController: _dosageController,
        initialFrequency: _frequency,
        initialTimes: _reminderTimes,
        onFrequencyChanged: (value) => _frequency = value,
        onTimesChanged: (times) => _reminderTimes = times,
        isSaving: _isSaving,
        onSubmit: _updateMedication,
        submitLabel: 'Update medication',
      ),
    );
  }
}
