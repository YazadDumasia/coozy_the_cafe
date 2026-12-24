import 'dart:isolate';
import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:rxdart/rxdart.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'platform_utils.dart';

class NotificationApi {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const int aiModelDownloadNotificationId = 81001;
  static const int aiModelDownloadResultNotificationId = 81002;
  static const String aiModelDownloadPayload = 'ai_model_download';
  static const String aiModelDownloadCancelActionId =
      'ai_model_download_cancel';
  static const String _aiModelDownloadChannelId = 'coozy_ai_model_download';
  static const String _actionPortName = 'coozy_notification_action_port';

  static final BehaviorSubject<String?> onNotification =
      BehaviorSubject<String?>();
  static final BehaviorSubject<String?> onNotificationAction =
      BehaviorSubject<String?>();

  static ReceivePort? _actionReceivePort;
  static bool _initialized = false;
  static bool _timezoneInitialized = false;

  static void _registerActionPort() {
    if (PlatformUtils.isWeb() || _actionReceivePort != null) return;
    final port = ReceivePort();
    IsolateNameServer.removePortNameMapping(_actionPortName);
    IsolateNameServer.registerPortWithName(port.sendPort, _actionPortName);
    port.listen((message) {
      if (message is String && message.isNotEmpty) {
        onNotificationAction.add(message);
      }
    });
    _actionReceivePort = port;
  }

  static WebFlutterLocalNotificationsPlugin? _resolveWebPlugin() {
    if (!WebFlutterLocalNotificationsPlugin.isSupported) {
      return null;
    }
    return _notifications
        .resolvePlatformSpecificImplementation<
          WebFlutterLocalNotificationsPlugin
        >();
  }

  static Future<void> init({bool initScheduled = false}) async {
    if (!_initialized) {
      if (PlatformUtils.isWeb()) {
        if (WebFlutterLocalNotificationsPlugin.isSupported) {
          try {
            final initialized = await _notifications.initialize(
              settings: const InitializationSettings(
                web: WebInitializationSettings(),
              ),
              onDidReceiveNotificationResponse: (details) async {
                if (details.actionId != null && details.actionId!.isNotEmpty) {
                  onNotificationAction.add(details.actionId);
                  return;
                }
                onNotification.add(details.payload);
              },
            );
            if (initialized == false) {
              PlatformUtils.debugLog(
                NotificationApi,
                'Web notifications initialization returned false.',
              );
            }
          } catch (e, st) {
            PlatformUtils.debugLog(
              NotificationApi,
              'Web notifications init error: $e\n$st',
            );
          }
        }
        _initialized = true;
      } else {
        const DarwinInitializationSettings darwinSettings =
            DarwinInitializationSettings(
              requestAlertPermission: true,
              requestBadgePermission: true,
              requestCriticalPermission: true,
              requestSoundPermission: true,
              defaultPresentAlert: true,
              defaultPresentBadge: true,
              defaultPresentSound: true,
            );

        const AndroidInitializationSettings androidSettings =
            AndroidInitializationSettings('@mipmap/ic_launcher');

        const InitializationSettings settings = InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
          macOS: darwinSettings,
        );

        try {
          _registerActionPort();
          await _notifications.initialize(
            settings: settings,
            onDidReceiveNotificationResponse: (details) async {
              if (details.actionId != null && details.actionId!.isNotEmpty) {
                onNotificationAction.add(details.actionId);
                return;
              }
              onNotification.add(details.payload);
            },
            onDidReceiveBackgroundNotificationResponse:
                notificationTapBackground,
          );
          _initialized = true;
        } catch (e, st) {
          PlatformUtils.debugLog(
            NotificationApi,
            'Notifications init error: $e\n$st',
          );
        }
      }
    }

    if (PlatformUtils.isWeb() || !initScheduled || _timezoneInitialized) {
      return;
    }

    try {
      tz.initializeTimeZones();
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      final locationName = timezoneInfo.identifier;
      PlatformUtils.debugLog(
        NotificationApi,
        'FlutterTimezone location: $locationName',
      );
      tz.setLocalLocation(tz.getLocation(locationName));
      _timezoneInitialized = true;
    } catch (e, st) {
      PlatformUtils.debugLog(
        NotificationApi,
        'FlutterTimezone init error: $e\n$st',
      );
    }
  }

  static bool _permissionRequested = false;

  static bool get permissionRequested => _permissionRequested;

  /// Checks whether notification permission is currently granted.
  static Future<bool> checkNotificationPermission() async {
    try {
      if (PlatformUtils.isAndroid()) {
        final androidPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final enabled = await androidPlugin?.areNotificationsEnabled();
        return enabled ?? false;
      } else if (PlatformUtils.isIOS()) {
        final iosPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final permissions = await iosPlugin?.checkPermissions();
        return permissions?.isEnabled ?? false;
      } else if (PlatformUtils.isMacOS()) {
        final macosPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        final permissions = await macosPlugin?.checkPermissions();
        return permissions?.isEnabled ?? false;
      } else if (PlatformUtils.isWeb()) {
        final webPlugin = _resolveWebPlugin();
        return webPlugin?.permissionStatus == WebNotificationPermission.granted;
      }
      final status = await Permission.notification.status;
      return status.isGranted;
    } catch (e, st) {
      PlatformUtils.debugLog(
        NotificationApi,
        'Error checking notification permission: $e\n$st',
      );
      return false;
    }
  }

  /// Requests notification permission across supported platforms.
  static Future<bool> requestNotificationPermission() async {
    try {
      if (PlatformUtils.isAndroid()) {
        final androidPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await androidPlugin?.requestNotificationsPermission();
        _permissionRequested = granted ?? false;
        return _permissionRequested;
      } else if (PlatformUtils.isIOS()) {
        final iosPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
          critical: true,
        );
        _permissionRequested = granted ?? false;
        return _permissionRequested;
      } else if (PlatformUtils.isMacOS()) {
        final macosPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        final granted = await macosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
          critical: true,
        );
        _permissionRequested = granted ?? false;
        return _permissionRequested;
      } else if (PlatformUtils.isWeb()) {
        final webPlugin = _resolveWebPlugin();
        if (webPlugin == null ||
            webPlugin.permissionStatus == WebNotificationPermission.denied) {
          _permissionRequested = false;
          return false;
        }
        if (webPlugin.permissionStatus == WebNotificationPermission.granted) {
          _permissionRequested = true;
          return true;
        }
        final granted = await webPlugin.requestNotificationsPermission();
        _permissionRequested = granted ?? false;
        return _permissionRequested;
      }
      final status = await Permission.notification.request();
      _permissionRequested = status.isGranted;
      return _permissionRequested;
    } catch (e, st) {
      PlatformUtils.debugLog(
        NotificationApi,
        'Error requesting notification permission: $e\n$st',
      );
      _permissionRequested = false;
      return false;
    }
  }

  /// Requests exact alarms permission on Android (required for exact scheduled notifications).
  static Future<bool> requestExactAlarmsPermission() async {
    try {
      if (PlatformUtils.isAndroid()) {
        final androidPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await androidPlugin?.requestExactAlarmsPermission();
        return granted ?? false;
      }
      return true;
    } catch (e, st) {
      PlatformUtils.debugLog(
        NotificationApi,
        'Error requesting exact alarms permission: $e\n$st',
      );
      return false;
    }
  }

  /// Opens notification settings directly using flutter_local_notifications v22.2.0+ openAppNotificationSettings(),
  /// falling back to permission_handler's openAppSettings if needed.
  static Future<bool> openNotificationSettings() async {
    try {
      if (PlatformUtils.isAndroid()) {
        final androidPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.openAppNotificationSettings();
        return true;
      } else if (PlatformUtils.isIOS()) {
        final iosPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        await iosPlugin?.openAppNotificationSettings();
        return true;
      } else if (PlatformUtils.isMacOS()) {
        final macosPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        await macosPlugin?.openAppNotificationSettings();
        return true;
      } else if (PlatformUtils.isWeb()) {
        return false;
      }
      return await openAppSettings();
    } catch (e, st) {
      PlatformUtils.debugLog(
        NotificationApi,
        'Error opening notification settings: $e\n$st',
      );
      return await openAppSettings();
    }
  }

  static Future<void> showNotification({
    int id = 0,
    String? title,
    String? body,
    String? payload,
  }) async {
    try {
      await _notifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: await _notificationDetails(),
        payload: payload,
      );
    } catch (e) {
      if (!e.toString().contains('permissions first')) {
        PlatformUtils.debugLog(
          NotificationApi,
          'Failed to show notification: $e',
        );
      }
    }
  }

  static Future<void> showProgressNotification({
    int id = 0,
    String? title,
    String? body,
    String? payload,
    required int progress,
    required int maxProgress,
    String channelName = 'App Operation Progress',
    String channelDescription = 'Shows progress for app background operations',
  }) async {
    try {
      await _notifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: false,
            threadIdentifier: 'coozy_the_cafe_app_progress',
          ),
          android: AndroidNotificationDetails(
            'coozy_the_cafe_app_notification_progress',
            channelName,
            channelDescription: channelDescription,
            priority: Priority.high,
            category: AndroidNotificationCategory.progress,
            importance: Importance.high,
            showProgress: true,
            maxProgress: maxProgress,
            progress: progress,
            onlyAlertOnce: true,
          ),
          web: const WebNotificationDetails(isSilent: true),
        ),
        payload: payload,
      );
    } catch (e) {
      if (!e.toString().contains('permissions first')) {
        PlatformUtils.debugLog(
          NotificationApi,
          'Failed to show progress notification: $e',
        );
      }
    }
  }

  static Future<void> showFakeDataProgressNotification({
    int id = 0,
    required int currentStep,
    required int totalSteps,
    required String statusDesc,
  }) async {
    await showProgressNotification(
      id: id,
      title: 'Generating Fake Data ($currentStep/$totalSteps)',
      body: statusDesc,
      progress: currentStep,
      maxProgress: totalSteps,
      channelName: 'Fake Data Generation Progress',
      channelDescription: 'Shows progress for generating fake sample data',
    );
  }

  static Future<void> showFakeDataCompletedNotification({
    int id = 0,
    required int count,
  }) async {
    await cancel(id);
    await showNotification(
      id: id,
      title: 'Fake Data Created!',
      body: 'Successfully added $count fake records across all cafe modules.',
    );
  }

  static Future<void> showFakeDataRemovedNotification({int id = 0}) async {
    await cancel(id);
    await showNotification(
      id: id,
      title: 'Fake Data Removed',
      body: 'All fake records have been cleanly removed from the database.',
    );
  }

  static Future<void> showScheduledNotification({
    required DateTime scheduledDate,
    int id = 0,
    String? title,
    String? body,
    String? payload,
  }) async {
    if (PlatformUtils.isWeb()) {
      return;
    }
    try {
      await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
        notificationDetails: await _notificationDetails(),
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exact,
        matchDateTimeComponents: DateTimeComponents.dateAndTime,
      );
    } catch (e, st) {
      PlatformUtils.debugLog(
        NotificationApi,
        'showScheduledNotification error: $e\n$st',
      );
    }
  }

  static Future<void> showDailyNotification({
    required DateTime time,
    int id = 0,
    String? title,
    String? body,
    String? payload,
  }) async {
    if (PlatformUtils.isWeb()) {
      return;
    }
    try {
      await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: _scheduledDaily(time),
        notificationDetails: await _notificationDetails(),
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exact,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e, st) {
      PlatformUtils.debugLog(
        NotificationApi,
        'showDailyNotification error: $e\n$st',
      );
    }
  }

  static tz.TZDateTime _scheduledDaily(DateTime time) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    final tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
      time.second,
    );

    return scheduledDate.isBefore(now)
        ? scheduledDate.add(const Duration(days: 1))
        : scheduledDate;
  }

  static Future<NotificationDetails> _notificationDetails() async {
    return const NotificationDetails(
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        threadIdentifier: 'coozy_the_cafe_app',
      ),
      android: AndroidNotificationDetails(
        'coozy_the_cafe_app_notification',
        'Coozy Cafe App Notifications',
        channelDescription: 'All notifications sent by the Coozy cafe app',
        priority: Priority.high,
        category: AndroidNotificationCategory.service,
        importance: Importance.max,
      ),
      web: WebNotificationDetails(),
    );
  }

  static Future<void> showOrderPlacedNotification({
    required int orderId,
    required String tableName,
    required int itemCount,
  }) async {
    try {
      final details = await _notificationDetails();
      await _notifications.show(
        id: 9999 + orderId,
        title: '🖨️ Auto Print KOT Slip (#ORD-$orderId)',
        body:
            'New order for $tableName ($itemCount items) sent to Kitchen Printer.',
        notificationDetails: details,
        payload: 'order_kot_$orderId',
      );
    } catch (e, st) {
      if (!e.toString().contains('permissions first')) {
        PlatformUtils.debugLog(
          NotificationApi,
          'showOrderPlacedNotification error: $e\n$st',
        );
      }
    }
  }

  static Future<void> showModelDownloadProgressNotification({
    required String title,
    required String body,
    required int progress,
    required bool startForeground,
    String channelName = 'AI Model Downloads',
    String channelDescription =
        'Shows progress for background local AI model downloads',
    String cancelLabel = 'Cancel',
  }) async {
    if (PlatformUtils.isWeb()) return;
    final clamped = progress.clamp(0, 100);
    final androidDetails = AndroidNotificationDetails(
      _aiModelDownloadChannelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.low,
      priority: Priority.low,
      category: AndroidNotificationCategory.progress,
      showProgress: true,
      maxProgress: 100,
      progress: clamped,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      playSound: false,
      enableVibration: false,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          aiModelDownloadCancelActionId,
          cancelLabel,
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );

    try {
      if (PlatformUtils.isAndroid() && startForeground) {
        final androidPlugin = _notifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        if (androidPlugin != null) {
          await androidPlugin.startForegroundService(
            id: aiModelDownloadNotificationId,
            title: title,
            body: body,
            notificationDetails: androidDetails,
            payload: aiModelDownloadPayload,
            startType: AndroidServiceStartType.startNotSticky,
            foregroundServiceTypes: const <AndroidServiceForegroundType>{
              AndroidServiceForegroundType.foregroundServiceTypeDataSync,
            },
          );
          return;
        }
      }

      await _notifications.show(
        id: aiModelDownloadNotificationId,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: androidDetails,
          iOS: const DarwinNotificationDetails(
            presentAlert: false,
            presentBadge: false,
            presentSound: false,
            threadIdentifier: _aiModelDownloadChannelId,
          ),
          macOS: const DarwinNotificationDetails(
            presentAlert: false,
            presentBadge: false,
            presentSound: false,
            threadIdentifier: _aiModelDownloadChannelId,
          ),
        ),
        payload: aiModelDownloadPayload,
      );
    } catch (e) {
      if (!e.toString().contains('permissions first')) {
        PlatformUtils.debugLog(
          NotificationApi,
          'Failed to show model download progress notification: $e',
        );
      }
    }
  }

  static Future<void> stopModelDownloadForegroundService() async {
    if (!PlatformUtils.isAndroid()) return;
    try {
      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.stopForegroundService();
    } catch (e) {
      PlatformUtils.debugLog(
        NotificationApi,
        'Failed to stop model download foreground service: $e',
      );
    }
  }

  static Future<void> finishModelDownloadNotification({
    required String title,
    required String body,
    bool isCancelled = false,
    String channelName = 'AI Model Downloads',
    String channelDescription =
        'Shows progress for background local AI model downloads',
  }) async {
    if (PlatformUtils.isWeb()) return;
    await stopModelDownloadForegroundService();
    await cancel(aiModelDownloadNotificationId);
    try {
      await _notifications.show(
        id: aiModelDownloadResultNotificationId,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _aiModelDownloadChannelId,
            channelName,
            channelDescription: channelDescription,
            importance: isCancelled
                ? Importance.low
                : Importance.defaultImportance,
            priority: isCancelled ? Priority.low : Priority.defaultPriority,
            category: AndroidNotificationCategory.status,
            ongoing: false,
            autoCancel: true,
            playSound: !isCancelled,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: false,
            presentSound: !isCancelled,
            threadIdentifier: _aiModelDownloadChannelId,
          ),
          macOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: false,
            presentSound: !isCancelled,
            threadIdentifier: _aiModelDownloadChannelId,
          ),
        ),
        payload: aiModelDownloadPayload,
      );
    } catch (e) {
      if (!e.toString().contains('permissions first')) {
        PlatformUtils.debugLog(
          NotificationApi,
          'Failed to show model download completion notification: $e',
        );
      }
    }
  }

  static Future<void> cancel(int id) async {
    try {
      await _notifications.cancel(id: id);
    } catch (_) {}
  }

  static Future<void> cancelAll() async {
    try {
      await _notifications.cancelAll();
    } catch (_) {}
  }
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse details) {
  if (details.actionId != null && details.actionId!.isNotEmpty) {
    final sendPort = IsolateNameServer.lookupPortByName(
      NotificationApi._actionPortName,
    );
    if (sendPort != null) {
      sendPort.send(details.actionId);
    } else {
      NotificationApi.onNotificationAction.add(details.actionId);
    }
    return;
  }
  NotificationApi.onNotification.add(details.payload);
}
