import 'package:flutter/material.dart';

enum RecurrenceType { daily, weekly, oneTime, custom }

class Routine {
  final String id;
  final String title;
  final TimeOfDay time;
  final RecurrenceType recurrenceType;
  final List<String> repeatDays; // ['Mon', 'Tue', ...] for Weekly/Custom
  final DateTime? oneTimeDate; // For OneTime
  bool isCompletedToday;
  bool isSkipped;

  Routine({
    required this.id,
    required this.title,
    required this.time,
    this.recurrenceType = RecurrenceType.daily,
    this.repeatDays = const [],
    this.oneTimeDate,
    this.isCompletedToday = false,
    this.isSkipped = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'hour': time.hour,
      'minute': time.minute,
      'recurrenceType': recurrenceType.toString(),
      'repeatDays': repeatDays,
      'oneTimeDate': oneTimeDate?.toIso8601String(),
      'isCompletedToday': isCompletedToday,
      'isSkipped': isSkipped,
    };
  }

  factory Routine.fromJson(Map<String, dynamic> json) {
    return Routine(
      id: json['id'],
      title: json['title'],
      time: TimeOfDay(hour: json['hour'], minute: json['minute']),
      recurrenceType: json['recurrenceType'] != null
          ? RecurrenceType.values.firstWhere(
              (e) => e.toString() == json['recurrenceType'],
              orElse: () => RecurrenceType.daily,
            )
          : RecurrenceType.daily, // Default for migration
      repeatDays: List<String>.from(json['repeatDays'] ?? []),
      oneTimeDate: json['oneTimeDate'] != null ? DateTime.parse(json['oneTimeDate']) : null,
      isCompletedToday: json['isCompletedToday'] ?? false,
      isSkipped: json['isSkipped'] ?? false,
    );
  }
}
