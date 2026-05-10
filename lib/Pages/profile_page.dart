import 'package:flutter/material.dart';
import '../Components/database.dart';

const _bg = Color(0xFF0F0F0F);
const _card = Color(0xFF1A1A1A);
const _cardBorder = Color(0xFF2A2A2A);
const _green = Color(0xFF4ADE80);
const _white = Color(0xFFFFFFFF);
const _grey = Color(0xFF8A8A8A);

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => ProfilePageState();
}

class ProfilePageState extends State<ProfilePage> {
  int _totalHabits = 0;
  int _completedToday = 0;
  int _balance = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void reload() => _load();

  Future<void> _load() async {
    final db = DatabaseConnector();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final results = await Future.wait([
      db.getAllHabits(),
      db.completedHabitIds(today),
      db.getPointBalance(),
    ]);
    if (mounted) {
      setState(() {
        _totalHabits = (results[0] as List).length;
        _completedToday = (results[1] as Set).length;
        _balance = results[2] as int;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                      fontSize: 30, fontWeight: FontWeight.bold, color: _white),
                  children: [
                    TextSpan(text: 'Mein '),
                    TextSpan(
                        text: 'Profil',
                        style: TextStyle(color: _green)),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Avatar + Name
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _green.withValues(alpha: 0.15),
                        border: Border.all(color: _green, width: 2),
                      ),
                      child: const Center(
                        child: Text('🙂', style: TextStyle(fontSize: 40)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Mein Konto',
                        style: TextStyle(
                            color: _white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    const Text('Habit Tracker Nutzer',
                        style: TextStyle(color: _grey, fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Stats row
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      value: '$_totalHabits',
                      label: 'Aufgaben',
                      icon: '📋',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      value: '$_completedToday',
                      label: 'Heute erledigt',
                      icon: '✅',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      value: '$_balance',
                      label: 'Punkte',
                      icon: '⭐',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final String icon;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardBorder),
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  color: _green, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _grey, fontSize: 11)),
        ],
      ),
    );
  }
}

