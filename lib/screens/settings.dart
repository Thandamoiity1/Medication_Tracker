import 'package:flutter/material.dart';
import 'package:medication_tracker/screens/report_bug.dart';
import 'package:medication_tracker/widgets/constants.dart';
import 'package:provider/provider.dart';
import '../providers/medication_provider.dart';
import '../services/notification_service.dart';
import '../services/database_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  int _pendingNotifications = 0;

  @override
  void initState() {
    super.initState();
    _checkNotificationStatus();
  }

  Future<void> _checkNotificationStatus() async {
    final notifService = NotificationService.instance;
    final enabled = await notifService.areNotificationsEnabled();
    final pending = await notifService.getPendingNotifications();

    if (!mounted) return;
    setState(() {
      _notificationsEnabled = enabled;
      _pendingNotifications = pending.length;
    });
  }

  Future<void> _showClearDataDialog() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all data'),
        content: const Text(
          'This will delete all medications and history. This action cannot be undone.\n\nAre you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.missedDoses),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await DatabaseService.instance.deleteAllData();
        await NotificationService.instance.cancelAllNotifications();

        if (mounted) {
          await context.read<MedicationProvider>().refresh();
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('All data cleared successfully'),
              backgroundColor: AppColors.onTrack,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to clear data: $e'),
              backgroundColor: AppColors.missedDoses,
            ),
          );
        }
      }
    }
  }

  Future<void> _showAboutDialog() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About Medication Tracker'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Medication Tracker', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('Version 1.0.0'),
              SizedBox(height: 16),
              Text('A simple and effective app to help you track your medications and never miss a dose.'),
              SizedBox(height: 16),
              Text('Features:', style: TextStyle(fontWeight: FontWeight.w600)),
              SizedBox(height: 8),
              Text('• Multiple medication reminders'),
              Text('• Dose history tracking'),
              Text('• Adherence statistics'),
              Text('• Offline functionality'),
              SizedBox(height: 16),
              Text('Built with Flutter', style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: ListView(
        children: [
          _buildSectionHeader('Notifications'),
          _buildSettingCard(
            children: [
              _buildInfoTile(
                icon: Icons.notifications_outlined,
                title: 'Notification status',
                subtitle: _notificationsEnabled ? 'Enabled' : 'Disabled',
                trailing: Icon(
                  _notificationsEnabled ? Icons.check_circle : Icons.cancel,
                  color: _notificationsEnabled ? AppColors.onTrack : AppColors.missedDoses,
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              _buildInfoTile(
                icon: Icons.schedule,
                title: 'Scheduled reminders',
                subtitle: '$_pendingNotifications pending notifications',
                trailing: IconButton(
                  icon: const Icon(Icons.refresh, color: AppColors.primary),
                  onPressed: _checkNotificationStatus,
                ),
              ),
            ],
          ),

          _buildSectionHeader('Statistics'),
          _buildSettingCard(
            children: [
              Consumer<MedicationProvider>(
                builder: (context, provider, child) {
                  return Column(
                    children: [
                      _buildInfoTile(
                        icon: Icons.medication,
                        title: 'Total medications',
                        subtitle: '${provider.activeMedications.length} active',
                      ),
                      const Divider(height: 1, color: AppColors.border),
                      _buildInfoTile(
                        icon: Icons.history,
                        title: "Today's doses",
                        subtitle: '${provider.getTodayTakenCount()} of ${provider.getTodayScheduledCount()} taken',
                      ),
                      const Divider(height: 1, color: AppColors.border),
                      _buildInfoTile(
                        icon: Icons.analytics_outlined,
                        title: "Today's adherence",
                        subtitle: '${provider.getTodayAdherence().toStringAsFixed(1)}%',
                      ),
                    ],
                  );
                },
              ),
            ],
          ),

          _buildSectionHeader('Data management'),
          _buildSettingCard(
            children: [
              _buildActionTile(
                icon: Icons.delete_outline,
                title: 'Clear all data',
                subtitle: 'Delete all medications and history',
                onTap: _showClearDataDialog,
                textColor: AppColors.missedDoses,
              ),
            ],
          ),

          _buildSectionHeader('About'),
          _buildSettingCard(
            children: [
              _buildActionTile(
                icon: Icons.info_outline,
                title: 'About app',
                subtitle: 'Version 1.0.0',
                onTap: _showAboutDialog,
              ),
              const Divider(height: 1, color: AppColors.border),
              _buildActionTile(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy policy',
                subtitle: 'How we handle your data',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All data is stored locally on your device')),
                  );
                },
              ),
              const Divider(height: 1, color: AppColors.border),
              _buildActionTile(
                icon: Icons.bug_report_outlined,
                title: 'Report a bug',
                subtitle: 'Help us improve',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ReportBugScreen()),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xl),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  Text(
                    'Medication Tracker',
                    style: AppStyles.bodyMedium.copyWith(color: AppColors.textLight),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Made with care for your health',
                    style: AppStyles.bodySmall.copyWith(color: AppColors.textLight),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
      child: Text(title.toUpperCase(), style: AppStyles.caption),
    );
  }

  Widget _buildSettingCard({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border, width: 0.75),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: AppStyles.bodyLarge),
      subtitle: Text(subtitle, style: AppStyles.bodySmall),
      trailing: trailing,
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    return ListTile(
      leading: Icon(icon, color: textColor ?? AppColors.primary),
      title: Text(title, style: AppStyles.bodyLarge.copyWith(color: textColor)),
      subtitle: Text(subtitle, style: AppStyles.bodySmall),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textLight),
      onTap: onTap,
    );
  }
}
