import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../providers/theme_provider.dart';
import '../providers/task_provider.dart';
import '../providers/routine_provider.dart';
import '../providers/focus_provider.dart';
import '../services/notification_service.dart';
import '../services/notification_test_helper.dart';
import '../services/data_backup_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  String _userName = '';

  @override
  void initState() {
    super.initState();
    _loadNotificationPreference();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString('userName') ?? '';
    });
  }

  Future<void> _saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', name);
    setState(() {
      _userName = name;
    });
  }

  Future<void> _loadNotificationPreference() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
    });
  }

  Future<void> _toggleNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', value);
    setState(() {
      _notificationsEnabled = value;
    });
    if (!value) {
      await NotificationService().cancelAllNotifications();
    } else {
      // Prompt for permissions if re-enabling
      await NotificationService().requestPermissions();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Settings', style: AppTextStyles.heading2.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          _buildSectionHeader(context, 'Profile'),
          _buildSettingsCard(context, [
            ListTile(
              title: Text(_userName.isEmpty ? 'Set Your Name' : _userName, 
                style: AppTextStyles.bodyLarge.copyWith(
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                  fontWeight: FontWeight.w600,
                )),
              subtitle: Text('Tap to edit your name', style: AppTextStyles.bodyMedium),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              onTap: () => _showEditNameDialog(context),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.person_outline, color: AppColors.primary),
              ),
              trailing: const Icon(Icons.edit),
            ),
          ]),
          const SizedBox(height: 32),
          _buildSectionHeader(context, 'Preferences'),
          _buildSettingsCard(context, [
            SwitchListTile(
              title: Text('Notifications', style: AppTextStyles.bodyLarge.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
              value: _notificationsEnabled,
              activeColor: AppColors.primary,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              onChanged: (value) {
                _toggleNotifications(value);
              },
              secondary: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.notifications_outlined, color: AppColors.primary),
              ),
            ),
            _buildDivider(context),
            SwitchListTile(
              title: Text('Dark Mode', style: AppTextStyles.bodyLarge.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
              value: isDark,
              activeColor: AppColors.primary,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              onChanged: (value) {
                themeProvider.toggleTheme(value);
              },
              secondary: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.dark_mode_outlined, color: Colors.purple),
              ),
            ),
          ]),
          const SizedBox(height: 32),
          _buildSectionHeader(context, 'Data Management'),
          _buildSettingsCard(context, [
            ListTile(
              title: Text('Export Data', style: AppTextStyles.bodyLarge.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
              subtitle: Text('Save all tasks, routines & settings', style: AppTextStyles.bodyMedium),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              onTap: () => _exportData(context),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.upload_file, color: Colors.blue),
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
            _buildDivider(context),
            ListTile(
              title: Text('Import Data', style: AppTextStyles.bodyLarge.copyWith(color: Theme.of(context).textTheme.bodyLarge?.color)),
              subtitle: Text('Restore from backup file', style: AppTextStyles.bodyMedium),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              onTap: () => _importData(context),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.download, color: Colors.green),
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          ]),
        ],
      ),
    );
  }

  void _showEditNameDialog(BuildContext context) {
    final nameController = TextEditingController(text: _userName);
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Name'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Your Name',
            hintText: 'Enter your name',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                _saveUserName(name);
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportData(BuildContext context) async {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final routineProvider = Provider.of<RoutineProvider>(context, listen: false);
    final focusProvider = Provider.of<FocusProvider>(context, listen: false);
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);

    if (!context.mounted) return;

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    final filePath = await DataBackupService.exportData(
      taskProvider,
      routineProvider,
      focusProvider,
      themeProvider,
    );

    if (!context.mounted) return;
    Navigator.of(context).pop(); // Close loading

    if (filePath != null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('✅ Export Successful'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your data has been exported!'),
              const SizedBox(height: 8),
              Text(
                'File: ${filePath.split('/').last}',
                style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Done'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                DataBackupService.shareBackupFile(filePath);
              },
              child: const Text('Share'),
            ),
          ],
        ),
      );
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Export failed. Check storage permissions.')),
      );
    }
  }

  Future<void> _importData(BuildContext context) async {
    // Show warning dialog first
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('⚠️ Import Data'),
        content: const Text(
          'This will replace ALL current data (tasks, routines, settings) with the backup file. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Import'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    // Pick file
    final filePath = await DataBackupService.pickBackupFile();
    if (filePath == null || !context.mounted) return;

    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final routineProvider = Provider.of<RoutineProvider>(context, listen: false);
    final focusProvider = Provider.of<FocusProvider>(context, listen: false);
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    final success = await DataBackupService.importData(
      filePath,
      taskProvider,
      routineProvider,
      focusProvider,
      themeProvider,
    );

    if (!context.mounted) return;
    Navigator.of(context).pop(); // Close loading

    if (success) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('✅ Import Successful'),
          content: const Text('All your data has been restored!'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Great!'),
            ),
          ],
        ),
      );
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Import failed. Invalid or corrupted file.')),
      );
    }
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0, left: 8),
      child: Text(
        title,
        style: AppTextStyles.heading3.copyWith(color: AppColors.primary),
      ),
    );
  }

  Widget _buildSettingsCard(BuildContext context, List<Widget> children) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: AppDecorations.cardDecoration.copyWith(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: isDark ? [] : null,
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Divider(height: 1, color: AppColors.textSecondary.withValues(alpha: 0.1), indent: 16, endIndent: 16);
  }
}
