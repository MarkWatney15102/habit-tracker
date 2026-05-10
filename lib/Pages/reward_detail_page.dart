import 'package:flutter/material.dart';
import '../Components/database.dart';
import '../Models/reward.dart';

const _bg = Color(0xFF0F0F0F);
const _card = Color(0xFF1A1A1A);
const _cardBorder = Color(0xFF2A2A2A);
const _green = Color(0xFF4ADE80);
const _gold = Color(0xFFFFD700);
const _white = Color(0xFFFFFFFF);
const _grey = Color(0xFF8A8A8A);

const _rewardIcons = [
  '🍕', '🎮', '🍺', '🎬', '🛍️', '🏖️',
  '🎵', '🍰', '🎁', '🏆', '☕', '🍜',
  '📚', '🎲', '🎯', '🍦', '🚀', '💆',
];

class RewardDetailPage extends StatefulWidget {
  final Reward reward;

  const RewardDetailPage({super.key, required this.reward});

  @override
  State<RewardDetailPage> createState() => _RewardDetailPageState();
}

class _RewardDetailPageState extends State<RewardDetailPage> {
  final _db = DatabaseConnector();
  late Reward _reward;
  List<RewardLog> _logs = [];
  int _balance = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reward = widget.reward;
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _db.getRewardLogsForReward(_reward.id!),
      _db.getPointBalance(),
    ]);
    if (mounted) {
      setState(() {
        _logs = results[0] as List<RewardLog>;
        _balance = results[1] as int;
        _loading = false;
      });
    }
  }

  Future<void> _redeem() async {
    try {
      await _db.redeemReward(_reward);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${_reward.icon} ${_reward.name} eingelöst!',
              style: const TextStyle(color: _white)),
          backgroundColor: _card,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Nicht genug Punkte',
              style: TextStyle(color: _white)),
          backgroundColor: Colors.red.shade900,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    }
  }

  Future<void> _undoRedemption(RewardLog log) async {
    await _db.deleteRewardLog(log.id!);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${log.icon} Einlösung rückgängig gemacht',
            style: const TextStyle(color: _white)),
        backgroundColor: _card,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  Future<void> _deleteReward() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Belohnung löschen',
            style: TextStyle(color: _white, fontWeight: FontWeight.bold)),
        content: const Text(
          'Die Belohnung und ihr Verlauf werden dauerhaft gelöscht.',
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
      await _db.deleteReward(_reward.id!);
      if (mounted) Navigator.pop(context);
    }
  }

  void _openEditSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _RewardEditSheet(
        reward: _reward,
        onSaved: (updated) {
          setState(() => _reward = updated);
          _load();
        },
      ),
    );
  }

  bool get _alreadyRedeemed => _reward.isOneTime && _logs.isNotEmpty;
  bool get _canAfford => !_alreadyRedeemed && _balance >= _reward.cost;

  @override
  Widget build(BuildContext context) {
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
            onPressed: _deleteReward,
            tooltip: 'Löschen',
            color: Colors.redAccent,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _green))
          : SafeArea(
              top: false,
              child: Column(
                children: [
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: _buildInfo()),
                        if (_logs.isEmpty)
                          const SliverToBoxAdapter(child: _EmptyLogs())
                        else ...[
                          SliverToBoxAdapter(
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 16, 20, 10),
                              child: Row(
                                children: [
                                  const Text('VERLAUF',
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
                                      color: _gold.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text('${_logs.length}×',
                                        style: const TextStyle(
                                            color: _gold,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding:
                                const EdgeInsets.fromLTRB(20, 0, 20, 16),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (_, i) => Dismissible(
                                  key: ValueKey(_logs[i].id),
                                  direction: DismissDirection.endToStart,
                                  onDismissed: (_) =>
                                      _undoRedemption(_logs[i]),
                                  background: Container(
                                    margin:
                                        const EdgeInsets.only(bottom: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade900,
                                      borderRadius:
                                          BorderRadius.circular(14),
                                    ),
                                    alignment: Alignment.centerRight,
                                    padding:
                                        const EdgeInsets.only(right: 20),
                                    child: const Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.undo_rounded,
                                            color: _white, size: 20),
                                        SizedBox(height: 3),
                                        Text('Rückgängig',
                                            style: TextStyle(
                                                color: _white,
                                                fontSize: 10,
                                                fontWeight:
                                                    FontWeight.w600)),
                                      ],
                                    ),
                                  ),
                                  child: _LogEntry(log: _logs[i]),
                                ),
                                childCount: _logs.length,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // ── Redeem button pinned at bottom ─────────────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _canAfford ? _redeem : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _canAfford ? _gold : _cardBorder,
                          foregroundColor:
                              _canAfford ? Colors.black : _grey,
                          disabledBackgroundColor: _cardBorder,
                          disabledForegroundColor: _grey,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_alreadyRedeemed ? '✓ ' : '⭐ ',
                                style: const TextStyle(fontSize: 16)),
                            Text(
                              _alreadyRedeemed
                                  ? 'Bereits eingelöst'
                                  : _canAfford
                                      ? 'Einlösen für ${_reward.cost} Punkte'
                                      : 'Nicht genug Punkte (${_reward.cost} benötigt)',
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfo() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(_reward.icon,
                    style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_reward.name,
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: _white)),
                    const SizedBox(height: 4),
                    Text('⭐ ${_reward.cost} Punkte',
                        style: const TextStyle(
                            color: _gold,
                            fontSize: 14,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _gold.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Text('⭐',
                    style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Text('$_balance Punkte verfügbar',
                    style: const TextStyle(
                        color: _gold,
                        fontSize: 13,
                        fontWeight: FontWeight.w500)),
                const Spacer(),
                Text('${_logs.length}× eingelöst',
                    style: const TextStyle(
                        color: _grey, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Log entry ─────────────────────────────────────────────────────────────────

class _LogEntry extends StatelessWidget {
  final RewardLog log;
  const _LogEntry({required this.log});

  String _formatDate(String iso) {
    final d = DateTime.parse(iso);
    const months = [
      'Jan', 'Feb', 'Mär', 'Apr', 'Mai', 'Jun',
      'Jul', 'Aug', 'Sep', 'Okt', 'Nov', 'Dez'
    ];
    return '${d.day}. ${months[d.month - 1]} ${d.year}  '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: _gold, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(_formatDate(log.redeemedAt),
                style: const TextStyle(color: _white, fontSize: 14)),
          ),
          Text('−${log.pointsSpent}',
              style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 14,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// ── Empty logs ────────────────────────────────────────────────────────────────

class _EmptyLogs extends StatelessWidget {
  const _EmptyLogs();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Text('🎯', style: TextStyle(fontSize: 40)),
          SizedBox(height: 12),
          Text('Noch nicht eingelöst',
              style: TextStyle(
                  color: _white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold)),
          SizedBox(height: 6),
          Text('Tippe auf „Einlösen" wenn du\ndir diese Belohnung gönnst.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _grey, fontSize: 13)),
        ],
      ),
    );
  }
}

// ── Edit sheet ────────────────────────────────────────────────────────────────

class _RewardEditSheet extends StatefulWidget {
  final Reward reward;
  final ValueChanged<Reward> onSaved;
  const _RewardEditSheet({required this.reward, required this.onSaved});

  @override
  State<_RewardEditSheet> createState() => _RewardEditSheetState();
}

class _RewardEditSheetState extends State<_RewardEditSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _costController;
  late String _selectedIcon;
  late bool _isOneTime;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.reward.name);
    _costController =
        TextEditingController(text: '${widget.reward.cost}');
    _selectedIcon = widget.reward.icon;
    _isOneTime = widget.reward.isOneTime;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _costController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final cost = int.tryParse(_costController.text.trim()) ?? 0;
    if (name.isEmpty || cost <= 0) return;

    final updated = widget.reward.copyWith(
        name: name, icon: _selectedIcon, cost: cost, isOneTime: _isOneTime);
    await DatabaseConnector().updateReward(updated);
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
          const Text('Belohnung bearbeiten',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _white)),
          const SizedBox(height: 6),
          const Text('Passe Name, Icon oder Kosten an.',
              style: TextStyle(color: _grey, fontSize: 14)),
          const SizedBox(height: 24),

          // Icon grid
          const Text('Icon',
              style: TextStyle(
                  color: _grey,
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          SizedBox(
            height: 110,
            child: GridView.builder(
              scrollDirection: Axis.horizontal,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: _rewardIcons.length,
              itemBuilder: (_, i) {
                final icon = _rewardIcons[i];
                final selected = _selectedIcon == icon;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIcon = icon),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      color: selected
                          ? _gold.withValues(alpha: 0.2)
                          : const Color(0xFF252525),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? _gold : _cardBorder,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(icon,
                        style: const TextStyle(fontSize: 22)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // Name
          const Text('Name',
              style: TextStyle(
                  color: _grey,
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            autofocus: true,
            style: const TextStyle(color: _white),
            decoration: InputDecoration(
              hintText: 'Name der Belohnung …',
              hintStyle: const TextStyle(color: _grey),
              filled: true,
              fillColor: const Color(0xFF252525),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _gold, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Cost
          const Text('Kosten (Punkte)',
              style: TextStyle(
                  color: _grey,
                  fontSize: 13,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          TextField(
            controller: _costController,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: _white),
            decoration: InputDecoration(
              hintText: 'z. B. 100',
              hintStyle: const TextStyle(color: _grey),
              prefixText: '⭐  ',
              prefixStyle: const TextStyle(color: _gold),
              filled: true,
              fillColor: const Color(0xFF252525),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _gold, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // One-time toggle
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _isOneTime
                  ? _gold.withValues(alpha: 0.08)
                  : const Color(0xFF252525),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _isOneTime
                    ? _gold.withValues(alpha: 0.3)
                    : _cardBorder,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Einmalige Belohnung',
                          style: TextStyle(
                              color: _isOneTime ? _gold : _white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      const Text(
                          'Kann nur einmal eingelöst werden',
                          style: TextStyle(color: _grey, fontSize: 12)),
                    ],
                  ),
                ),
                Switch(
                  value: _isOneTime,
                  onChanged: (v) => setState(() => _isOneTime = v),
                  activeThumbColor: _gold,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Speichern',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
