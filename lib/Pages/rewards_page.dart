import 'package:flutter/material.dart';
import '../Components/database.dart';
import '../Models/reward.dart';
import 'reward_detail_page.dart';

// ── Palette ──────────────────────────────────────────────────────────────────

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

// ── RewardsPage ───────────────────────────────────────────────────────────────

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State<RewardsPage> createState() => RewardsPageState();
}

class RewardsPageState extends State<RewardsPage> {
  final _db = DatabaseConnector();
  List<Reward> _rewards = [];
  Set<int> _redeemedIds = {};
  int _balance = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void reload() => _load();

  Future<void> _load() async {
    final results = await Future.wait([
      _db.getAllRewards(),
      _db.getPointBalance(),
      _db.getRedeemedRewardIds(),
    ]);
    if (mounted) {
      setState(() {
        _rewards = results[0] as List<Reward>;
        _balance = results[1] as int;
        _redeemedIds = results[2] as Set<int>;
        _loading = false;
      });
    }
  }

  Future<void> _openDetail(Reward reward) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RewardDetailPage(reward: reward),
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
      builder: (_) => _AddRewardSheet(onSaved: _load),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _green))
            : Builder(builder: (context) {
                final active = _rewards
                    .where((r) =>
                        !(r.isOneTime && _redeemedIds.contains(r.id)))
                    .toList();
                final done = _rewards
                    .where((r) =>
                        r.isOneTime && _redeemedIds.contains(r.id))
                    .toList();

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _buildHeader()),
                    if (active.isEmpty && done.isEmpty)
                      const SliverFillRemaining(child: _EmptyRewards())
                    else ...[
                      if (active.isNotEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (_, i) => _RewardCard(
                                reward: active[i],
                                redeemed: false,
                                onTap: () => _openDetail(active[i]),
                              ),
                              childCount: active.length,
                            ),
                          ),
                        ),
                      if (done.isNotEmpty) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding:
                                const EdgeInsets.fromLTRB(20, 16, 20, 10),
                            child: Row(
                              children: [
                                const Text('EINGELÖST',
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
                          padding:
                              const EdgeInsets.fromLTRB(20, 0, 20, 0),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (_, i) => _RewardCard(
                                reward: done[i],
                                redeemed: true,
                                onTap: () => _openDetail(done[i]),
                              ),
                              childCount: done.length,
                            ),
                          ),
                        ),
                      ],
                    ],
                    const SliverPadding(
                        padding: EdgeInsets.only(bottom: 100)),
                  ],
                );
              }),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddSheet,
        backgroundColor: _gold,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text('Neue Belohnung',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: const TextSpan(
              style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: _white),
              children: [
                TextSpan(text: 'Deine '),
                TextSpan(
                    text: 'Belohnungen',
                    style: TextStyle(color: _gold)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _gold.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Text('⭐',
                    style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$_balance Punkte',
                        style: const TextStyle(
                            color: _gold,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const Text('verfügbares Guthaben',
                        style: TextStyle(color: _grey, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Reward card ───────────────────────────────────────────────────────────────

class _RewardCard extends StatelessWidget {
  final Reward reward;
  final bool redeemed;
  final VoidCallback onTap;

  const _RewardCard({
    required this.reward,
    required this.redeemed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dimmed = redeemed;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: dimmed ? _green.withValues(alpha: 0.4) : _cardBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: Text(reward.icon,
                  style: const TextStyle(fontSize: 22)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(reward.name,
                            style: TextStyle(
                                color: dimmed ? _grey : _white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600)),
                      ),
                      if (reward.isOneTime)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: (dimmed ? _green : _grey)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            dimmed ? '✓ Eingelöst' : 'Einmalig',
                            style: TextStyle(
                                color: dimmed ? _green : _grey,
                                fontSize: 10,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('⭐ ${reward.cost} Punkte',
                      style: TextStyle(
                          color: dimmed
                              ? _grey.withValues(alpha: 0.6)
                              : _gold,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: _grey, size: 20),
          ],
        ),
      ),
    );
  }
}

// ── Log entry ─────────────────────────────────────────────────────────────────


// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyRewards extends StatelessWidget {
  const _EmptyRewards();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('🏆', style: TextStyle(fontSize: 56)),
        SizedBox(height: 16),
        Text('Noch keine Belohnungen',
            style: TextStyle(
                color: _white,
                fontSize: 20,
                fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        Text('Lege Belohnungen fest, die du dir\nmit Punkten verdienen kannst.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _grey, fontSize: 14)),
      ],
    );
  }
}

// ── Add Reward Sheet ──────────────────────────────────────────────────────────

class _AddRewardSheet extends StatefulWidget {
  final VoidCallback onSaved;
  const _AddRewardSheet({required this.onSaved});

  @override
  State<_AddRewardSheet> createState() => _AddRewardSheetState();

}

class _AddRewardSheetState extends State<_AddRewardSheet> {
  final _nameController = TextEditingController();
  final _costController = TextEditingController();
  String _selectedIcon = _rewardIcons[0];
  bool _isOneTime = false;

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

    await DatabaseConnector().insertReward(Reward(
      name: name,
      icon: _selectedIcon,
      cost: cost,
      isOneTime: _isOneTime,
      createdAt: DateTime.now().toIso8601String(),
    ));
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
          const Text('Neue Belohnung',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _white)),
          const SizedBox(height: 6),
          const Text('Was möchtest du dir gönnen?',
              style: TextStyle(color: _grey, fontSize: 14)),
          const SizedBox(height: 24),

          // Icon selection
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
                    child:
                        Text(icon, style: const TextStyle(fontSize: 22)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // Name field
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
              hintText: 'z. B. Pizza bestellen …',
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

          // Cost field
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
              child: const Text('Hinzufügen',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
