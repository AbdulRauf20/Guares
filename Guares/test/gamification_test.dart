import 'package:flutter_test/flutter_test.dart';
import 'package:guares/core/app_date.dart';
import 'package:guares/core/gamification.dart';

void main() {
  group('Gamification', () {
    test('calculates consecutive streaks for daily habits', () {
      final start = DateTime(2026, 1, 1);
      final today = DateTime(2026, 1, 7);
      final keys = <String>{
        for (var day = 1; day <= 7; day++) AppDate.key(DateTime(2026, 1, day)),
      };

      final result = Gamification.calculateStreaks(
        schedule: const HabitSchedule(frequency: HabitFrequency.daily),
        completionKeys: keys,
        today: today,
        startDate: start,
      );

      expect(result.current, 7);
      expect(result.longest, 7);
    });

    test('skips non-scheduled days for weekday streaks', () {
      final start = DateTime(2026, 1, 2);
      final today = DateTime(2026, 1, 12);
      final keys = <String>{
        '2026-01-02',
        '2026-01-05',
        '2026-01-06',
        '2026-01-07',
        '2026-01-08',
        '2026-01-09',
        '2026-01-12',
      };

      final result = Gamification.calculateStreaks(
        schedule: const HabitSchedule(frequency: HabitFrequency.weekdays),
        completionKeys: keys,
        today: today,
        startDate: start,
      );

      expect(result.current, 7);
      expect(result.longest, 7);
    });

    test('resets streak after a missed scheduled day', () {
      final start = DateTime(2026, 1, 1);
      final today = DateTime(2026, 1, 5);

      final result = Gamification.calculateStreaks(
        schedule: const HabitSchedule(frequency: HabitFrequency.daily),
        completionKeys: const {'2026-01-01', '2026-01-03', '2026-01-05'},
        today: today,
        startDate: start,
      );

      expect(result.current, 1);
      expect(result.longest, 1);
    });

    test('awards first-step and dedication badges from real totals', () {
      final badges = Gamification.newlyEarnedBadges(
        ownedBadgeIds: const [],
        totalCompletions: 30,
        bestCurrentStreak: 7,
        earnedComeback: true,
      );

      expect(badges, contains('first_step'));
      expect(badges, contains('consistency'));
      expect(badges, contains('dedicated'));
      expect(badges, contains('comeback'));
    });

    test('levels increase every 100 XP', () {
      expect(Gamification.levelForXp(0), 1);
      expect(Gamification.levelForXp(99), 1);
      expect(Gamification.levelForXp(100), 2);
      expect(Gamification.levelForXp(250), 3);
    });
  });
}
