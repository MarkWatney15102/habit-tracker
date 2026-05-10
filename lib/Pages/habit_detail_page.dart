import 'package:flutter/material.dart';
import '../Components/database.dart';
import '../Models/habit.dart';

// ── Local constants (mirrored from habits_page) ───────────────────────────────

class _Category {
  final String label;
  final String icon;
  final int colorValue;
  const _Category(this.label, this.icon, this.colorValue);
}

const _categories = [
  _Category('Lernen', '◇', 0xFF4ADE80),
  _Category('Sport', '○', 0xFF60A5FA),
  _Category('Geist', '△', 0xFFA78BFA),
  _Category('Gesundheit', '♡', 0xFFF87171),
  _Category('Eigenes Ziel', '+', 0xFFFFD700),
];

class _Effort {
  final String label;
  final String icon;
  final int points;
  const _Effort(this.label, this.icon, this.points);
}

const _efforts = [
  _Effort('Schnell gemacht', '⚡', 10),
  _Effort('Normal', '📝', 20),
  _Effort('Aufwändiger', '💪', 30),
  _Effort('Sehr Aufwändig', '🔥', 40),
];

// ── Palette ──────────────────────────────────────────────────────────────────

const _bg = Color(0xFF0F0F0F);
const _card = Color(0xFF1A1A1A);
const _cardBorder = Color(0xFF2A2A2A);
const _green = Color(0xFF4ADE80);
const _white = Color(0xFFFFFFFF);
const _grey = Color(0xFF8A8A8A);
const _gold = Color(0xFFFFD700);

// ── HabitDetailPage ───────────────────────────────────────────────────────────

class HabitDetailPage extends StatefulWidget {
  final Habit habit;
  final DateTime referenceDate;

  const HabitDetailPage({
    super.key,
    required this.habit,
    required this.referenceDate,
  });

  @override
  State<HabitDetailPage> createState() => _HabitDetailPageState();
}

class _HabitDetailPageState extends State<HabitDetailPage> {
  final _db = DatabaseConnector();
  late Habit _habit;
  Set<String> _completedDates = {};
  bool _loading = true;

  static const _days = 14;

  String _toKey(DateTime d) => d.toIso8601String().substring(0, 10);

  String get _refKey => _toKey(widget.referenceDate);

  bool get _completedOnRef => _completedDates.contains(_refKey);

  /// The 14-day window: [referenceDate - 13 days … referenceDate]
  List<DateTime> get _window => List.generate(
        _days,
        (i) => widget.referenceDate.subtract(Duration(days: _days - 1 - i)),
      );

  @override
  void initState() {
    super.initState();
    _habit = widget.habit;
    _load();
  }

  Future<void> _load() async {
    final from = _toKey(widget.referenceDate.subtract(const Duration(days: _days - 1)));
    final to = _refKey;
    final dates =
        await _db.getCompletedDatesForHabit(_habit.id!, from, to);
    if (mounted) setState(() { _completedDates = dates; _loading = false; });
  }

  void _openEditSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _HabitEditSheet(
        habit: _habit,
        onSaved: (updated) => setState(() => _habit = updated),
      ),
    );
  }

  Future<void> _deleteHabit() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Aufgabe löschen',
            style: TextStyle(color: _white, fontWeight: FontWeight.bold)),
        content: const Text(
          'Die Aufgabe wird nicht mehr angezeigt. Bisherige Erledigungen und Punkte bleiben erhalten.',
          style: TextStyle(color: _grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Abbrechen', style: TextStyle(color: _grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Löschen',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _db.deleteHabit(_habit.id!);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _toggle() async {
    final id = _habit.id!;
    if (_completedOnRef) {
      await _db.unlogHabit(id, _refKey);
      setState(() => _completedDates.remove(_refKey));
    } else {
      await _db.logHabit(id, _refKey);
      setState(() => _completedDates.add(_refKey));
    }
  }

  /// Consecutive completed days ending on referenceDate (capped at window size).
  int get _streak {
    int count = 0;
    for (int i = 0; i < _days; i++) {
      final key = _toKey(widget.referenceDate.subtract(Duration(days: i)));
      if (_completedDates.contains(key)) {
        count++;
      } else {
        break;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final accent = Color(_habit.colorValue);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: _white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: _openEditSheet,
            tooltip: 'Bearbeiten',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: _deleteHabit,
            tooltip: 'Löschen',
            color: Colors.redAccent,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _green))
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Habit info ─────────────────────────────────────────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: Text(_habit.icon,
                              style:
                                  TextStyle(fontSize: 24, color: accent)),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  _Badge(
                                      label: _habit.category,
                                      color: accent),
                                  const SizedBox(width: 6),
                                  _Badge(
                                      label: '⭐ ${_habit.points}',
                                      color: _gold),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(_habit.name,
                                  style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: _white)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Schedule info ──────────────────────────────────────
                    if (_habit.isOneTime)
                      _OneTimeDateBadge(targetDate: _habit.targetDate!)
                    else
                      _WeekdayRow(
                        weekdays: _habit.weekdays,
                        referenceDate: widget.referenceDate,
                      ),
                    // ── 14-day streak card ─────────────────────────────────
                    if (!_habit.isOneTime) ...[
                      const SizedBox(height: 24),
                      Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Letzte 14 Tage',
                                  style: TextStyle(
                                      color: _grey,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500)),
                              if (_streak > 0)
                                Row(
                                  children: [
                                    const Text('★ ',
                                        style: TextStyle(
                                            color: _gold, fontSize: 13)),
                                    Text('$_streak Tage in Folge',
                                        style: const TextStyle(
                                            color: _gold,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600)),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _StreakGrid(
                            window: _window,
                            completedDates: _completedDates,
                            referenceDate: widget.referenceDate,
                          ),
                        ],
                      ),
                    ),
                    ],
                    const Spacer(),

                    // ── Toggle button ──────────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _toggle,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _completedOnRef ? _cardBorder : _green,
                          foregroundColor:
                              _completedOnRef ? _grey : Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: _completedOnRef
                                ? const BorderSide(color: _cardBorder)
                                : BorderSide.none,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _completedOnRef
                                  ? Icons.undo_rounded
                                  : Icons.check_circle_outline,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _completedOnRef
                                  ? 'Als offen markieren'
                                  : 'Als erledigt markieren',
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// ── Streak grid ───────────────────────────────────────────────────────────────

class _StreakGrid extends StatelessWidget {
  final List<DateTime> window;
  final Set<String> completedDates;
  final DateTime referenceDate;

  const _StreakGrid({
    required this.window,
    required this.completedDates,
    required this.referenceDate,
  });

  String _toKey(DateTime d) => d.toIso8601String().substring(0, 10);

  String _label(DateTime d) {
    const abbr = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
    final today = DateTime.now();
    if (d.year == today.year && d.month == today.month && d.day == today.day) {
      return 'heute';
    }
    return abbr[d.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(window.length, (i) {
        final day = window[i];
        final done = completedDates.contains(_toKey(day));
        // Show label at first, middle and last position
        final showLabel = i == 0 || i == 7 || i == window.length - 1;

        return Expanded(
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: done ? _green : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: done ? _green : _cardBorder,
                    width: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 14,
                child: showLabel
                    ? Text(
                        _label(day),
                        style: const TextStyle(
                            color: _grey,
                            fontSize: 9,
                            fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center,
                      )
                    : null,
              ),
            ],
          ),
        );
      }),
    );
  }
}

// ── One-time date badge ───────────────────────────────────────────────────────

class _OneTimeDateBadge extends StatelessWidget {
  final String targetDate;
  const _OneTimeDateBadge({required this.targetDate});

  String _format(String iso) {
    final d = DateTime.parse(iso);
    const months = [
      'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni',
      'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'
    ];
    const days = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
    return '${days[d.weekday - 1]}, ${d.day}. ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _green.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today_outlined, color: _green, size: 16),
          const SizedBox(width: 10),
          Text(_format(targetDate),
              style: const TextStyle(
                  color: _green,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: _green.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text('Einmalig',
                style: TextStyle(
                    color: _green,
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

// ── Weekday row ───────────────────────────────────────────────────────────────

class _WeekdayRow extends StatelessWidget {
  final int weekdays;
  final DateTime referenceDate;
  const _WeekdayRow({required this.weekdays, required this.referenceDate});

  static const _labels = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

  @override
  Widget build(BuildContext context) {
    final todayBit = referenceDate.weekday - 1;
    return Row(
      children: List.generate(7, (i) {
        final active = weekdays & (1 << i) != 0;
        final isRef = i == todayBit;
        return Expanded(
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 32,
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                decoration: BoxDecoration(
                  color: active
                      ? (isRef
                          ? _green
                          : _green.withValues(alpha: 0.18))
                      : const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: active
                        ? (isRef ? _green : _green.withValues(alpha: 0.4))
                        : _cardBorder,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  _labels[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: active
                        ? (isRef ? Colors.black : _green)
                        : _grey.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

// ── Edit sheet ────────────────────────────────────────────────────────────────

class _HabitEditSheet extends StatefulWidget {
  final Habit habit;
  final ValueChanged<Habit> onSaved;
  const _HabitEditSheet({required this.habit, required this.onSaved});

  @override
  State<_HabitEditSheet> createState() => _HabitEditSheetState();
}

class _HabitEditSheetState extends State<_HabitEditSheet> {
  late final TextEditingController _nameController;
  late int _selectedCategory;
  late int _selectedEffort;
  late int _weekdays;
  late bool _isOneTime;
  late DateTime _targetDate;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.habit.name);
    _selectedCategory = _categories.indexWhere(
        (c) => c.label == widget.habit.category);
    if (_selectedCategory < 0) _selectedCategory = 0;
    _selectedEffort = _efforts.indexWhere(
        (e) => e.points == widget.habit.points);
    if (_selectedEffort < 0) _selectedEffort = 0;
    _weekdays = widget.habit.weekdays;
    _isOneTime = widget.habit.isOneTime;
    _targetDate = widget.habit.targetDate != null
        ? DateTime.parse(widget.habit.targetDate!)
        : DateTime.now();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    const months = [
      'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni',
      'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'
    ];
    const days = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
    return '${days[d.weekday - 1]}, ${d.day}. ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final cat = _categories[_selectedCategory];
    final effort = _efforts[_selectedEffort];
    final dateKey = _targetDate.toIso8601String().substring(0, 10);
    final updated = Habit(
      id: widget.habit.id,
      name: name,
      category: cat.label,
      icon: cat.icon,
      colorValue: cat.colorValue,
      points: effort.points,
      weekdays: _isOneTime ? 0 : _weekdays,
      isOneTime: _isOneTime,
      targetDate: _isOneTime ? dateKey : null,
      createdAt: widget.habit.createdAt,
    );
    await DatabaseConnector().updateHabit(updated);
    if (mounted) Navigator.pop(context);
    widget.onSaved(updated);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Aufgabe bearbeiten',
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: _white)),
          const SizedBox(height: 6),
          const Text('Passe Name, Kategorie oder Aufwand an.',
              style: TextStyle(color: _grey, fontSize: 14)),
          const SizedBox(height: 24),

          // Name
          const Text('Name',
              style: TextStyle(
                  color: _grey, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            autofocus: true,
            style: const TextStyle(color: _white),
            decoration: InputDecoration(
              hintText: 'Name der Aufgabe …',
              hintStyle: const TextStyle(color: _grey),
              filled: true,
              fillColor: const Color(0xFF252525),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _green, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Category
          const Text('Kategorie',
              style: TextStyle(
                  color: _grey, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(_categories.length, (i) {
              final cat = _categories[i];
              final selected = _selectedCategory == i;
              final color = Color(cat.colorValue);
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withValues(alpha: 0.2)
                        : const Color(0xFF252525),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? color : _cardBorder,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(cat.icon,
                          style: TextStyle(color: color, fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(cat.label,
                          style: TextStyle(
                            color: selected ? color : _grey,
                            fontSize: 13,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          )),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),

          // Effort
          const Text('Aufwand',
              style: TextStyle(
                  color: _grey, fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 2.8,
            children: List.generate(_efforts.length, (i) {
              final effort = _efforts[i];
              final selected = _selectedEffort == i;
              return GestureDetector(
                onTap: () => setState(() => _selectedEffort = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? _gold.withValues(alpha: 0.15)
                        : const Color(0xFF252525),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? _gold : _cardBorder,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(effort.icon,
                          style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(effort.label,
                            style: TextStyle(
                              color: selected ? _gold : _grey,
                              fontSize: 12,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            )),
                      ),
                      Text('${effort.points} Pkt',
                          style: TextStyle(
                            color: selected ? _gold : _grey,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          )),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),

          // One-time toggle
          GestureDetector(
            onTap: () => setState(() => _isOneTime = !_isOneTime),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _isOneTime
                    ? _green.withValues(alpha: 0.08)
                    : const Color(0xFF252525),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isOneTime ? _green : _cardBorder,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Einmalige Aufgabe',
                            style: TextStyle(
                                color: _isOneTime ? _green : _white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        const Text(
                            'Wird nur an einem bestimmten Datum angezeigt',
                            style:
                                TextStyle(color: _grey, fontSize: 12)),
                      ],
                    ),
                  ),
                  Switch(
                    value: _isOneTime,
                    onChanged: (v) => setState(() => _isOneTime = v),
                    activeThumbColor: _green,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (_isOneTime) ...[
            const Text('Datum',
                style: TextStyle(
                    color: _grey,
                    fontSize: 13,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _targetDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  builder: (ctx, child) => Theme(
                    data: ThemeData.dark().copyWith(
                      colorScheme: const ColorScheme.dark(
                        primary: _green,
                        surface: _card,
                      ),
                    ),
                    child: child!,
                  ),
                );
                if (picked != null) setState(() => _targetDate = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: _green.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: _green.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined,
                        color: _green, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      _formatDate(_targetDate),
                      style: const TextStyle(
                          color: _green,
                          fontSize: 14,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            const Text('Wochentage',
                style: TextStyle(
                    color: _grey,
                    fontSize: 13,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 10),
            _WeekdaySelector(
              weekdays: _weekdays,
              onChanged: (v) => setState(() => _weekdays = v),
            ),
          ],
          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Speichern',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Weekday selector ──────────────────────────────────────────────────────────

const _weekdayLabels = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

class _WeekdaySelector extends StatelessWidget {
  final int weekdays;
  final ValueChanged<int> onChanged;
  const _WeekdaySelector({required this.weekdays, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(7, (i) {
        final bit = 1 << i;
        final selected = weekdays & bit != 0;
        return Expanded(
          child: GestureDetector(
            onTap: () {
              if (selected && weekdays == bit) return;
              onChanged(weekdays ^ bit);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              height: 40,
              decoration: BoxDecoration(
                color: selected
                    ? _green.withValues(alpha: 0.2)
                    : const Color(0xFF252525),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? _green : _cardBorder,
                  width: selected ? 1.5 : 1,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                _weekdayLabels[i],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      selected ? FontWeight.w700 : FontWeight.normal,
                  color: selected ? _green : _grey,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ── Badge ─────────────────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }
}
