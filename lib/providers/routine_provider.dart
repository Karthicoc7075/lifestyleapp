import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/routine.dart';
import '../services/notification_service.dart';

class RoutineProvider with ChangeNotifier {
  List<Routine> _routines = [];

  List<Routine> get routines => _routines;

  RoutineProvider() {
    loadRoutines();
  }

  Future<void> loadRoutines() async {
    final prefs = await SharedPreferences.getInstance();
    final String? routinesJson = prefs.getString('routines');
    if (routinesJson != null) {
      final List<dynamic> decodedList = jsonDecode(routinesJson);
      _routines = decodedList.map((item) => Routine.fromJson(item)).toList();
      
      // Schedule notifications for all existing routines
      debugPrint('🔔 Scheduling notifications for ${_routines.length} existing routines...');
      for (var routine in _routines) {
        _scheduleRoutineNotification(routine);
      }
      
      notifyListeners();
    }
  }

  Future<void> _saveRoutines() async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedList = jsonEncode(_routines.map((routine) => routine.toJson()).toList());
    await prefs.setString('routines', encodedList);
  }

  void addRoutine(String title, TimeOfDay time, RecurrenceType recurrenceType, List<String> repeatDays, DateTime? oneTimeDate) {
    final newRoutine = Routine(
      id: DateTime.now().toString(),
      title: title,
      time: time,
      recurrenceType: recurrenceType,
      repeatDays: repeatDays,
      oneTimeDate: oneTimeDate,
    );
    _routines.add(newRoutine);
    _saveRoutines();
    notifyListeners();
    _scheduleRoutineNotification(newRoutine);
  }

  void editRoutine(String id, String newTitle, TimeOfDay newTime, RecurrenceType newRecurrenceType, List<String> newRepeatDays, DateTime? newOneTimeDate) {
    final routineIndex = _routines.indexWhere((routine) => routine.id == id);
    if (routineIndex >= 0) {
      _routines[routineIndex] = Routine(
        id: id,
        title: newTitle,
        time: newTime,
        recurrenceType: newRecurrenceType,
        repeatDays: newRepeatDays,
        oneTimeDate: newOneTimeDate,
        isCompletedToday: _routines[routineIndex].isCompletedToday,
        isSkipped: _routines[routineIndex].isSkipped,
      );
      _saveRoutines();
      notifyListeners();
      
      NotificationService().cancelNotification(id.hashCode);
      _scheduleRoutineNotification(_routines[routineIndex]);
    }
  }

  void _scheduleRoutineNotification(Routine routine) async {
    try {
      final now = DateTime.now();
      DateTime scheduledDate = DateTime(now.year, now.month, now.day, routine.time.hour, routine.time.minute);
      
      final payload = jsonEncode({
        'type': 'routine',
        'id': routine.id,
        'title': routine.title,
        'notificationId': routine.id.hashCode,
      });
      
      debugPrint('📅 Scheduling notification for "${routine.title}"');
      debugPrint('   Type: ${routine.recurrenceType}');
      debugPrint('   Time: ${routine.time.hour}:${routine.time.minute.toString().padLeft(2, '0')}');
      
      // If the time has passed today, schedule for tomorrow
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
        debugPrint('   Time has passed, scheduling for tomorrow');
      }

      if (routine.recurrenceType == RecurrenceType.oneTime) {
        if (routine.oneTimeDate != null) {
          scheduledDate = DateTime(
            routine.oneTimeDate!.year, 
            routine.oneTimeDate!.month, 
            routine.oneTimeDate!.day, 
            routine.time.hour, 
            routine.time.minute
          );
          if (scheduledDate.isAfter(now)) {
            await NotificationService().scheduleNotification(
              id: routine.id.hashCode,
              title: 'Routine Reminder',
              body: '⏰ Time for: ${routine.title}',
              scheduledDate: scheduledDate,
              payload: payload,
              actions: {}, // No buttons
              // No repetition for one-time
            );
            debugPrint('✅ Scheduled one-time notification for ${routine.title} at $scheduledDate');
          } else {
            debugPrint('⏭️  Skipped - one-time date is in the past');
          }
        }
      } else if (routine.recurrenceType == RecurrenceType.daily) {
        // For daily routines, schedule repeating notification
        await NotificationService().scheduleDailyNotification(
          id: routine.id.hashCode,
          title: 'Routine Reminder',
          body: '⏰ Time for: ${routine.title}',
          time: routine.time,
          payload: payload,
          actions: {}, // No buttons
        );
        debugPrint('✅ Scheduled daily notification for ${routine.title}');
      } else {
        // For weekly/custom, schedule next occurrence
        // For now, we don't repeat weekly automatically with zonedSchedule (it supports weekly but we need to calculate day)
        // So we just schedule one-time for next occurrence
        await NotificationService().scheduleNotification(
          id: routine.id.hashCode,
          title: 'Routine Reminder',
          body: '⏰ Time for: ${routine.title}',
          scheduledDate: scheduledDate,
          payload: payload,
          actions: {}, // No buttons
          // No repetition for custom/weekly simple scheduling
        );
        debugPrint('✅ Scheduled notification for ${routine.title} at $scheduledDate');
      }
    } catch (e) {
      debugPrint('❌ Error scheduling notification for ${routine.title}: $e');
    }
  }

  void skipRoutine(String id) {
    final routineIndex = _routines.indexWhere((routine) => routine.id == id);
    if (routineIndex >= 0) {
      _routines[routineIndex].isSkipped = !_routines[routineIndex].isSkipped;
      // If skipped, it shouldn't be completed
      if (_routines[routineIndex].isSkipped) {
        _routines[routineIndex].isCompletedToday = false;
      }
      _saveRoutines();
      notifyListeners();
    }
  }

  void toggleRoutineCompletion(String id) {
    debugPrint('🔄 Toggling completion for routine: $id');
    final routineIndex = _routines.indexWhere((routine) => routine.id == id);
    if (routineIndex >= 0) {
      _routines[routineIndex].isCompletedToday = !_routines[routineIndex].isCompletedToday;
      debugPrint('   Found routine. New status: ${_routines[routineIndex].isCompletedToday ? "Completed" : "Not Completed"}');
      
      // If completed, it shouldn't be skipped
      if (_routines[routineIndex].isCompletedToday) {
        _routines[routineIndex].isSkipped = false;
      }
      _saveRoutines();
      notifyListeners();
    } else {
      debugPrint('❌ Routine NOT found with ID: $id');
      debugPrint('   Available IDs: ${_routines.map((r) => r.id).join(", ")}');
    }
  }

  void deleteRoutine(String id) {
    _routines.removeWhere((routine) => routine.id == id);
    _saveRoutines();
    notifyListeners();
    NotificationService().cancelNotification(id.hashCode);
  }

  // Data backup/restore methods
  Future<void> clearAllRoutines() async {
    _routines.clear();
    await _saveRoutines();
    notifyListeners();
  }

  Future<void> importRoutine(Map<String, dynamic> json) async {
    final routine = Routine.fromJson(json);
    _routines.add(routine);
    await _saveRoutines();
    notifyListeners();
  }
}
