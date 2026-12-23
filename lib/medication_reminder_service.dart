import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class MedicationReminderService {
  MedicationReminderService._();

  static final MedicationReminderService instance =
      MedicationReminderService._();

  static const String _payloadPrefix = 'glucohero_medication:';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _exactAlarmsAllowed = false;

  // ينفذ المزامنة والإلغاء بالترتيب، حتى لا تعيد مزامنة قديمة تنبيهًا بعد الخروج.
  Future<void> _queue = Future<void>.value();

  Future<void> _enqueue(Future<void> Function() job) {
    final next = _queue.then((_) => job());
    _queue = next.catchError((Object _) {});
    return next;
  }

  /// يلغي كل تنبيهات الأدوية على هذا الجهاز.
  Future<void> cancelAll() => _enqueue(() async {
    try {
      if (!_initialized) await initialize();
      final pending = await _plugin.pendingNotificationRequests();
      for (final request in pending) {
        if (request.payload?.startsWith(_payloadPrefix) ?? false) {
          await _plugin.cancel(id: request.id);
        }
      }
    } catch (error) {
      debugPrint('Could not cancel medication reminders: $error');
    }
  });

  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    try {
      final deviceTimezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(deviceTimezone.identifier));
    } catch (error) {
      debugPrint('Could not read device timezone: $error');
      // Fallback for the initial Egypt-focused Android release.
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    await _plugin.initialize(
      settings: const InitializationSettings(android: androidSettings),
    );

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    if (!_initialized) await initialize();

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (android == null) return;

    await android.requestNotificationsPermission();

    try {
      _exactAlarmsAllowed =
          await android.requestExactAlarmsPermission() ?? false;
    } catch (error) {
      debugPrint('Exact alarm permission unavailable: $error');
      _exactAlarmsAllowed = false;
    }
  }

  int? _readMinutes(Map<String, dynamic> data) {
    final savedMinutes = data['timeMinutes'];
    if (savedMinutes is int && savedMinutes >= 0 && savedMinutes < 1440) {
      return savedMinutes;
    }

    final rawTime = data['time'];
    if (rawTime is! String) return null;

    var value = rawTime.trim().toUpperCase();

    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    value = value.replaceAllMapped(
      RegExp('[٠-٩]'),
      (match) => arabicDigits.indexOf(match[0]!).toString(),
    );

    value = value
        .replaceAll('ص', 'AM')
        .replaceAll('م', 'PM')
        .replaceAll('.', '')
        .trim();

    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$').firstMatch(value);

    if (match == null) return null;

    var hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    final period = match.group(3);

    if (hour == null || minute == null || minute > 59) return null;

    if (period != null) {
      if (hour < 1 || hour > 12) return null;
      if (period == 'AM') {
        hour = hour == 12 ? 0 : hour;
      } else {
        hour = hour == 12 ? 12 : hour + 12;
      }
    } else if (hour > 23) {
      return null;
    }

    return hour * 60 + minute;
  }

  int _notificationId(String documentId) {
    // Stable FNV-1a hash, reserved in a high ID range for medication alarms.
    var hash = 2166136261;
    for (final codeUnit in documentId.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return 1000000000 + (hash % 900000000);
  }

  tz.TZDateTime _nextOccurrence(int minutes) {
    final now = tz.TZDateTime.now(tz.local);

    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );

    if (!scheduled.isAfter(now)) {
      scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        minutes ~/ 60,
        minutes % 60,
      );
    }

    return scheduled;
  }

  Future<void> syncMedications(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) => _enqueue(() => _syncMedications(documents));

  Future<void> _syncMedications(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) async {
    if (!_initialized) await initialize();

    final desiredPayloads = <String>{};

    for (final document in documents) {
      final data = document.data();
      final minutes = _readMinutes(data);

      if (minutes == null) {
        debugPrint(
          'Medication ${document.id} has no readable time; reminder skipped.',
        );
        continue;
      }

      final payload = '$_payloadPrefix${document.id}';
      desiredPayloads.add(payload);

      final notificationId = _notificationId(document.id);
      final name = (data['name'] as String?)?.trim();
      final instructions = (data['instructions'] as String?)?.trim() ?? '';

      final body = instructions.isEmpty
          ? 'حان موعد الدواء: ${name?.isNotEmpty == true ? name : 'الدواء'}'
          : 'حان موعد ${name?.isNotEmpty == true ? name : 'الدواء'} - $instructions';

      await _plugin.cancel(id: notificationId);

      await _plugin.zonedSchedule(
        id: notificationId,
        title: 'سكريتو - تذكير الدواء',
        body: body,
        scheduledDate: _nextOccurrence(minutes),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'glucohero_medication_reminders',
            'تذكيرات الأدوية',
            channelDescription: 'تنبيهات مواعيد الأدوية المسجلة للطفل',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
        ),
        androidScheduleMode: _exactAlarmsAllowed
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );
    }

    // Cancel reminders for medications deleted from Firestore.
    final pending = await _plugin.pendingNotificationRequests();

    for (final request in pending) {
      final payload = request.payload;
      if (payload != null &&
          payload.startsWith(_payloadPrefix) &&
          !desiredPayloads.contains(payload)) {
        await _plugin.cancel(id: request.id);
      }
    }
  }
}
