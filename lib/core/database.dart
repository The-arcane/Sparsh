import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../metrics/metrics.dart';

class HapticEventLogItem {
  const HapticEventLogItem({
    this.id,
    required this.timestampIso,
    required this.sourceLabel,
    required this.category,
    required this.summary,
    required this.messageJson,
  });

  factory HapticEventLogItem.fromMap(Map<String, Object?> m) => HapticEventLogItem(
        id: (m['id'] as num?)?.toInt(),
        timestampIso: m['timestamp_iso'] as String,
        sourceLabel: m['source_label'] as String,
        category: m['category'] as String,
        summary: m['summary'] as String,
        messageJson: m['message_json'] as String,
      );

  final int? id;
  final String timestampIso;
  final String sourceLabel;
  final String category;
  final String summary;
  final String messageJson;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'timestamp_iso': timestampIso,
        'source_label': sourceLabel,
        'category': category,
        'summary': summary,
        'message_json': messageJson,
      };
}

class SavedBeacon {
  const SavedBeacon({
    this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.createdIso,
  });

  factory SavedBeacon.fromMap(Map<String, Object?> m) => SavedBeacon(
        id: (m['id'] as num?)?.toInt(),
        name: m['name'] as String,
        latitude: (m['latitude'] as num).toDouble(),
        longitude: (m['longitude'] as num).toDouble(),
        createdIso: m['created_iso'] as String,
      );

  final int? id;
  final String name;
  final double latitude;
  final double longitude;
  final String createdIso;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'created_iso': createdIso,
      };
}

class SparshDatabase {
  SparshDatabase({this.customPath});

  final String? customPath;
  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dbPath = customPath ?? p.join(await getDatabasesPath(), 'sparsh.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE trials (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_id TEXT NOT NULL,
            participant_id TEXT NOT NULL,
            block_type TEXT NOT NULL,
            device_model TEXT NOT NULL,
            hardware_tier TEXT NOT NULL,
            trial_index INTEGER NOT NULL,
            category TEXT NOT NULL,
            actual_direction TEXT NOT NULL,
            perceived_direction TEXT NOT NULL,
            actual_urgency TEXT NOT NULL,
            perceived_urgency TEXT NOT NULL,
            actual_distance TEXT NOT NULL,
            perceived_distance TEXT NOT NULL,
            response_time_ms INTEGER NOT NULL,
            timestamp_iso TEXT NOT NULL
          )
        ''');
        await db.execute(
            'CREATE INDEX idx_trials_participant ON trials(participant_id, block_type)');

        await db.execute('''
          CREATE TABLE haptic_events (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            timestamp_iso TEXT NOT NULL,
            source_label TEXT NOT NULL,
            category TEXT NOT NULL,
            summary TEXT NOT NULL,
            message_json TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE beacons (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            created_iso TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE lesson_progress (
            lesson_id TEXT PRIMARY KEY,
            completed_iso TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> insertTrial(TrialRecord trial) async {
    final db = await database;
    await db.insert('trials', trial.toMap());
  }

  Future<List<TrialRecord>> getTrials({String? participantId, String? blockType}) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];
    if (participantId != null) {
      whereParts.add('participant_id = ?');
      args.add(participantId);
    }
    if (blockType != null) {
      whereParts.add('block_type = ?');
      args.add(blockType);
    }
    final rows = await db.query(
      'trials',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'id ASC',
    );
    return rows.map(TrialRecord.fromMap).toList();
  }

  Future<void> insertHapticEvent(HapticEventLogItem item) async {
    final db = await database;
    await db.insert('haptic_events', item.toMap());
    // Retain latest 50 events for privacy & bounded storage
    await db.rawDelete('''
      DELETE FROM haptic_events WHERE id NOT IN (
        SELECT id FROM haptic_events ORDER BY id DESC LIMIT 50
      )
    ''');
  }

  Future<List<HapticEventLogItem>> getRecentEvents({int limit = 50}) async {
    final db = await database;
    final rows = await db.query('haptic_events', orderBy: 'id DESC', limit: limit);
    return rows.map(HapticEventLogItem.fromMap).toList();
  }

  Future<int> insertBeacon(SavedBeacon beacon) async {
    final db = await database;
    return db.insert('beacons', beacon.toMap());
  }

  Future<List<SavedBeacon>> getBeacons() async {
    final db = await database;
    final rows = await db.query('beacons', orderBy: 'id DESC');
    return rows.map(SavedBeacon.fromMap).toList();
  }

  Future<void> deleteBeacon(int id) async {
    final db = await database;
    await db.delete('beacons', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markLessonCompleted(String lessonId) async {
    final db = await database;
    await db.insert(
      'lesson_progress',
      {'lesson_id': lessonId, 'completed_iso': DateTime.now().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Set<String>> getCompletedLessons() async {
    final db = await database;
    final rows = await db.query('lesson_progress');
    return rows.map((r) => r['lesson_id'] as String).toSet();
  }

  Future<void> deleteAllData() async {
    final db = await database;
    await db.delete('trials');
    await db.delete('haptic_events');
    await db.delete('beacons');
    await db.delete('lesson_progress');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
