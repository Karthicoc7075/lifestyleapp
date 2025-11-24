import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/task_provider.dart';
import '../providers/routine_provider.dart';
import '../providers/focus_provider.dart';
import '../providers/theme_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DataBackupService {
  /// Export all app data to a JSON file
  static Future<String?> exportData(
    TaskProvider taskProvider,
    RoutineProvider routineProvider,
    FocusProvider focusProvider,
    ThemeProvider themeProvider,
  ) async {
    try {
      // Get notification preference
      final prefs = await SharedPreferences.getInstance();
      final notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;

      // Create the data structure
      final Map<String, dynamic> backupData = {
        'version': '1.0',
        'exportDate': DateTime.now().toIso8601String(),
        'tasks': taskProvider.tasks.map((t) => t.toJson()).toList(),
        'routines': routineProvider.routines.map((r) => r.toJson()).toList(),
        'focusTime': {
          'totalSeconds': focusProvider.totalFocusSeconds,
        },
        'preferences': {
          'darkMode': themeProvider.isDarkMode,
          'notificationsEnabled': notificationsEnabled,
        },
      };

      // Convert to pretty JSON
      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);

      // Get the Downloads directory
      Directory? directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          directory = await getExternalStorageDirectory();
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      if (directory == null) {
        throw Exception('Could not access storage directory');
      }

      // Create filename with timestamp
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
      final fileName = 'lifestyle_backup_$timestamp.json';
      final filePath = '${directory.path}/$fileName';

      // Write the file
      final file = File(filePath);
      await file.writeAsString(jsonString);

      debugPrint('✅ Data exported to: $filePath');
      return filePath;
    } catch (e) {
      debugPrint('❌ Export error: $e');
      return null;
    }
  }

  /// Import data from a JSON file
  static Future<bool> importData(
    String filePath,
    TaskProvider taskProvider,
    RoutineProvider routineProvider,
    FocusProvider focusProvider,
    ThemeProvider themeProvider,
  ) async {
    try {
      // Read the file
      final file = File(filePath);
      if (!await file.exists()) {
        debugPrint('❌ Import file does not exist: $filePath');
        return false;
      }

      final jsonString = await file.readAsString();
      final Map<String, dynamic> backupData = jsonDecode(jsonString);

      // Validate version
      if (backupData['version'] != '1.0') {
        debugPrint('❌ Unsupported backup version: ${backupData['version']}');
        return false;
      }

      // Clear existing data
      await taskProvider.clearAllTasks();
      await routineProvider.clearAllRoutines();

      // Import tasks
      if (backupData['tasks'] != null) {
        final tasksList = backupData['tasks'] as List;
        for (final taskJson in tasksList) {
          await taskProvider.importTask(taskJson);
        }
      }

      // Import routines
      if (backupData['routines'] != null) {
        final routinesList = backupData['routines'] as List;
        for (final routineJson in routinesList) {
          await routineProvider.importRoutine(routineJson);
        }
      }

      // Import focus time
      if (backupData['focusTime'] != null) {
        final totalSeconds = backupData['focusTime']['totalSeconds'] ?? 0;
        await focusProvider.importTotalTime(totalSeconds);
      }

      // Import preferences
      if (backupData['preferences'] != null) {
        final preferences = backupData['preferences'];
        final prefs = await SharedPreferences.getInstance();
        
        if (preferences['darkMode'] != null) {
          await themeProvider.toggleTheme(preferences['darkMode']);
        }
        
        if (preferences['notificationsEnabled'] != null) {
          await prefs.setBool('notificationsEnabled', preferences['notificationsEnabled']);
        }
      }

      debugPrint('✅ Data imported successfully from: $filePath');
      return true;
    } catch (e) {
      debugPrint('❌ Import error: $e');
      return false;
    }
  }

  /// Pick a file using file picker
  static Future<String?> pickBackupFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null && result.files.single.path != null) {
        return result.files.single.path!;
      }
      return null;
    } catch (e) {
      debugPrint('❌ File picker error: $e');
      return null;
    }
  }

  /// Share the backup file
  static Future<void> shareBackupFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await Share.shareXFiles(
          [XFile(filePath)],
          subject: 'Lifestyle App Backup',
          text: 'My Lifestyle App data backup',
        );
      }
    } catch (e) {
      debugPrint('❌ Share error: $e');
    }
  }
}
