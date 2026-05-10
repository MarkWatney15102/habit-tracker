import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../Models/habit.dart';
import '../Models/reward.dart';

class DatabaseConnector {
  static final DatabaseConnector _instance = DatabaseConnector._internal();
  factory DatabaseConnector() => _instance;
  DatabaseConnector._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      join(dbPath, 'tracker.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE habits (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            name        TEXT    NOT NULL,
            category    TEXT    NOT NULL,
            icon        TEXT    NOT NULL,
            color_value INTEGER NOT NULL,
            points      INTEGER NOT NULL DEFAULT 10,
            weekdays    INTEGER NOT NULL DEFAULT 127,
            is_one_time INTEGER NOT NULL DEFAULT 0,
            target_date TEXT,
            archived_at TEXT,
            created_at  TEXT    NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE habit_logs (
            id       INTEGER PRIMARY KEY AUTOINCREMENT,
            habit_id INTEGER NOT NULL,
            date     TEXT    NOT NULL,
            FOREIGN KEY (habit_id) REFERENCES habits(id) ON DELETE CASCADE,
            UNIQUE (habit_id, date)
          )
        ''');
        await db.execute('''
          CREATE TABLE rewards (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            name        TEXT    NOT NULL,
            icon        TEXT    NOT NULL,
            cost        INTEGER NOT NULL,
            is_one_time INTEGER NOT NULL DEFAULT 0,
            created_at  TEXT    NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE reward_logs (
            id           INTEGER PRIMARY KEY AUTOINCREMENT,
            reward_id    INTEGER NOT NULL,
            reward_name  TEXT    NOT NULL,
            icon         TEXT    NOT NULL,
            points_spent INTEGER NOT NULL,
            redeemed_at  TEXT    NOT NULL,
            FOREIGN KEY (reward_id) REFERENCES rewards(id) ON DELETE CASCADE
          )
        ''');
      },
    );
  }

  // ── Habits ────────────────────────────────────────────────────────────────

  Future<int> insertHabit(Habit habit) async {
    final db = await database;
    return db.insert('habits', habit.toMap()..remove('id'));
  }

  Future<List<Habit>> getAllHabits() async {
    final db = await database;
    final rows = await db.query(
      'habits',
      where: 'archived_at IS NULL',
      orderBy: 'created_at DESC',
    );
    return rows.map(Habit.fromMap).toList();
  }

  Future<void> deleteHabit(int id) async {
    final db = await database;
    await db.update(
      'habits',
      {'archived_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateHabit(Habit habit) async {
    final db = await database;
    await db.update(
      'habits',
      {
        'name': habit.name,
        'category': habit.category,
        'icon': habit.icon,
        'color_value': habit.colorValue,
        'points': habit.points,
        'weekdays': habit.weekdays,
        'is_one_time': habit.isOneTime ? 1 : 0,
        'target_date': habit.targetDate,
      },
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  /// Returns the total points earned across all completed habit logs.
  Future<int> getTotalPoints() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(h.points), 0) AS total
      FROM habit_logs hl
      JOIN habits h ON hl.habit_id = h.id
    ''');
    return (rows.first['total'] as num).toInt();
  }

  // ── Habit Logs (completion tracking) ─────────────────────────────────────

  /// Marks [habitId] as done on [date] (format: yyyy-MM-dd).
  Future<void> logHabit(int habitId, String date) async {
    final db = await database;
    await db.insert(
      'habit_logs',
      {'habit_id': habitId, 'date': date},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Removes the completion mark for [habitId] on [date].
  Future<void> unlogHabit(int habitId, String date) async {
    final db = await database;
    await db.delete(
      'habit_logs',
      where: 'habit_id = ? AND date = ?',
      whereArgs: [habitId, date],
    );
  }

  /// Returns all dates (yyyy-MM-dd) on which [habitId] was completed,
  /// within the range [fromDate]..[toDate] inclusive.
  Future<Set<String>> getCompletedDatesForHabit(
      int habitId, String fromDate, String toDate) async {
    final db = await database;
    final rows = await db.query(
      'habit_logs',
      columns: ['date'],
      where: 'habit_id = ? AND date >= ? AND date <= ?',
      whereArgs: [habitId, fromDate, toDate],
    );
    return rows.map((r) => r['date'] as String).toSet();
  }

  /// Returns the set of habit IDs that are completed on [date].
  Future<Set<int>> completedHabitIds(String date) async {
    final db = await database;
    final rows = await db.query(
      'habit_logs',
      columns: ['habit_id'],
      where: 'date = ?',
      whereArgs: [date],
    );
    return rows.map((r) => r['habit_id'] as int).toSet();
  }

  /// Earned points minus spent points.
  Future<int> getPointBalance() async {
    final earned = await getTotalPoints();
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(points_spent), 0) AS total FROM reward_logs',
    );
    final spent = (rows.first['total'] as num).toInt();
    return earned - spent;
  }

  // ── Rewards ───────────────────────────────────────────────────────────────

  Future<int> insertReward(Reward reward) async {
    final db = await database;
    return db.insert('rewards', reward.toMap()..remove('id'));
  }

  Future<List<Reward>> getAllRewards() async {
    final db = await database;
    final rows = await db.query('rewards', orderBy: 'created_at DESC');
    return rows.map(Reward.fromMap).toList();
  }

  Future<void> updateReward(Reward reward) async {
    final db = await database;
    await db.update(
      'rewards',
      {
        'name': reward.name,
        'icon': reward.icon,
        'cost': reward.cost,
        'is_one_time': reward.isOneTime ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [reward.id],
    );
  }

  Future<int> deleteReward(int id) async {
    final db = await database;
    return db.delete('rewards', where: 'id = ?', whereArgs: [id]);
  }

  /// Redeems a reward: logs the redemption and returns the new balance.
  /// Throws if balance is insufficient.
  Future<int> redeemReward(Reward reward) async {
    final balance = await getPointBalance();
    if (balance < reward.cost) {
      throw Exception('Nicht genug Punkte');
    }
    final db = await database;
    await db.insert('reward_logs', {
      'reward_id': reward.id,
      'reward_name': reward.name,
      'icon': reward.icon,
      'points_spent': reward.cost,
      'redeemed_at': DateTime.now().toIso8601String(),
    });
    return balance - reward.cost;
  }

  Future<Set<int>> getRedeemedRewardIds() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT DISTINCT reward_id FROM reward_logs',
    );
    return rows.map((r) => r['reward_id'] as int).toSet();
  }

  Future<List<RewardLog>> getRewardLogs() async {
    final db = await database;
    final rows = await db.query('reward_logs', orderBy: 'redeemed_at DESC');
    return rows.map(RewardLog.fromMap).toList();
  }

  Future<List<RewardLog>> getRewardLogsForReward(int rewardId) async {
    final db = await database;
    final rows = await db.query(
      'reward_logs',
      where: 'reward_id = ?',
      whereArgs: [rewardId],
      orderBy: 'redeemed_at DESC',
    );
    return rows.map(RewardLog.fromMap).toList();
  }

  Future<void> deleteRewardLog(int id) async {
    final db = await database;
    await db.delete('reward_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ── Generic helpers ───────────────────────────────────────────────────────

  Future<int> insert(String table, Map<String, dynamic> values) async {
    final db = await database;
    return db.insert(table, values, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    List<String>? columns,
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    final db = await database;
    return db.query(table,
        columns: columns,
        where: where,
        whereArgs: whereArgs,
        orderBy: orderBy,
        limit: limit);
  }

  Future<int> update(
    String table,
    Map<String, dynamic> values, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return db.update(table, values, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    return db.delete(table, where: where, whereArgs: whereArgs);
  }

  Future<List<Map<String, dynamic>>> rawQuery(String sql, [List<dynamic>? args]) async {
    final db = await database;
    return db.rawQuery(sql, args);
  }

  Future<void> execute(String sql, [List<dynamic>? args]) async {
    final db = await database;
    await db.execute(sql, args);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
