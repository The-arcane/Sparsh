import 'package:flutter_test/flutter_test.dart';
import 'package:sparsh/core/database.dart';
import 'package:sparsh/metrics/metrics.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('SQLite persists trials with participant isolation, events, beacons, lessons, and deletes all',
      () async {
    final db = SparshDatabase(customPath: inMemoryDatabasePath);

    await db.insertTrial(const TrialRecord(
      sessionId: 's1',
      participantId: 'P01',
      blockType: 'baseline',
      deviceModel: 'OnePlus',
      hardwareTier: 'rich',
      trialIndex: 0,
      category: 'navigation',
      actualDirection: 'left',
      perceivedDirection: 'left',
      actualUrgency: 'normal',
      perceivedUrgency: 'normal',
      actualDistance: 'near',
      perceivedDistance: 'near',
      responseTimeMs: 1420,
      timestampIso: '2026-12-05T14:00:00Z',
    ));
    await db.insertTrial(const TrialRecord(
      sessionId: 's2',
      participantId: 'P02',
      blockType: 'baseline',
      deviceModel: 'OnePlus',
      hardwareTier: 'rich',
      trialIndex: 0,
      category: 'navigation',
      actualDirection: 'right',
      perceivedDirection: 'left',
      actualUrgency: 'high',
      perceivedUrgency: 'high',
      actualDistance: 'mid',
      perceivedDistance: 'mid',
      responseTimeMs: 1850,
      timestampIso: '2026-12-05T14:20:00Z',
    ));

    final p01 = await db.getTrials(participantId: 'P01');
    final p02 = await db.getTrials(participantId: 'P02');
    expect(p01.length, 1);
    expect(p02.length, 1);
    expect(p01.first.isExactMatch, isTrue);
    expect(p02.first.isExactMatch, isFalse);

    await db.insertHapticEvent(const HapticEventLogItem(
      timestampIso: '2026-12-05T15:00:00Z',
      sourceLabel: 'WhatsApp',
      category: 'notification',
      summary: 'Notify: Message · Favourite · High',
      messageJson: '{}',
    ));
    expect((await db.getRecentEvents()).length, 1);

    final beaconId = await db.insertBeacon(const SavedBeacon(
      name: 'Main Gate',
      latitude: 28.6139,
      longitude: 77.2090,
      createdIso: '2026-12-05T16:00:00Z',
    ));
    expect((await db.getBeacons()).length, 1);
    await db.deleteBeacon(beaconId);
    expect((await db.getBeacons()).length, 0);

    await db.markLessonCompleted('nav_directions');
    expect((await db.getCompletedLessons()).contains('nav_directions'), isTrue);

    await db.deleteAllData();
    expect((await db.getTrials()).length, 0);
    expect((await db.getRecentEvents()).length, 0);
    expect((await db.getCompletedLessons()).length, 0);

    await db.close();
  });
}
