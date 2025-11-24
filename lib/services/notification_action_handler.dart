import 'dart:convert';
import 'package:flutter/material.dart';
import '../providers/task_provider.dart';
import '../providers/routine_provider.dart';
import 'notification_service.dart';

class NotificationActionHandler {
  static void handleNotificationAction(
    String? payload,
    String? actionId,
    TaskProvider taskProvider,
    RoutineProvider routineProvider,
  ) {
    if (payload == null) return;
    
    try {
      debugPrint('🔔 Notification action received');
      debugPrint('  Payload: $payload');
      debugPrint('  Action: $actionId');
      
      final data = jsonDecode(payload);
      final type = data['type'] as String;
      final id = data['id'] as String;
      final title = data['title'] as String?;
      final notificationId = data['notificationId'] as int?;

      if (actionId == 'complete') {
        _handleComplete(type, id, notificationId, taskProvider, routineProvider);
      } else if (actionId == 'reschedule') {
        _handleReschedule(type, id, title, notificationId, taskProvider, routineProvider);
      }
    } catch (e) {
      debugPrint('❌ Error handling notification action: $e');
    }
  }



  static void _handleComplete(
    String type,
    String id,
    int? notificationId,
    TaskProvider taskProvider,
    RoutineProvider routineProvider,
  ) {
    debugPrint('✅ Completing $type: $id');
    
    if (type == 'task') {
      taskProvider.toggleTaskStatus(id);
      debugPrint('Task marked as complete');
    } else if (type == 'routine') {
      routineProvider.toggleRoutineCompletion(id);
      debugPrint('Routine marked as complete');
    }
    
    // Explicitly cancel the notification when completed
    final cancelId = notificationId ?? id.hashCode;
    debugPrint('Cancelling notification ID: $cancelId');
    NotificationService().cancelNotification(cancelId);
    debugPrint('Notification cancelled');
  }

  static void _handleReschedule(
    String type,
    String id,
    String? title,
    int? notificationId,
    TaskProvider taskProvider,
    RoutineProvider routineProvider,
  ) {
    debugPrint('⏰ Rescheduling $type: $id for 1 hour later');
    
    if (type == 'task') {
      final task = taskProvider.tasks.firstWhere((t) => t.id == id);
      final newDueDate = DateTime.now().add(const Duration(hours: 1));
      taskProvider.editTask(
        task.id,
        task.title,
        task.description,
        newDueDate,
        task.priority,
      );
      debugPrint('Task rescheduled');
    } else if (type == 'routine') {
      // Snooze routine for 1 hour
      final newTime = DateTime.now().add(const Duration(hours: 1));
      
      final payload = jsonEncode({
        'type': 'routine',
        'id': id,
        'title': title,
        'notificationId': notificationId ?? id.hashCode, // Preserve ID
      });
      
      // Schedule new notification
      NotificationService().scheduleNotification(
        id: (notificationId ?? id.hashCode) + 10000, // Use different ID for snoozed? Or same? 
        // Actually, let's use a derived ID to avoid collision if we want to keep the original schedule?
        // But for snooze, we just want a one-off.
        // Let's use the same ID to overwrite? Or a new one?
        // If we use the same ID, it might mess up the daily schedule if it's daily.
        // Let's use a temporary ID for snooze.
        title: 'Routine Reminder (Snoozed)',
        body: '⏰ Time for: $title',
        scheduledDate: newTime,
        payload: payload,
        actions: {'complete'}, // Only show Complete button
      );
      
      // Cancel the original notification
      final cancelId = notificationId ?? id.hashCode;
      NotificationService().cancelNotification(cancelId);
      debugPrint('✅ Routine snoozed for 1 hour until $newTime');
    }
  }
}
