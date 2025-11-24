import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import '../providers/task_provider.dart';
import '../providers/routine_provider.dart';
import 'notification_action_handler.dart';

// Top-level function for background notification handling
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) async {
  debugPrint('🔔 Background notification action received: ${notificationResponse.actionId}');
  
  // Initialize Flutter binding
  WidgetsFlutterBinding.ensureInitialized();
  
  // Create temporary providers for background handling
  final taskProvider = TaskProvider();
  final routineProvider = RoutineProvider();
  
  // Wait for providers to load data explicitly
  await taskProvider.loadTasks();
  await routineProvider.loadRoutines();
  
  debugPrint('✅ Background providers initialized with ${taskProvider.tasks.length} tasks and ${routineProvider.routines.length} routines');
  
  NotificationActionHandler.handleNotificationAction(
    notificationResponse.payload,
    notificationResponse.actionId,
    taskProvider,
    routineProvider,
  );
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init({Function(NotificationResponse)? onActionReceived}) async {
    // Initialize timezone data and set local timezone
    tz.initializeTimeZones();
    
    // Get device timezone - use Asia/Kolkata for Indian timezone
    // This fixes the UTC mismatch issue that was preventing notifications from showing
    try {
      final location = tz.getLocation('Asia/Kolkata');
      tz.setLocalLocation(location);
      debugPrint('✅ Timezone set to Asia/Kolkata');
      debugPrint('🕒 Current local time: ${tz.TZDateTime.now(tz.local)}');
    } catch (e) {
      debugPrint('⚠️ Could not set Asia/Kolkata, using local: $e');
      // Fallback to local if Asia/Kolkata not available
      tz.setLocalLocation(tz.local);
    }
    
    // Request exact alarm permission for Android 13+
    await _requestExactAlarmPermission();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestSoundPermission: false,
      requestBadgePermission: false,
      requestAlertPermission: false,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
      macOS: initializationSettingsDarwin,
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        debugPrint('Notification tapped: ${response.payload}');
        debugPrint('Action ID: ${response.actionId}');
        if (onActionReceived != null) {
          onActionReceived(response);
        }
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
    
    // Create notification channel for Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'daily_reminders_v2',
      'Daily Reminders',
      description: 'Reminders for your tasks and routines',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );
    
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
    
    debugPrint('✅ Notification channel created');
  }

  Future<void> requestPermissions() async {
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
    Set<String> actions = const {'complete', 'reschedule'}, // Default to both
  }) async {
    try {
      // Create TZDateTime DIRECTLY in local timezone instead of converting
      // This avoids timezone conversion issues
      final now = tz.TZDateTime.now(tz.local);
      final tzScheduledDate = tz.TZDateTime(
        tz.local,
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
        scheduledDate.hour,
        scheduledDate.minute,
        scheduledDate.second,
      );
      
      debugPrint('');
      debugPrint('📅 SCHEDULING NOTIFICATION:');
      debugPrint('  ID: $id');
      debugPrint('  Title: $title');
      debugPrint('  Input DateTime: $scheduledDate');
      debugPrint('  TZDateTime (local): $tzScheduledDate');
      debugPrint('  Current TZ time: $now');
      debugPrint('  Time until notification: ${tzScheduledDate.difference(now).inSeconds} seconds');
      
      // CRITICAL CHECK: Don't schedule notifications in the past
      if (tzScheduledDate.isBefore(now)) {
        debugPrint('');
        debugPrint('⚠️  WARNING: Scheduled time is in the PAST!');
        debugPrint('   Scheduled: $tzScheduledDate');
        debugPrint('   Current:   $now');
        debugPrint('   Skipping this notification.');
        debugPrint('');
        return;
      }
      
      // Build actions list based on the passed set
      final List<AndroidNotificationAction> androidActions = [];
      
      if (actions.contains('complete')) {
        androidActions.add(
          const AndroidNotificationAction(
            'complete',
            'Complete',
            showsUserInterface: false,
          ),
        );
      }
      
      if (actions.contains('reschedule')) {
        androidActions.add(
          const AndroidNotificationAction(
            'reschedule',
            'Reschedule',
            showsUserInterface: false,
          ),
        );
      }
      
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tzScheduledDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminders_v2',
            'Daily Reminders',
            channelDescription: 'Reminders for your tasks and routines',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            actions: androidActions,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: matchDateTimeComponents,
        payload: payload,
      );
      
      debugPrint('✅ Notification scheduled successfully!');
      debugPrint('   Will trigger at: $tzScheduledDate (${tzScheduledDate.difference(now).inSeconds}s from now)');
      debugPrint('');
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('❌ ERROR SCHEDULING NOTIFICATION:');
      debugPrint('   Error: $e');
      debugPrint('   Stack: $stackTrace');
      debugPrint('');
    }
  }

  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await flutterLocalNotificationsPlugin.cancelAll();
    debugPrint('🗑️ All notifications cancelled');
  }

  // Request exact alarm permission for Android 13+ (API 33+)
  Future<void> _requestExactAlarmPermission() async {
    try {
      debugPrint('📱 Checking exact alarm permission...');
      
      // Request schedule exact alarm permission (Android 13+)
      final status = await Permission.scheduleExactAlarm.status;
      
      if (status.isDenied) {
        debugPrint('⚠️ Exact alarm permission denied, requesting...');
        final result = await Permission.scheduleExactAlarm.request();
        
        if (result.isGranted) {
          debugPrint('✅ Exact alarm permission granted!');
        } else {
          debugPrint('❌ Exact alarm permission was NOT granted');
          debugPrint('   Notifications may not work properly on Android 13+');
        }
      } else if (status.isGranted) {
        debugPrint('✅ Exact alarm permission already granted');
      }
    } catch (e) {
      debugPrint('⚠️ Error requesting exact alarm permission: $e');
      debugPrint('   This is normal on Android < 13');
    }
  }

  Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      debugPrint('🔔 Showing immediate notification:');
      debugPrint('  ID: $id');
      debugPrint('  Title: $title');
      
      await flutterLocalNotificationsPlugin.show(
        id,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminders_v2',
            'Daily Reminders',
            channelDescription: 'Reminders for your tasks and routines',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
      
      debugPrint('✅ Immediate notification shown!');
    } catch (e) {
      debugPrint('❌ Error showing immediate notification: $e');
    }
  }

  Future<void> scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
    String? payload,
    Set<String> actions = const {'complete', 'reschedule'}, // Default to both
  }) async {
    try {
      // Get current time in local timezone
      final now = tz.TZDateTime.now(tz.local);
      
      // Create scheduled time for TODAY at the specified time
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        time.hour,
        time.minute,
      );
      
      // If time has already passed today, schedule for tomorrow
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
        debugPrint('⏭️  Time has passed today, scheduling for tomorrow');
      }
      
      debugPrint('');
      debugPrint('📅 SCHEDULING DAILY REPEATING NOTIFICATION:');
      debugPrint('  ID: $id');
      debugPrint('  Title: $title');
      debugPrint('  Time: ${time.hour}:${time.minute.toString().padLeft(2, '0')}');
      debugPrint('  First trigger: $scheduled');
      debugPrint('  Current time: $now');
      debugPrint('  Seconds until first trigger: ${scheduled.difference(now).inSeconds}');
      
      // Build actions list based on the passed set
      final List<AndroidNotificationAction> androidActions = [];
      
      if (actions.contains('complete')) {
        androidActions.add(
          const AndroidNotificationAction(
            'complete',
            'Complete',
            showsUserInterface: false,
          ),
        );
      }
      
      if (actions.contains('reschedule')) {
        androidActions.add(
          const AndroidNotificationAction(
            'reschedule',
            'Reschedule',
            showsUserInterface: false,
          ),
        );
      }
      
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminders_v2',
            'Daily Reminders',
            channelDescription: 'Reminders for your tasks and routines',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            actions: androidActions,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time, // This makes it repeat daily
        payload: payload,
      );
      
      debugPrint('✅ Daily notification scheduled successfully!');
      debugPrint('   First trigger: $scheduled');
      debugPrint('   Will repeat daily at ${time.hour}:${time.minute.toString().padLeft(2, '0')}');
      debugPrint('');
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('❌ ERROR SCHEDULING DAILY NOTIFICATION:');
      debugPrint('   Error: $e');
      debugPrint('   Stack: $stackTrace');
      debugPrint('');
    }
  }
}
