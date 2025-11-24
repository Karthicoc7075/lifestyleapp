import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../services/notification_service.dart';

class TaskProvider with ChangeNotifier {
  List<Task> _tasks = [];

  List<Task> get tasks => _tasks;

  TaskProvider() {
    loadTasks();
  }

  Future<void> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final String? tasksJson = prefs.getString('tasks');
    if (tasksJson != null) {
      final List<dynamic> decodedList = jsonDecode(tasksJson);
      _tasks = decodedList.map((item) => Task.fromJson(item)).toList();
      _sortTasks();
      notifyListeners();
    }
  }

  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedList = jsonEncode(_tasks.map((task) => task.toJson()).toList());
    await prefs.setString('tasks', encodedList);
  }

  void _sortTasks() {
    _tasks.sort((a, b) {
      // 1. Priority
      final priorityMap = {'High': 0, 'Medium': 1, 'Low': 2};
      final pA = priorityMap[a.priority] ?? 1;
      final pB = priorityMap[b.priority] ?? 1;
      if (pA != pB) return pA.compareTo(pB);

      // 2. Incomplete first
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }

      // 3. Due Date
      return a.dueDate.compareTo(b.dueDate);
    });
  }

  void addTask(String title, String description, DateTime dueDate, String priority) {
    final newTask = Task(
      id: DateTime.now().toString(),
      title: title,
      description: description,
      dueDate: dueDate,
      priority: priority,
    );
    _tasks.add(newTask);
    _sortTasks();
    _saveTasks();
    notifyListeners();
    
    _scheduleTaskReminders(newTask);
    debugPrint('✅ Task reminders scheduled starting 8 AM on due date');
  }

  void editTask(String id, String newTitle, String newDescription, DateTime newDueDate, String newPriority) {
    final taskIndex = _tasks.indexWhere((task) => task.id == id);
    if (taskIndex >= 0) {
      // Cancel old reminders first
      _cancelTaskReminders(_tasks[taskIndex]);
      
      _tasks[taskIndex] = Task(
        id: id,
        title: newTitle,
        description: newDescription,
        dueDate: newDueDate,
        priority: newPriority,
        isCompleted: _tasks[taskIndex].isCompleted,
      );
      _sortTasks();
      _saveTasks();
      notifyListeners();
      
      // Schedule new reminders if not completed
      if (!_tasks[taskIndex].isCompleted) {
        _scheduleTaskReminders(_tasks[taskIndex]);
      }
      debugPrint('✅ Task reminders rescheduled');
    }
  }

  void toggleTaskStatus(String id) {
    final taskIndex = _tasks.indexWhere((task) => task.id == id);
    if (taskIndex >= 0) {
      _tasks[taskIndex].isCompleted = !_tasks[taskIndex].isCompleted;
      _sortTasks();
      _saveTasks();
      notifyListeners();
      
      if (_tasks[taskIndex].isCompleted) {
        // If completed, cancel all reminders
        _cancelTaskReminders(_tasks[taskIndex]);
        debugPrint('✅ Task completed - all reminders cancelled');
      } else {
        // If un-completed, schedule reminders again
        _scheduleTaskReminders(_tasks[taskIndex]);
        debugPrint('✅ Task un-completed - reminders rescheduled');
      }
    }
  }

  void deleteTask(String id) {
    final task = _tasks.firstWhere((t) => t.id == id, orElse: () => Task(id: '', title: '', description: '', dueDate: DateTime.now(), priority: ''));
    if (task.id.isNotEmpty) {
      _cancelTaskReminders(task);
    }
    _tasks.removeWhere((task) => task.id == id);
    _saveTasks();
    notifyListeners();
  }

  // Helper to schedule hourly reminders
  void _scheduleTaskReminders(Task task) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final taskDate = DateTime(task.dueDate.year, task.dueDate.month, task.dueDate.day);
    
    DateTime startTime;
    
    if (taskDate.isAfter(today)) {
      // Future task: Start at 8 AM on due date
      startTime = DateTime(
        task.dueDate.year,
        task.dueDate.month,
        task.dueDate.day,
        8, // 8 AM
        0,
      );
    } else {
      // Today (or overdue): Start 1 hour from now
      startTime = now.add(const Duration(hours: 1));
    }

    // Schedule hourly notifications (e.g., next 12 hours)
    // This ensures persistent nagging until completed
    for (int i = 0; i < 12; i++) {
      final scheduledTime = startTime.add(Duration(hours: i));
      
      // Create a unique ID for each hour: hash(taskId) + i
      final notificationId = (task.id + "_$i").hashCode;
      
      final payload = jsonEncode({
        'type': 'task',
        'id': task.id,
        'title': task.title,
        'notificationId': notificationId,
      });

      NotificationService().scheduleNotification(
        id: notificationId,
        title: 'Task Reminder',
        body: '📝 Due: ${task.title} (Reminder ${i+1})',
        scheduledDate: scheduledTime,
        payload: payload,
        actions: {}, // No buttons
      );
    }
  }

  // Helper to cancel all hourly reminders
  void _cancelTaskReminders(Task task) {
    // Cancel all potential hourly notifications (8 AM to 8 PM)
    for (int i = 0; i <= 12; i++) {
      final notificationId = (task.id + "_$i").hashCode;
      NotificationService().cancelNotification(notificationId);
    }
    // Also cancel the legacy ID just in case
    NotificationService().cancelNotification(task.id.hashCode);
  }

  // Data backup/restore methods
  Future<void> clearAllTasks() async {
    _tasks.clear();
    await _saveTasks();
    notifyListeners();
  }

  Future<void> importTask(Map<String, dynamic> json) async {
    final task = Task.fromJson(json);
    _tasks.add(task);
    await _saveTasks();
    notifyListeners();
  }
}
