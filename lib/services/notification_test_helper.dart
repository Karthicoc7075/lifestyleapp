import 'package:flutter/material.dart';
import '../providers/task_provider.dart';
import '../providers/routine_provider.dart';
import '../models/routine.dart';

class NotificationTestHelper {
  static bool _testsCreated = false;

  static Future<void> createTestData(
    TaskProvider taskProvider,
    RoutineProvider routineProvider,
  ) async {
    if (_testsCreated) return;
    _testsCreated = true;

    debugPrint('🧪 Creating test data for notification testing...');

    // Test 1: Task with 10-second notification
    taskProvider.addTask(
      'Test Task - 10sec notification',
      'This task should notify in 10 seconds',
      DateTime.now().add(const Duration(days: 1)),
      'High',
    );
    debugPrint('✅ Created: Task with 10-second notification');

    // Test 2: Daily routine (15 seconds from now)
    final now = DateTime.now();
    final time15sec = now.add(const Duration(seconds: 15));
    final dailyTime = TimeOfDay(hour: time15sec.hour, minute: time15sec.minute);
    routineProvider.addRoutine(
      'Test Daily Routine - 15sec',
      dailyTime,
      RecurrenceType.daily,
      [],
      null,
    );
    debugPrint('✅ Created: Daily routine at ${dailyTime.hour}:${dailyTime.minute}');

    // Test 3: One-time routine (20 seconds from now)
    final oneTimeDate = now.add(const Duration(seconds: 20));
    final oneTimeTime = TimeOfDay(hour: oneTimeDate.hour, minute: oneTimeDate.minute);
    routineProvider.addRoutine(
      'Test One-Time Routine - 20sec',
      oneTimeTime,
      RecurrenceType.oneTime,
      [],
      oneTimeDate,
    );
    debugPrint('✅ Created: One-time routine in 20 seconds');

    // Test 4: Another task for variety
    taskProvider.addTask(
      'Test Task 2 - 10sec notification',
      'Another test task',
      DateTime.now().add(const Duration(days: 2)),
      'Medium',
    );
    debugPrint('✅ Created: Second test task');

    debugPrint('');
    debugPrint('🎯 TEST NOTIFICATION SCHEDULE:');
    debugPrint('   ⏰ 10 seconds: Task notifications (2 tasks)');
    debugPrint('   ⏰ 15 seconds: Daily routine notification');
    debugPrint('   ⏰ 20 seconds: One-time routine notification');
    debugPrint('');
    debugPrint('📱 Keep app in background and wait for notifications!');
    debugPrint('   Each notification should have Complete & Reschedule buttons.');
  }

  static void clearTestData(
    TaskProvider taskProvider,
    RoutineProvider routineProvider,
  ) {
    debugPrint('🧹 Clearing test data...');
    
    // Remove all tasks with "Test" in the title
    final tasksToRemove = taskProvider.tasks
        .where((task) => task.title.contains('Test'))
        .toList();
    for (var task in tasksToRemove) {
      taskProvider.deleteTask(task.id);
    }
    
    // Remove all routines with "Test" in the title
    final routinesToRemove = routineProvider.routines
        .where((routine) => routine.title.contains('Test'))
        .toList();
    for (var routine in routinesToRemove) {
      routineProvider.deleteRoutine(routine.id);
    }
    
    debugPrint('✅ Test data cleared');
    _testsCreated = false;
  }
}
