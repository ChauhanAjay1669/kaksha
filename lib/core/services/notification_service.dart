import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

import '../../database/app_database.dart';

/// Top-level background notification action handler.
@pragma('vm:entry-point')
Future<void> kakshaNotificationBackgroundHandler(
  NotificationResponse response,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.handleActionResponse(response);
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String channelClasses = 'kaksha_classes';
  static const String channelTasks = 'kaksha_tasks';
  static const String channelExams = 'kaksha_exams';
  static const String channelRevisions = 'kaksha_revisions';
  static const String channelStudy = 'kaksha_study';

  static Future<void> handleActionResponse(NotificationResponse response) async {
    if (response.actionId != 'mark_present' &&
        response.actionId != 'mark_absent') {
      return;
    }
    if (response.payload == null) return;
    try {
      final data = jsonDecode(response.payload!) as Map<String, dynamic>;
      final subjectId = data['subjectId'] as String?;
      final slotId = data['slotId'] as String?;
      if (subjectId == null) return;

      final status = response.actionId == 'mark_present' ? 'present' : 'absent';
      final dateKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final now = DateTime.now().toUtc();

      final db = AppDatabase();
      try {
        final existing = await (db.select(db.attendanceLogs)
              ..where((t) => t.subjectId.equals(subjectId))
              ..where((t) => slotId == null ? t.slotId.isNull() : t.slotId.equals(slotId))
              ..where((t) => t.date.equals(dateKey)))
            .getSingleOrNull();
        if (existing != null) {
          await (db.update(db.attendanceLogs)
                ..where((t) => t.id.equals(existing.id)))
              .write(AttendanceLogsCompanion(
            status: Value(status),
            updatedAt: Value(now),
          ));
        } else {
          await db.into(db.attendanceLogs).insert(
                AttendanceLogsCompanion.insert(
                  id: const Uuid().v4(),
                  subjectId: subjectId,
                  slotId: Value(slotId),
                  date: dateKey,
                  status: status,
                  updatedAt: now,
                ),
              );
        }
      } finally {
        await db.close();
      }
    } catch (_) {}
  }

  Future<void> init({
    void Function(NotificationResponse)? onResponse,
  }) async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (res) {
        handleActionResponse(res);
        onResponse?.call(res);
      },
      onDidReceiveBackgroundNotificationResponse:
          kakshaNotificationBackgroundHandler,
    );

    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelClasses,
          'Class Reminders',
          description: 'Upcoming lecture & lab reminders with quick attendance actions',
          importance: Importance.high,
        ),
      );
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelTasks,
          'Task Reminders',
          description: 'Assignment and homework due reminders',
          importance: Importance.high,
        ),
      );
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelExams,
          'Exam Reminders',
          description: 'Upcoming examination countdown alerts',
          importance: Importance.high,
        ),
      );
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelRevisions,
          'Revision Queue',
          description: 'Spaced repetition reminders (Day 1, 3, 7, 21)',
          importance: Importance.defaultImportance,
        ),
      );
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          channelStudy,
          'Study Reminders',
          description: 'Daily study and practice reminders',
          importance: Importance.defaultImportance,
        ),
      );
    }

    _initialized = true;
  }

  /// Requests Android 13+ notification permission only when invoked by user.
  Future<bool> requestPermission() async {
    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return true;
    return await androidPlugin.requestNotificationsPermission() ?? false;
  }

  /// Deterministic positive 31-bit notification ID from entity key.
  static int deterministicId(String entityType, String entityId,
      [String suffix = '']) {
    final input = '$entityType:$entityId:$suffix';
    var hash = 0x811c9dc5;
    for (final code in input.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash == 0 ? 1 : hash;
  }

  Future<void> scheduleReminder({
    required int id,
    required String channelId,
    required String channelName,
    required String title,
    required String body,
    required DateTime scheduledAtLocal,
    Map<String, dynamic>? payload,
    List<AndroidNotificationAction>? actions,
  }) async {
    if (!_initialized) return;
    if (scheduledAtLocal.isBefore(DateTime.now())) return;

    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    var scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    if (androidPlugin != null) {
      final canExact =
          await androidPlugin.canScheduleExactNotifications() ?? false;
      if (canExact) {
        scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
      }
    }

    final tzDate = tz.TZDateTime.from(scheduledAtLocal, tz.local);

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzDate,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
          actions: actions,
        ),
      ),
      androidScheduleMode: scheduleMode,
      payload: payload == null ? null : jsonEncode(payload),
    );
  }

  Future<void> scheduleClassReminder({
    required String slotId,
    required String subjectId,
    required String subjectName,
    required String room,
    required DateTime classStartLocal,
    required int minutesBefore,
  }) async {
    final triggerAt = classStartLocal.subtract(Duration(minutes: minutesBefore));
    final id = deterministicId('class', slotId, triggerAt.toIso8601String());
    await scheduleReminder(
      id: id,
      channelId: channelClasses,
      channelName: 'Class Reminders',
      title: '$subjectName in $minutesBefore min',
      body: room.isEmpty ? 'Tap to mark attendance' : 'Room $room • Tap to mark attendance',
      scheduledAtLocal: triggerAt,
      payload: {
        'route': '/classes/attendance/$subjectId',
        'subjectId': subjectId,
        'slotId': slotId,
      },
      actions: const [
        AndroidNotificationAction('mark_present', 'Present'),
        AndroidNotificationAction('mark_absent', 'Absent'),
      ],
    );
  }

  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required DateTime dueLocal,
  }) async {
    final triggerAt = dueLocal.subtract(const Duration(minutes: 30));
    final scheduleAt =
        triggerAt.isAfter(DateTime.now()) ? triggerAt : dueLocal;
    await scheduleReminder(
      id: deterministicId('task', taskId),
      channelId: channelTasks,
      channelName: 'Task Reminders',
      title: 'Task Due Soon',
      body: title,
      scheduledAtLocal: scheduleAt,
      payload: {'route': '/tasks/$taskId', 'taskId': taskId},
    );
  }

  Future<void> scheduleExamReminders({
    required String examId,
    required String title,
    required DateTime examLocal,
  }) async {
    const offsets = [
      (Duration(days: 7), '7d', 'in 7 days'),
      (Duration(days: 1), '1d', 'tomorrow'),
      (Duration(hours: 1), '1h', 'in 1 hour'),
    ];
    for (final (offset, tag, label) in offsets) {
      await scheduleReminder(
        id: deterministicId('exam', examId, tag),
        channelId: channelExams,
        channelName: 'Exam Reminders',
        title: 'Exam $label: $title',
        body: 'Tap to open syllabus & revision tracker',
        scheduledAtLocal: examLocal.subtract(offset),
        payload: {'route': '/exams/$examId', 'examId': examId},
      );
    }
  }

  Future<void> cancel(int id) async {
    if (!_initialized) return;
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
  }
}
