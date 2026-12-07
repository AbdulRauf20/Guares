import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:guares/Auth/models/habit_model.dart';
import 'package:guares/core/app_date.dart';
import 'package:guares/core/gamification.dart';
import 'package:guares/core/user_fields.dart';
import 'package:guares/services/firestore_service.dart';

class HabitCompletionResult {
  final HabitModel habit;
  final bool completed;
  final int xpAwarded;
  final List<String> newBadgeIds;
  final bool wasComeback;

  const HabitCompletionResult({
    required this.habit,
    required this.completed,
    required this.xpAwarded,
    required this.newBadgeIds,
    required this.wasComeback,
  });
}

class HabitRepository {
  final FirestoreService _firestoreService;
  final FirebaseAuth _auth;

  HabitRepository({
    required FirestoreService firestoreService,
    FirebaseAuth? auth,
  }) : _firestoreService = firestoreService,
       _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _habits(String uid) {
    return _firestoreService.firestore
        .collection('users')
        .doc(uid)
        .collection('habits');
  }

  CollectionReference<Map<String, dynamic>> _completions(String uid) {
    return _firestoreService.firestore
        .collection('users')
        .doc(uid)
        .collection('habitCompletions');
  }

  String _requireUserId() {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not logged in.');
    }
    return user.uid;
  }

  Future<List<HabitModel>> getHabits({bool includeArchived = false}) async {
    final uid = _requireUserId();
    final snapshot = await _habits(uid).get();

    final habits = snapshot.docs
        .map((doc) => HabitModel.fromMap(doc.id, doc.data()))
        .where((habit) => includeArchived || !habit.isArchived)
        .toList();

    habits.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return habits;
  }

  Future<List<HabitTodayModel>> getTodayHabits({DateTime? now}) async {
    final uid = _requireUserId();
    final today = AppDate.dateOnly(now ?? DateTime.now());
    final habits = await getHabits();
    final scheduled = habits.where((habit) => habit.isScheduledOn(today)).toList();

    if (scheduled.isEmpty) {
      return const [];
    }

    final completions = await _completions(uid)
        .where('dateKey', isEqualTo: AppDate.key(today))
        .get();

    final completedIds = completions.docs
        .map((doc) => doc.data()['habitId'] as String? ?? '')
        .toSet();

    return scheduled
        .map(
          (habit) => HabitTodayModel(
            habit: habit,
            isScheduledToday: true,
            isCompletedToday: completedIds.contains(habit.id),
          ),
        )
        .toList();
  }

  Future<HabitModel> createHabit({
    required String name,
    String description = '',
    required String category,
    required String frequency,
    List<int> customWeekdays = const [],
    int dailyTarget = 1,
    required DateTime startDate,
  }) async {
    final uid = _requireUserId();
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw Exception('Enter a habit name.');
    }
    if (trimmed.length > 60) {
      throw Exception('Habit name must be 60 characters or fewer.');
    }
    if (dailyTarget < 1) {
      throw Exception('Daily target must be at least 1.');
    }

    final doc = _habits(uid).doc();
    final habit = HabitModel(
      id: doc.id,
      userId: uid,
      name: trimmed,
      description: description.trim(),
      category: category,
      frequency: frequency,
      customWeekdays: customWeekdays,
      dailyTarget: dailyTarget,
      startDate: AppDate.dateOnly(startDate),
      createdAt: DateTime.now(),
    );

    await doc.set(habit.toMap());

    await _firestoreService.firestore.collection('users').doc(uid).set({
      'totalHabits': FieldValue.increment(1),
    }, SetOptions(merge: true));

    return habit;
  }

  Future<void> updateHabit(HabitModel habit) async {
    final uid = _requireUserId();
    if (habit.name.trim().isEmpty) {
      throw Exception('Enter a habit name.');
    }

    await _habits(uid).doc(habit.id).update({
      ...habit.copyWith(name: habit.name.trim(), updatedAt: DateTime.now()).toMap(),
    });
  }

  Future<void> archiveHabit(String habitId, {bool archived = true}) async {
    final uid = _requireUserId();
    await _habits(uid).doc(habitId).update({
      'isArchived': archived,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteHabit(String habitId) async {
    final uid = _requireUserId();
    final completions = await _completions(uid)
        .where('habitId', isEqualTo: habitId)
        .get();

    final batch = _firestoreService.batch();
    for (final doc in completions.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_habits(uid).doc(habitId));
    await batch.commit();
  }

  Future<Set<String>> getCompletionKeys(String habitId) async {
    final uid = _requireUserId();
    final snapshot = await _completions(uid)
        .where('habitId', isEqualTo: habitId)
        .get();

    return snapshot.docs
        .map((doc) => doc.data()['dateKey'] as String? ?? '')
        .where((key) => key.isNotEmpty)
        .toSet();
  }

  Future<HabitCompletionResult> toggleTodayCompletion({
    required String habitId,
    DateTime? now,
  }) async {
    final uid = _requireUserId();
    final today = AppDate.dateOnly(now ?? DateTime.now());
    final dateKey = AppDate.key(today);
    final completionId = Gamification.completionDocumentId(
      habitId: habitId,
      date: today,
    );

    final userRef = _firestoreService.firestore.collection('users').doc(uid);
    final habitRef = _habits(uid).doc(habitId);
    final completionRef = _completions(uid).doc(completionId);
    final activityRef = userRef.collection('activity').doc(dateKey);

    return _firestoreService.firestore.runTransaction((transaction) async {
      final habitSnap = await transaction.get(habitRef);
      if (!habitSnap.exists || habitSnap.data() == null) {
        throw Exception('Habit not found.');
      }

      final habit = HabitModel.fromMap(habitSnap.id, habitSnap.data()!);
      if (habit.isArchived) {
        throw Exception('This habit is archived.');
      }
      if (!habit.isScheduledOn(today)) {
        throw Exception('This habit is not scheduled today.');
      }

      final completionSnap = await transaction.get(completionRef);
      final userSnap = await transaction.get(userRef);
      final userData = userSnap.data() ?? {};
      final activitySnap = await transaction.get(activityRef);

      final keys = habit.completionKeys.toSet();

      final currentlyComplete = completionSnap.exists;
      if (currentlyComplete) {
        keys.remove(dateKey);
      } else {
        keys.add(dateKey);
      }

      final streaks = Gamification.calculateStreaks(
        schedule: habit.schedule,
        completionKeys: keys,
        today: today,
        startDate: habit.startDate,
      );

      final xpDelta = currentlyComplete ? -habit.xpReward : habit.xpReward;
      final completionDelta = currentlyComplete ? -1 : 1;
      final nextTotalCompletions = (habit.totalCompletions + completionDelta)
          .clamp(0, 1 << 30);

      final currentXp = asInt(userData['xp'] ?? userData['totalXP']);
      final nextXp = (currentXp + xpDelta).clamp(0, 1 << 30);
      final nextLevel = Gamification.levelForXp(nextXp);

      final owned = List<String>.from(userData['ownedBadgeIds'] ?? const []);
      final wasComeback =
          !currentlyComplete &&
          Gamification.missedPreviousScheduledDay(
            schedule: habit.schedule,
            completionKeys: keys.difference({dateKey}),
            today: today,
            startDate: habit.startDate,
          ) &&
          habit.totalCompletions > 0;

      final userTotalCompletions =
          asInt(userData['completedTasks'] ?? userData['totalCompletions']) +
          completionDelta;

      final newBadges = currentlyComplete
          ? <String>[]
          : Gamification.newlyEarnedBadges(
              ownedBadgeIds: owned,
              totalCompletions: userTotalCompletions,
              bestCurrentStreak: streaks.current,
              earnedComeback: wasComeback,
            );

      if (currentlyComplete) {
        transaction.delete(completionRef);
      } else {
        transaction.set(completionRef, {
          'habitId': habitId,
          'dateKey': dateKey,
          'completedAt': FieldValue.serverTimestamp(),
          'xpAwarded': habit.xpReward,
          'userId': uid,
        });
      }

      transaction.update(habitRef, {
        'currentStreak': streaks.current,
        'longestStreak': streaks.longest,
        'totalCompletions': nextTotalCompletions,
        'completionKeys': keys.toList()..sort(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final activityCount = asInt(activitySnap.data()?['completedTasks']);
      final nextActivity = (activityCount + completionDelta).clamp(0, 1 << 30);
      transaction.set(activityRef, {
        'date': Timestamp.fromDate(today),
        'completedTasks': nextActivity,
      }, SetOptions(merge: true));

      final nextOwned = {...owned, ...newBadges}.toList();
      final bestUserStreak = [
        asInt(userData['currentStreak'] ?? userData['streak']),
        streaks.current,
      ].reduce((a, b) => a > b ? a : b);
      final longestUserStreak = [
        asInt(userData['longestStreak']),
        streaks.longest,
      ].reduce((a, b) => a > b ? a : b);

      transaction.set(userRef, {
        'xp': nextXp,
        'totalXP': nextXp,
        'level': nextLevel,
        'badge': Gamification.titleForLevel(nextLevel),
        'completedTasks': userTotalCompletions.clamp(0, 1 << 30),
        'currentStreak': bestUserStreak,
        'streak': bestUserStreak,
        'longestStreak': longestUserStreak,
        'ownedBadgeIds': nextOwned,
        if (newBadges.isNotEmpty) 'activeBadgeId': newBadges.last,
      }, SetOptions(merge: true));

      for (final badgeId in newBadges) {
        final definition = Gamification.badges.firstWhere(
          (badge) => badge.id == badgeId,
        );
        transaction.set(userRef.collection('badges').doc(badgeId), {
          'id': badgeId,
          'name': definition.name,
          'description': definition.description,
          'earnedAt': FieldValue.serverTimestamp(),
        });
      }

      return HabitCompletionResult(
        habit: habit.copyWith(
          currentStreak: streaks.current,
          longestStreak: streaks.longest,
          totalCompletions: nextTotalCompletions,
        ),
        completed: !currentlyComplete,
        xpAwarded: currentlyComplete ? 0 : habit.xpReward,
        newBadgeIds: newBadges,
        wasComeback: wasComeback,
      );
    });
  }
}
