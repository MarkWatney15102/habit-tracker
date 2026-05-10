import 'package:flutter/material.dart';
import '../Components/database.dart';
import '../Models/habit.dart';
import 'habit_detail_page.dart';

// ── Palette ─────────────────────────────────────────────────────────────────

const _bg = Color(0xFF0F0F0F);
const _card = Color(0xFF1A1A1A);
const _cardBorder = Color(0xFF2A2A2A);
const _green = Color(0xFF4ADE80);
const _white = Color(0xFFFFFFFF);
const _grey = Color(0xFF8A8A8A);

// ── Category definitions ─────────────────────────────────────────────────────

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

// ── Effort definitions ────────────────────────────────────────────────────────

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

// ── HabitsPage ────────────────────────────────────────────────────────────────

class HabitsPage extends StatefulWidget {
  const HabitsPage({super.key});

  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  final _db = DatabaseConnector();
  List<Habit> _habits = [];
  Set<int> _completedIds = {};
  bool _loading = true;
  DateTime _selectedDate = DateTime.now();

  static final _todayDate = DateTime.now();

  String get _dateKey =>
      _selectedDate.toIso8601String().substring(0, 10);

  bool get _isToday =>
      _selectedDate.year == _todayDate.year &&
      _selectedDate.month == _todayDate.month &&
      _selectedDate.day == _todayDate.day;

  void _shiftDay(int delta) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: delta));
      _loading = true;
    });
    _loadCompletions();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final habits = await _db.getAllHabits();
    final completed = await _db.completedHabitIds(_dateKey);
    if (mounted) {
      setState(() {
        _habits = habits;
        _completedIds = completed;
        _loading = false;
      });
    }
  }

  Future<void> _loadCompletions() async {
    final completed = await _db.completedHabitIds(_dateKey);
    if (mounted) {
      setState(() {
        _completedIds = completed;
        _loading = false;
      });
    }
  }

  Future<void> _toggleHabit(Habit habit) async {
    final id = habit.id!;
    if (_completedIds.contains(id)) {
      await _db.unlogHabit(id, _dateKey);
      setState(() => _completedIds.remove(id));
    } else {
      await _db.logHabit(id, _dateKey);
      setState(() => _completedIds.add(id));
    }
  }

  Future<void> _openDetail(Habit habit) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HabitDetailPage(
          habit: habit,
          referenceDate: _selectedDate,
        ),
      ),
    );
    _load();
  }

  void _openAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AddHabitSheet(onSaved: _load),
    );
  }

  String _formattedDate(DateTime date) {
    const months = [
      'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni',
      'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'
    ];
    const days = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
    final dow = days[date.weekday - 1];
    return '$dow, ${date.day}. ${months[date.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final scheduled =
        _habits.where((h) => h.isScheduledOn(_selectedDate)).toList();
    final open =
        scheduled.where((h) => !_completedIds.contains(h.id)).toList();
    final done =
        scheduled.where((h) => _completedIds.contains(h.id)).toList();

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _green))
            : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                      child: _buildHeader(done.length, scheduled.length)),
                  if (scheduled.isEmpty)
                    const SliverFillRemaining(child: _EmptyState())
                  else ...[
                    // ── Offene Aufgaben ──────────────────────────────────
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => _HabitCard(
                            habit: open[i],
                            completed: false,
                            onTap: () => _openDetail(open[i]),
                            onToggle: () => _toggleHabit(open[i]),
                          ),
                          childCount: open.length,
                        ),
                      ),
                    ),

                    // ── Erledigt-Abschnitt ───────────────────────────────
                    if (done.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                          child: Row(
                            children: [
                              const Text('ERLEDIGT',
                                  style: TextStyle(
                                      color: _grey,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.2)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 1),
                                decoration: BoxDecoration(
                                  color: _green.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text('${done.length}',
                                    style: const TextStyle(
                                        color: _green,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (_, i) => _HabitCard(
                              habit: done[i],
                              completed: true,
                              onTap: () => _openDetail(done[i]),
                              onToggle: () => _toggleHabit(done[i]),
                            ),
                            childCount: done.length,
                          ),
                        ),
                      ),
                    ] else
                      const SliverPadding(
                          padding: EdgeInsets.only(bottom: 100)),
                  ],
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddSheet,
        backgroundColor: _green,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text('Neue Aufgabe', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildHeader(int done, int total) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date selector row
          Row(
            children: [
              _NavArrow(
                icon: Icons.chevron_left,
                onTap: () => _shiftDay(-1),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: GestureDetector(
                  onTap: _isToday
                      ? null
                      : () {
                          setState(() {
                            _selectedDate = DateTime.now();
                            _loading = true;
                          });
                          _loadCompletions();
                        },
                  child: Column(
                    children: [
                      Text(
                        _formattedDate(_selectedDate),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: _grey,
                            fontSize: 14,
                            fontWeight: FontWeight.w500),
                      ),
                      if (_isToday) ...[
                        const SizedBox(height: 2),
                        const Text('Heute',
                            style: TextStyle(
                                color: _green,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _NavArrow(
                icon: Icons.chevron_right,
                onTap: () => _shiftDay(1),
              ),
            ],
          ),
          const SizedBox(height: 14),
          RichText(
            text: const TextSpan(
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: _white),
              children: [
                TextSpan(text: 'Deine '),
                TextSpan(text: 'Aufgaben', style: TextStyle(color: _green)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (total > 0)
            Text(
              '$done von $total erledigt',
              style: const TextStyle(color: _grey, fontSize: 13),
            ),
          if (total > 0) ...[
            const SizedBox(height: 12),
            _ProgressBar(value: total == 0 ? 0 : done / total),
          ],
        ],
      ),
    );
  }
}

// ── Progress bar ──────────────────────────────────────────────────────────────

class _ProgressBar extends StatelessWidget {
  final double value;
  const _ProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 6,
        backgroundColor: _cardBorder,
        valueColor: const AlwaysStoppedAnimation(_green),
      ),
    );
  }
}

// ── Date nav arrow ────────────────────────────────────────────────────────────

class _NavArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _NavArrow({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? _card : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: enabled ? _cardBorder : Colors.transparent),
        ),
        child: Icon(icon,
            size: 20, color: enabled ? _white : _grey.withValues(alpha: 0.3)),
      ),
    );
  }
}

// ── Habit card ────────────────────────────────────────────────────────────────

class _HabitCard extends StatelessWidget {
  final Habit habit;
  final bool completed;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  const _HabitCard({
    required this.habit,
    required this.completed,
    required this.onTap,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Color(habit.colorValue);
    final borderColor = completed ? _green : _cardBorder;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: completed ? 1.5 : 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(habit.icon,
                    style: TextStyle(fontSize: 18, color: accent)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _CategoryBadge(label: habit.category, color: accent),
                        const SizedBox(width: 6),
                        _PointsBadge(points: habit.points),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(habit.name,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: completed ? _grey : _white,
                          decoration: completed ? TextDecoration.lineThrough : null,
                          decorationColor: _grey,
                        )),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: onToggle,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: completed ? _green : Colors.transparent,
                      border: Border.all(
                        color: completed ? _green : _cardBorder,
                        width: 2,
                      ),
                    ),
                    child: completed
                        ? const Icon(Icons.check, size: 16, color: Colors.black)
                        : null,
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

// ── Category badge ────────────────────────────────────────────────────────────

class _CategoryBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _CategoryBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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

// ── Points badge ──────────────────────────────────────────────────────────────

class _PointsBadge extends StatelessWidget {
  final int points;
  const _PointsBadge({required this.points});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFFD700).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text('⭐ $points',
          style: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFFFD700))),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('🌱', style: TextStyle(fontSize: 56)),
        SizedBox(height: 16),
        Text('Noch keine Aufgaben',
            style: TextStyle(color: _white, fontSize: 20, fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        Text('Tippe auf „Neue Aufgabe" um loszulegen.',
            style: TextStyle(color: _grey, fontSize: 14)),
      ],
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
              // prevent deselecting the last day
              if (selected && weekdays == bit) return;
              onChanged(weekdays ^ bit);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              height: 40,
              decoration: BoxDecoration(
                color: selected ? _green.withValues(alpha: 0.2) : const Color(0xFF252525),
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

// ── Add Habit Bottom Sheet ────────────────────────────────────────────────────

class _AddHabitSheet extends StatefulWidget {
  final VoidCallback onSaved;
  const _AddHabitSheet({required this.onSaved});

  @override
  State<_AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends State<_AddHabitSheet> {
  final _nameController = TextEditingController();
  int _selectedCategory = 0;
  int _selectedEffort = 0;
  int _weekdays = 127;
  bool _isOneTime = false;
  DateTime _targetDate = DateTime.now();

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
    final habit = Habit(
      name: name,
      category: cat.label,
      icon: cat.icon,
      colorValue: cat.colorValue,
      points: effort.points,
      weekdays: _isOneTime ? 0 : _weekdays,
      isOneTime: _isOneTime,
      targetDate: _isOneTime ? dateKey : null,
      createdAt: DateTime.now().toIso8601String(),
    );

    await DatabaseConnector().insertHabit(habit);
    if (mounted) Navigator.pop(context);
    widget.onSaved();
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
          const Text('Neue Aufgabe',
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: _white)),
          const SizedBox(height: 6),
          const Text('Was willst du erreichen?',
              style: TextStyle(color: _grey, fontSize: 14)),
          const SizedBox(height: 24),

          // Name field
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
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _green, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Category picker
          const Text('Kategorie',
              style: TextStyle(color: _grey, fontSize: 13, fontWeight: FontWeight.w500)),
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
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? color.withValues(alpha: 0.2) : const Color(0xFF252525),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? color : _cardBorder,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(cat.icon, style: TextStyle(color: color, fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(cat.label,
                          style: TextStyle(
                            color: selected ? color : _grey,
                            fontSize: 13,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                          )),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),

          // Effort picker
          const Text('Aufwand',
              style: TextStyle(color: _grey, fontSize: 13, fontWeight: FontWeight.w500)),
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
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFFFD700).withValues(alpha: 0.15)
                        : const Color(0xFF252525),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? const Color(0xFFFFD700) : _cardBorder,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(effort.icon, style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(effort.label,
                            style: TextStyle(
                              color: selected ? const Color(0xFFFFD700) : _grey,
                              fontSize: 12,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                            )),
                      ),
                      Text('${effort.points} Pkt',
                          style: TextStyle(
                            color: selected ? const Color(0xFFFFD700) : _grey,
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
                        const Text('Wird nur an einem bestimmten Datum angezeigt',
                            style: TextStyle(color: _grey, fontSize: 12)),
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

          // Date picker or weekday selector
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
          const SizedBox(height: 24),

          // Save button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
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
