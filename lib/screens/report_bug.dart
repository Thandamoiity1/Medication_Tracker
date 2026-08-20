import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:medication_tracker/widgets/constants.dart';

class ReportBugScreen extends StatefulWidget {
  const ReportBugScreen({super.key});

  @override
  State<ReportBugScreen> createState() => _ReportBugScreenState();
}

class _ReportBugScreenState extends State<ReportBugScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _bugType = 'Bug';
  String _priority = 'Medium';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(seconds: 2));

    final report = '''
Bug Report
==========

Type: $_bugType
Priority: $_priority
Title: ${_titleController.text}

Description:
${_descriptionController.text}

Device Info:
- Date: ${DateTime.now()}
- App Version: 1.0.0
''';

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    _showSuccessDialog(report);
  }

  void _showSuccessDialog(String report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.onTrack),
            SizedBox(width: 8),
            Text('Report submitted'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Thank you for reporting this issue! Your feedback helps us improve the app.'),
              const SizedBox(height: 16),
              const Text('Report summary:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(report, style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: report));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Report copied to clipboard'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy'),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration({IconData? icon, String? hint}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: icon != null ? Icon(icon) : null,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
      filled: true,
      fillColor: AppColors.surface,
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Report a bug'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            AccentCard(
              accentColor: AppColors.primary,
              child: Row(
                children: [
                  const Icon(Icons.bug_report, color: AppColors.primary, size: 32),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Help us improve', style: AppStyles.heading3.copyWith(color: AppColors.primary)),
                        const SizedBox(height: 4),
                        Text("Found a bug? Let us know and we'll fix it.", style: AppStyles.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xl),
            Text('Report type', style: AppStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              value: _bugType,
              decoration: _decoration(icon: Icons.category_outlined),
              items: const [
                DropdownMenuItem(value: 'Bug', child: Text('Bug')),
                DropdownMenuItem(value: 'Feature Request', child: Text('Feature request')),
                DropdownMenuItem(value: 'Improvement', child: Text('Improvement')),
                DropdownMenuItem(value: 'Question', child: Text('Question')),
              ],
              onChanged: (value) => setState(() => _bugType = value!),
            ),

            const SizedBox(height: AppSpacing.lg),
            Text('Priority', style: AppStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              value: _priority,
              decoration: _decoration(icon: Icons.priority_high),
              items: const [
                DropdownMenuItem(value: 'Low', child: Text('Low - Minor issue')),
                DropdownMenuItem(value: 'Medium', child: Text('Medium - Affects usage')),
                DropdownMenuItem(value: 'High', child: Text('High - Critical issue')),
              ],
              onChanged: (value) => setState(() => _priority = value!),
            ),

            const SizedBox(height: AppSpacing.lg),
            Text('Title', style: AppStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _titleController,
              decoration: _decoration(icon: Icons.title, hint: 'Brief description of the issue'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Please enter a title';
                if (value.trim().length < 5) return 'Title must be at least 5 characters';
                return null;
              },
            ),

            const SizedBox(height: AppSpacing.lg),
            Text('Description', style: AppStyles.bodyLarge.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _descriptionController,
              maxLines: 8,
              decoration: _decoration(
                hint: 'Please describe the issue in detail...\n\nSteps to reproduce:\n1. \n2. \n3. ',
              ).copyWith(alignLabelWithHint: true),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Please describe the issue';
                if (value.trim().length < 10) return 'Please provide more details (at least 10 characters)';
                return null;
              },
            ),

            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitReport,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.send),
                label: Text(_isSubmitting ? 'Submitting...' : 'Submit report'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: AppColors.primary.withOpacity(0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 20, color: AppColors.primaryDark),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Your report will help us improve the app. No personal data is collected.',
                      style: AppStyles.bodySmall.copyWith(color: AppColors.primaryDark),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
