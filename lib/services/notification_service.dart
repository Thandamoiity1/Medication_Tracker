import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import '../models/medication.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._init();
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  // Callback for when user taps action buttons
  Function(String action, String? payload)? onNotificationAction;

  NotificationService._init();

  // Initialize notification service
  Future<void> initialize() async {
    // Initialize timezone data
    tz.initializeTimeZones();

    // Android initialization settings
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization settings
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    // Combined initialization settings
    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    // Initialize the plugin
    await _notifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Request permissions for Android 13+ and iOS
    await _requestPermissions();
  }

  // Request notification permissions
  Future<void> _requestPermissions() async {
    // Request Android permissions (for Android 13+)
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();

      // Request exact alarm permission for Android 12+ (API 31+)
      await androidPlugin.requestExactAlarmsPermission();
    }

    // Request iOS permissions
    final iosPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    await iosPlugin?.requestPermissions(alert: true, badge: true, sound: true);
  }

  // Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    print(
      'Notification response: action=${response.actionId}, payload=${response.payload}',
    );

    // Parse medication ID and time from payload
    // Payload format: "medicationId:time"
    final parts = response.payload?.split(':');
    final medicationId = parts?[0];
    final time = parts?[1];

    // Handle different actions
    if (response.actionId == 'take_now') {
      print('User marked medication as taken: $medicationId at $time');
      // Notify the app to mark as taken
      if (onNotificationAction != null && medicationId != null) {
        onNotificationAction!('take', '$medicationId:$time');
      }
    } else if (response.actionId == 'skip') {
      print('User skipped medication: $medicationId at $time');
      // Notify the app to mark as skipped
      if (onNotificationAction != null && medicationId != null) {
        onNotificationAction!('skip', '$medicationId:$time');
      }
    } else {
      print('Notification tapped, payload: ${response.payload}');
      // User tapped the notification itself
      if (onNotificationAction != null && medicationId != null) {
        onNotificationAction!('open', medicationId);
      }
    }
  }

  // Schedule notification for a specific medication
  Future<void> scheduleMedicationNotification(Medication medication) async {
    print('📅 Scheduling notifications for: ${medication.name}');
    print('📅 Medication ID: ${medication.id}');
    print('📅 Times: ${medication.times}');

    // Cancel existing notifications for this medication first
    await cancelMedicationNotifications(medication.id!);

    // Schedule notification for each time
    for (int i = 0; i < medication.times.length; i++) {
      final time = medication.times[i];
      final timeParts = time.split(':');
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);

      print('📅 Scheduling notification $i: ${hour}:${minute}');

      // Generate unique ID for each notification (medicationId * 100 + index)
      final notificationId = (medication.id! * 100) + i;

      try {
        await _scheduleNotification(
          id: notificationId,
          title: '💊 Time for ${medication.name}',
          body: 'Take ${medication.dosage} now',
          hour: hour,
          minute: minute,
          payload: '${medication.id}:$time', // medicationId:time format
        );
        print('✅ Notification $notificationId scheduled successfully');
      } catch (e) {
        print('❌ Failed to schedule notification $notificationId: $e');
      }
    }

    print('📅 Finished scheduling for ${medication.name}');
  }

  // Schedule a single notification
  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String? payload,
  }) async {
    // Get current time
    final now = DateTime.now();

    // Create scheduled time for today
    var scheduledDate = DateTime(now.year, now.month, now.day, hour, minute);

    // If the time has passed today, schedule for tomorrow
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    // Convert to timezone-aware datetime
    final tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);

    // Android notification details with actions
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'medication_reminders',
          'Medication Reminders',
          channelDescription: 'Notifications for medication reminders',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          // Remove the custom icon - use default
          // icon: 'app_icon',
          styleInformation: BigTextStyleInformation(''),
          actions: <AndroidNotificationAction>[
            AndroidNotificationAction(
              'take_now',
              '✓ Take Now',
              showsUserInterface: false,
              cancelNotification: true,
            ),
            AndroidNotificationAction(
              'skip',
              '✕ Skip',
              showsUserInterface: false,
              cancelNotification: true,
            ),
          ],
        );

    // iOS notification details
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    // Combined notification details
    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Schedule the notification (repeats daily)
    await _notifications.zonedSchedule(
      id,
      title,
      body,
      tzScheduledDate,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents:
          DateTimeComponents.time, // Repeat daily at this time
      payload: payload,
    );
  }

  // Cancel all notifications for a specific medication
  Future<void> cancelMedicationNotifications(int medicationId) async {
    // Cancel all notifications for this medication (up to 10 times per day)
    for (int i = 0; i < 10; i++) {
      final notificationId = (medicationId * 100) + i;
      await _notifications.cancel(notificationId);
    }
  }

  // Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }

  // Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  // Show immediate notification (for testing or "take now" feature)
  Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'medication_reminders',
          'Medication Reminders',
          channelDescription: 'Notifications for medication reminders',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  // Get list of pending notifications (for debugging)
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }

  // Check if notifications are enabled
  Future<bool> areNotificationsEnabled() async {
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin != null) {
      final granted = await androidPlugin.areNotificationsEnabled();
      return granted ?? false;
    }

    return true; // Assume enabled for iOS
  }
}
