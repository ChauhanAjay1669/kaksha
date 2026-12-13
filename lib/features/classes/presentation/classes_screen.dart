import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/helpers/attendance_calculator.dart';
import '../../../core/helpers/routine_parser.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/kaksha_card.dart';
import '../../../database/app_database.dart';
import '../../../shared/providers/app_providers.dart';

class ClassesScreen extends ConsumerStatefulWidget {
  const ClassesScreen({super.key});

  @override
  ConsumerState<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends ConsumerState<ClassesScreen> {
  int _segment = 0; // 0=Today, 1=Weekly, 2=Calendar, 3=Subjects
  int _selectedWeekday = DateTime.now().weekday;
  DateTime _selectedCalendarDate = DateTime.now();

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  Color _safeColor(String hex, Color fallback) {
    try {
      final clean = hex.replaceFirst('#', '');
      if (clean.length == 6) {
        return Color(int.parse('0xFF$clean'));
      }
      if (clean.length == 8) {
        return Color(int.parse('0x$clean'));
      }
    } catch (_) {}
    return fallback;
  }

  String _fmt(int min) {
    final h = min ~/ 60;
    final m = min % 60;
    final p = h >= 12 ? 'PM' : 'AM';
    final dh = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$dh:${m.toString().padLeft(2, '0')} $p';
  }

  @override
  Widget build(BuildContext context) {
    final subjects = ref.watch(subjectsStreamProvider).value ?? [];
    final slots = ref.watch(timetableSlotsStreamProvider).value ?? [];
    final logs = ref.watch(attendanceLogsStreamProvider).value ?? [];
    final subjectMap = {for (final s in subjects) s.id: s};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Classes & Timetable'),
        actions: [
          IconButton(
            tooltip: 'Paste Routine (Time | Kaam | Detail)',
            icon: const Icon(Icons.playlist_add_check_rounded),
            onPressed: () => _showPasteRoutineSheet(context, subjects),
          ),
          IconButton(
            tooltip: 'Add Subject',
            icon: const Icon(Icons.library_add_outlined),
            onPressed: () => _showSubjectForm(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: subjects.isEmpty
            ? () => _showSubjectForm(context)
            : () => _showSlotForm(context, subjects),
        icon: const Icon(Icons.add),
        label: Text(subjects.isEmpty ? 'Add Subject' : 'Add Slot'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Today')),
                ButtonSegment(value: 1, label: Text('Weekly')),
                ButtonSegment(value: 2, label: Text('Calendar')),
                ButtonSegment(value: 3, label: Text('Subjects')),
              ],
              selected: {_segment},
              onSelectionChanged: (v) => setState(() => _segment = v.first),
            ),
          ),
          if (_segment == 1)
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                scrollDirection: Axis.horizontal,
                itemCount: 7,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, idx) {
                  final day = idx + 1;
                  return ChoiceChip(
                    label: Text(_weekdays[idx]),
                    selected: _selectedWeekday == day,
                    onSelected: (_) => setState(() => _selectedWeekday = day),
                  );
                },
              ),
            ),
          if (_segment == 2)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedCalendarDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setState(() => _selectedCalendarDate = picked);
                  }
                },
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  '${_weekdays[_selectedCalendarDate.weekday - 1]}, ${_selectedCalendarDate.day}/${_selectedCalendarDate.month}/${_selectedCalendarDate.year}',
                ),
              ),
            ),
          Expanded(
            child: _segment == 3
                ? _buildSubjectsList(subjects, logs)
                : _buildTimetableList(
                    slots: slots
                        .where((s) =>
                            s.dayOfWeek ==
                            (_segment == 0
                                ? DateTime.now().weekday
                                : (_segment == 2
                                    ? _selectedCalendarDate.weekday
                                    : _selectedWeekday)))
                        .toList(),
                    subjectMap: subjectMap,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimetableList({
    required List<TimetableSlot> slots,
    required Map<String, Subject> subjectMap,
  }) {
    if (slots.isEmpty) {
      return EmptyStateView(
        icon: Icons.event_busy_outlined,
        title: 'No classes on this day',
        subtitle: 'Tap Add Slot to schedule a lecture, lab, or self-study block.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: slots.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (ctx, i) {
        final slot = slots[i];
        final subj = subjectMap[slot.subjectId];
        final kaam = (slot.title != null && slot.title!.isNotEmpty)
            ? slot.title!
            : (subj?.name ?? 'Routine');
        return KakshaCard(
          onTap: subj == null
              ? null
              : () => context.push('/classes/attendance/${subj.id}'),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 6,
                height: 54,
                decoration: BoxDecoration(
                  color: subj != null
                      ? _safeColor(
                          subj.colorHex,
                          Theme.of(ctx).colorScheme.primary,
                        )
                      : Theme.of(ctx).colorScheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_fmt(slot.startTimeMinutes)} – ${_fmt(slot.endTimeMinutes)}',
                      style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                            color: Theme.of(ctx).colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      kaam,
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                    if (slot.detail != null && slot.detail!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        slot.detail!,
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ],
                    if (slot.room != null && slot.room!.isNotEmpty)
                      Text(
                        'Room: ${slot.room}',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (action) async {
                  final db = ref.read(appDatabaseProvider);
                  if (action == 'delete') {
                    await (db.delete(db.timetableSlots)
                          ..where((t) => t.id.equals(slot.id)))
                        .go();
                  } else if (action == 'duplicate') {
                    await db.into(db.timetableSlots).insert(
                          TimetableSlotsCompanion.insert(
                            id: const Uuid().v4(),
                            subjectId: slot.subjectId,
                            dayOfWeek: (slot.dayOfWeek % 7) + 1,
                            startTimeMinutes: slot.startTimeMinutes,
                            endTimeMinutes: slot.endTimeMinutes,
                            room: Value(slot.room),
                            slotType: Value(slot.slotType),
                            updatedAt: DateTime.now().toUtc(),
                          ),
                        );
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'duplicate',
                    child: Text('Duplicate to next day'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete slot'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSubjectsList(List<Subject> subjects, List<AttendanceLog> logs) {
    if (subjects.isEmpty) {
      return EmptyStateView(
        icon: Icons.book_outlined,
        title: 'No subjects yet',
        subtitle: 'Add your courses or preparation subjects to track attendance and exams.',
        actionLabel: 'Add Subject',
        onAction: () => _showSubjectForm(context),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: subjects.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (ctx, i) {
        final s = subjects[i];
        final subLogs = logs.where((l) => l.subjectId == s.id);
        final present = subLogs.where((l) => l.status == 'present').length;
        final conducted = subLogs.where((l) => l.status != 'cancelled').length;
        final stats = AttendanceStats(
          attended: s.initialAttended + present,
          totalConducted: s.initialTotal + conducted,
          targetPercent: s.targetAttendancePercent,
        );
        final tokens = ctx.kakshaColors;

        return KakshaCard(
          onTap: () => context.push('/classes/attendance/${s.id}'),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: _safeColor(
                  s.colorHex,
                  Theme.of(ctx).colorScheme.primary,
                ),
                child: Text(
                  s.name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name, style: Theme.of(ctx).textTheme.titleMedium),
                    Text(
                      '${s.code.isEmpty ? s.category : s.code} • Target ${s.targetAttendancePercent.toInt()}%',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${stats.currentPercent.toStringAsFixed(1)}%',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          color: stats.isAboveOrAtTarget
                              ? tokens.success
                              : tokens.error,
                        ),
                  ),
                  Text(
                    '${stats.attended}/${stats.totalConducted}',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showSubjectForm(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final teacherCtrl = TextEditingController();
    final attCtrl = TextEditingController(text: '0');
    final totCtrl = TextEditingController(text: '0');
    double target =
        ref.read(preferencesServiceProvider).defaultTargetAttendance;
    String category = 'academic';
    Color selectedColor = AppColors.subjectPalette.first;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.xl,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add Subject', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Subject Name *'),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: codeCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Code (e.g. CS301)'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: const [
                          DropdownMenuItem(value: 'academic', child: Text('Academic')),
                          DropdownMenuItem(value: 'placement', child: Text('Placement')),
                          DropdownMenuItem(value: 'competitive', child: Text('Competitive')),
                          DropdownMenuItem(value: 'personal', child: Text('Personal')),
                        ],
                        onChanged: (v) =>
                            setModalState(() => category = v ?? 'academic'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: teacherCtrl,
                  decoration: const InputDecoration(labelText: 'Teacher Name'),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: attCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Initial Attended'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextField(
                        controller: totCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Initial Total'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Target Attendance: ${target.toInt()}%'),
                Slider(
                  value: target,
                  min: 50,
                  max: 100,
                  divisions: 10,
                  onChanged: (v) => setModalState(() => target = v),
                ),
                Wrap(
                  spacing: 8,
                  children: AppColors.subjectPalette.map((c) {
                    return GestureDetector(
                      onTap: () => setModalState(() => selectedColor = c),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: c,
                        child: selectedColor == c
                            ? const Icon(Icons.check,
                                size: 16, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) return;
                      final att = int.tryParse(attCtrl.text) ?? 0;
                      final tot = int.tryParse(totCtrl.text) ?? 0;
                      final safeTot = tot < att ? att : tot;
                      final now = DateTime.now().toUtc();
                      final hex =
                          '#${selectedColor.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

                      await ref.read(appDatabaseProvider).into(
                            ref.read(appDatabaseProvider).subjects,
                          ).insert(
                            SubjectsCompanion.insert(
                              id: const Uuid().v4(),
                              name: name,
                              code: Value(codeCtrl.text.trim()),
                              colorHex: Value(hex),
                              teacherName: Value(
                                teacherCtrl.text.trim().isEmpty
                                    ? null
                                    : teacherCtrl.text.trim(),
                              ),
                              category: Value(category),
                              targetAttendancePercent: Value(target),
                              initialAttended: Value(att),
                              initialTotal: Value(safeTot),
                              createdAt: now,
                              updatedAt: now,
                            ),
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save Subject'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSlotForm(
    BuildContext context,
    List<Subject> subjects,
  ) async {
    String subjectId = subjects.first.id;
    int day = _segment == 1 ? _selectedWeekday : DateTime.now().weekday;
    TimeOfDay start = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 10, minute: 0);
    String slotType = 'lecture';
    final kaamCtrl = TextEditingController();
    final detailCtrl = TextEditingController();
    final roomCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Timetable Slot',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: subjectId,
                decoration: const InputDecoration(labelText: 'Subject'),
                items: subjects
                    .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                    .toList(),
                onChanged: (v) => setModalState(() => subjectId = v!),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: day,
                      decoration: const InputDecoration(labelText: 'Day'),
                      items: List.generate(
                        7,
                        (i) => DropdownMenuItem(
                          value: i + 1,
                          child: Text(_weekdays[i]),
                        ),
                      ),
                      onChanged: (v) => setModalState(() => day = v!),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: slotType,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: const [
                        DropdownMenuItem(value: 'lecture', child: Text('Lecture')),
                        DropdownMenuItem(value: 'lab', child: Text('Lab')),
                        DropdownMenuItem(value: 'self_study', child: Text('Self-study')),
                      ],
                      onChanged: (v) => setModalState(() => slotType = v!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: start,
                        );
                        if (picked != null) setModalState(() => start = picked);
                      },
                      child: Text('Start: ${start.format(ctx)}'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: end,
                        );
                        if (picked != null) setModalState(() => end = picked);
                      },
                      child: Text('End: ${end.format(ctx)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: kaamCtrl,
                decoration: const InputDecoration(
                  labelText: 'Kaam / Activity Title (Optional)',
                  hintText: 'e.g. Warm-up, Strings, Aptitude',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: detailCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Detail / Notes (Optional)',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: roomCtrl,
                decoration: const InputDecoration(labelText: 'Room / Venue'),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final sMin = start.hour * 60 + start.minute;
                    final eMin = end.hour * 60 + end.minute;
                    if (eMin <= sMin) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                          content: Text('End time must be after start time.'),
                        ),
                      );
                      return;
                    }
                    final existing =
                        ref.read(timetableSlotsStreamProvider).value ?? [];
                    final overlaps = existing.any((slot) =>
                        slot.dayOfWeek == day &&
                        sMin < slot.endTimeMinutes &&
                        eMin > slot.startTimeMinutes);
                    if (overlaps && ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                          content: Text('Warning: This overlaps an existing slot.'),
                        ),
                      );
                    }
                    final slotId = const Uuid().v4();
                    final roomText = roomCtrl.text.trim();
                    final kaamText = kaamCtrl.text.trim();
                    final detailText = detailCtrl.text.trim();
                    await ref.read(appDatabaseProvider).into(
                          ref.read(appDatabaseProvider).timetableSlots,
                        ).insert(
                          TimetableSlotsCompanion.insert(
                            id: slotId,
                            subjectId: subjectId,
                            dayOfWeek: day,
                            startTimeMinutes: sMin,
                            endTimeMinutes: eMin,
                            title: Value(kaamText.isEmpty ? null : kaamText),
                            detail: Value(detailText.isEmpty ? null : detailText),
                            room: Value(roomText.isEmpty ? null : roomText),
                            slotType: Value(slotType),
                            updatedAt: DateTime.now().toUtc(),
                          ),
                        );
                    if (ref
                        .read(preferencesServiceProvider)
                        .notificationsEnabled) {
                      final now = DateTime.now();
                      var daysUntil = (day - now.weekday) % 7;
                      var nextClass = DateTime(
                        now.year,
                        now.month,
                        now.day,
                        start.hour,
                        start.minute,
                      ).add(Duration(days: daysUntil));
                      if (nextClass.isBefore(now)) {
                        nextClass = nextClass.add(const Duration(days: 7));
                      }
                      final subjName = subjects
                              .where((s) => s.id == subjectId)
                              .firstOrNull
                              ?.name ??
                          'Class';
                      await NotificationService.instance.scheduleClassReminder(
                        slotId: slotId,
                        subjectId: subjectId,
                        subjectName: subjName,
                        room: roomText,
                        classStartLocal: nextClass,
                        minutesBefore: 10,
                      );
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Slot'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showPasteRoutineSheet(
    BuildContext context,
    List<Subject> subjects,
  ) async {
    final pasteCtrl = TextEditingController();
    int day = _segment == 1
        ? _selectedWeekday
        : (_segment == 2 ? _selectedCalendarDate.weekday : DateTime.now().weekday);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.xl,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paste Routine (Time | Kaam | Detail)',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Paste your schedule table (e.g. 10:00 – 10:30  Warm-up  Detail...) and optional "Aaj ka Goal" lines.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<int>(
                  initialValue: day,
                  decoration: const InputDecoration(labelText: 'Apply to Day'),
                  items: List.generate(
                    7,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text(_weekdays[i]),
                    ),
                  ),
                  onChanged: (v) => setModalState(() => day = v!),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: pasteCtrl,
                  maxLines: 7,
                  decoration: const InputDecoration(
                    hintText: '10:00 – 10:30\tWarm-up\tKal ke strings revise\n...',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final parsed = RoutineParser.parse(pasteCtrl.text);
                      if (parsed.slots.isEmpty && parsed.goals.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('No valid Time | Kaam | Detail rows found.'),
                          ),
                        );
                        return;
                      }
                      final db = ref.read(appDatabaseProvider);
                      final now = DateTime.now().toUtc();
                      String targetSubjectId;
                      if (subjects.isNotEmpty) {
                        targetSubjectId = subjects.first.id;
                      } else {
                        targetSubjectId = const Uuid().v4();
                        await db.into(db.subjects).insert(
                              SubjectsCompanion.insert(
                                id: targetSubjectId,
                                name: 'Daily Routine',
                                category: const Value('personal'),
                                createdAt: now,
                                updatedAt: now,
                              ),
                            );
                      }

                      await db.transaction(() async {
                        for (final slot in parsed.slots) {
                          await db.into(db.timetableSlots).insert(
                                TimetableSlotsCompanion.insert(
                                  id: const Uuid().v4(),
                                  subjectId: targetSubjectId,
                                  dayOfWeek: day,
                                  startTimeMinutes: slot.startMinutes,
                                  endTimeMinutes: slot.endMinutes,
                                  title: Value(slot.kaam),
                                  detail: Value(
                                    slot.detail.isEmpty ? null : slot.detail,
                                  ),
                                  slotType: const Value('self_study'),
                                  updatedAt: now,
                                ),
                              );
                        }
                        for (final goal in parsed.goals) {
                          await db.into(db.tasks).insert(
                                TasksCompanion.insert(
                                  id: const Uuid().v4(),
                                  subjectId: Value(targetSubjectId),
                                  title: goal,
                                  dueDateTime: Value(DateTime.now()
                                      .add(const Duration(hours: 8))
                                      .toUtc()),
                                  priority: const Value('high'),
                                  createdAt: now,
                                  updatedAt: now,
                                ),
                              );
                        }
                      });
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Imported ${parsed.slots.length} routine slots & ${parsed.goals.length} goals!',
                            ),
                          ),
                        );
                      }
                    },
                    child: const Text('Import Routine & Goals'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
