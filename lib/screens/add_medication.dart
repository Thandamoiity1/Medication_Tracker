import 'package:flutter/material.dart';
import 'package:medication_tracker/widgets/constants.dart';
import 'package:provider/provider.dart';
import '../models/medication.dart';
import '../providers/medication_provider.dart';
import '../widgets/medication_form.dart';

class AddMedicationScreen extends StatefulWidget {
  const AddMedicationScreen({super.key});

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();

  String _frequency = 'Daily';
  List<TimeOfDay> _reminderTimes = [TimeOfDay.now()];
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    super.dispose();
  }

  String _timeToString(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _saveMedication() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final provider = context.read<MedicationProvider>();
    final medication = Medication(
      name: _nameController.text.trim(),
      dosage: _dosageController.text.trim(),
      frequency: _frequency,
      times: _reminderTimes.map(_timeToString).toList(),
    );

    final success = await provider.addMedication(medication);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medication added successfully'),
          backgroundColor: AppColors.onTrack,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Failed to add medication'),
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
        title: const Text('Add medication'),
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
        onSubmit: _saveMedication,
        submitLabel: 'Save medication',
      ),
    );
  }
}
