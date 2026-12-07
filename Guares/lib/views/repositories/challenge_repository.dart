import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:guares/core/app_date.dart';
import 'package:guares/core/gamification.dart';
import 'package:guares/core/user_fields.dart';
import 'package:guares/models/challenge_model.dart';

import 'package:guares/models/challenge_preview_model.dart';
import 'package:guares/models/today_task_preview_model.dart';
import 'package:guares/services/firestore_service.dart';
import 'package:guares/views/repositories/profile_repository.dart';

class ChallengeRepository {
  final FirestoreService _firestoreService;
  final FirebaseAuth _auth;
  final ProfileRepository _profileRepository;

  ChallengeRepository({
    required FirestoreService firestoreService,
    FirebaseAuth? auth,
    ProfileRepository? profileRepository,
  }) : _firestoreService = firestoreService,
       _auth = auth ?? FirebaseAuth.instance,
       _profileRepository =
           profileRepository ??
           ProfileRepository(firestoreService: firestoreService, auth: auth);

  /// Loads all active challenges joined by the current user.
  Future<List<ChallengePreviewModel>> getJoinedChallenges() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in.');
    }

    final joinedSnapshot = await _firestoreService.getSubCollection(
      collection: 'users',
      documentId: user.uid,
      subCollection: 'joinedChallenges',
    );

    final List<ChallengePreviewModel> challenges = [];

    for (final joinedDoc in joinedSnapshot.docs) {
      final joinedData = joinedDoc.data();

      final challengeId = joinedData['challengeId'] ?? joinedDoc.id;

      final challengeDoc = await _firestoreService.getDocument(
        collection: 'challenges',
        documentId: challengeId,
      );

      if (!challengeDoc.exists || challengeDoc.data() == null) {
        continue;
      }

      final challengeData = challengeDoc.data()!;

      final tasks = await _getTodayTasks(
        challengeId: challengeId,
        joinedData: joinedData,
        today: DateTime.now(),
      );

      final totalDays = (challengeData['durationDays'] ?? 30) as int;

      final currentDay = (joinedData['currentDay'] ?? 0) as int;

      final progress = totalDays == 0 ? 0.0 : currentDay / totalDays;

      final startDate = _toDateTime(joinedData['startDate']);

      final isStarted = startDate != null && !startDate.isAfter(DateTime.now());

      final daysRemaining = isStarted
          ? (totalDays - currentDay).clamp(0, totalDays)
          : _calculateDaysUntil(startDate);

      challenges.add(
        ChallengePreviewModel(
          challengeId: challengeId,
          title: challengeData['title'] ?? '',
          description: challengeData['description'] ?? '',
          currentDay: currentDay,
          totalDays: totalDays,
          progress: progress.clamp(0.0, 1.0),
          streak: (joinedData['currentStreak'] ?? 0) as int,
          xpReward: (challengeData['rewardXP'] ?? 0) as int,
          isStarted: isStarted,
          daysRemaining: daysRemaining,
          todayTasks: tasks,
        ),
      );
    }

    return challenges;
  }

  /// Marks a specific task within a joined challenge as completed.
  Future<void> completeTask({
    required String challengeId,
    required String taskId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in.');
    }

    final today = AppDate.dateOnly(DateTime.now());
    final dateKey = AppDate.key(today);
    final joinedRef = _firestoreService.firestore
        .collection('users')
        .doc(user.uid)
        .collection('joinedChallenges')
        .doc(challengeId);
    final userRef = _firestoreService.firestore.collection('users').doc(user.uid);
    final challengeRef = _firestoreService.firestore
        .collection('challenges')
        .doc(challengeId);
    final taskSnapshot = await challengeRef.collection('tasks').get();
    final requiredTaskIds = taskSnapshot.docs
        .where((doc) => (doc.data()['isArchived'] ?? false) != true)
        .map((doc) => doc.id)
        .toList();

    await _firestoreService.firestore.runTransaction((transaction) async {
      final joinedSnap = await transaction.get(joinedRef);
      if (!joinedSnap.exists) {
        throw Exception('You have not joined this challenge.');
      }

      final challengeSnap = await transaction.get(challengeRef);
      final userSnap = await transaction.get(userRef);
      final joinedData = joinedSnap.data() ?? {};
      final challengeData = challengeSnap.data() ?? {};
      final userData = userSnap.data() ?? {};

      final dailyProgress = Map<String, dynamic>.from(
        joinedData['dailyProgress'] ?? {},
      );
      final todayProgress = Map<String, dynamic>.from(
        dailyProgress[dateKey] ?? {},
      );

      if (todayProgress[taskId] == true) {
        return;
      }

      todayProgress[taskId] = true;
      dailyProgress[dateKey] = todayProgress;

      final allDone =
          requiredTaskIds.isNotEmpty &&
          requiredTaskIds.every((id) => todayProgress[id] == true);

      var currentDay = asInt(joinedData['currentDay']);
      var currentStreak = asInt(joinedData['currentStreak']);
      final alreadyCompleted = joinedData['completed'] == true;
      var completed = alreadyCompleted;
      var newlyFinishedChallenge = false;
      final countedDays = Map<String, dynamic>.from(
        joinedData['countedDays'] ?? {},
      );
      var xpGain = 10;

      if (allDone && countedDays[dateKey] != true && !alreadyCompleted) {
        countedDays[dateKey] = true;
        currentDay += 1;
        final lastDate = joinedData['lastCompletionDateKey'] as String?;
        final yesterday = AppDate.key(today.subtract(const Duration(days: 1)));
        currentStreak = lastDate == yesterday ? currentStreak + 1 : 1;
        final duration = asInt(challengeData['durationDays'], 30);
        if (currentDay >= duration) {
          completed = true;
          newlyFinishedChallenge = true;
          xpGain += asInt(challengeData['rewardXP']);
        }
      }

      transaction.update(joinedRef, {
        'dailyProgress': dailyProgress,
        'todayTaskProgress': todayProgress,
        'currentDay': currentDay,
        'currentStreak': currentStreak,
        'countedDays': countedDays,
        'lastCompletionDateKey': allDone ? dateKey : joinedData['lastCompletionDateKey'],
        'completed': completed,
      });

      final nextXp = asInt(userData['xp'] ?? userData['totalXP']) + xpGain;
      transaction.set(userRef, {
        'xp': nextXp,
        'totalXP': nextXp,
        'level': Gamification.levelForXp(nextXp),
        'completedTasks': FieldValue.increment(1),
        if (newlyFinishedChallenge) 'completedChallenges': FieldValue.increment(1),
      }, SetOptions(merge: true));
    });

    await _profileRepository.recordActivity(date: DateTime.now());
  }

  Future<List<ChallengeModel>> getAvailableChallenges() async {
    final snapshot = await _firestoreService.getCollection(
      collection: 'challenges',
    );

    return snapshot.docs
        .map((doc) {
          final data = doc.data();

          return ChallengeModel.fromMap({...data, 'id': doc.id});
        })
        .where((challenge) => !challenge.isArchived)
        .toList();
  }

  Future<void> joinChallenge({required String challengeId}) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in.');
    }

    final challengeDoc = await _firestoreService.getDocument(
      collection: 'challenges',
      documentId: challengeId,
    );

    if (!challengeDoc.exists || challengeDoc.data() == null) {
      throw Exception('Challenge not found.');
    }

    // final challengeData = challengeDoc.data()!;

    final joinedChallengeRef = _firestoreService.firestore
        .collection('users')
        .doc(user.uid)
        .collection('joinedChallenges')
        .doc(challengeId);

    final alreadyJoined = await joinedChallengeRef.get();
    if (alreadyJoined.exists) {
      return;
    }

    await joinedChallengeRef.set({
      'challengeId': challengeId,
      'currentDay': 0,
      'currentStreak': 0,
      'todayTaskProgress': {},
      'dailyProgress': {},
      'countedDays': {},
      'completed': false,
      'startDate': FieldValue.serverTimestamp(),
      'joinedAt': FieldValue.serverTimestamp(),
    });

    await _firestoreService.incrementField(
      collection: 'challenges',
      documentId: challengeId,
      field: 'participantsCount',
    );
  }

  /// Loads today's task definitions and combines them with
  /// the user's completion state.
  Future<List<TodayTaskPreviewModel>> _getTodayTasks({
    required String challengeId,
    required Map<String, dynamic> joinedData,
    required DateTime today,
  }) async {
    final taskSnapshot = await _firestoreService.getSubCollection(
      collection: 'challenges',
      documentId: challengeId,
      subCollection: 'tasks',
    );

    final dateKey = AppDate.key(today);
    final dailyProgress = Map<String, dynamic>.from(
      joinedData['dailyProgress'] ?? {},
    );
    final completedTasks = Map<String, dynamic>.from(
      dailyProgress[dateKey] ?? joinedData['todayTaskProgress'] ?? {},
    );

    return taskSnapshot.docs.map((doc) {
      final data = doc.data();

      return TodayTaskPreviewModel(
        id: doc.id,
        title: data['title'] ?? '',
        isCompleted: completedTasks[doc.id] == true,
      );
    }).toList();
  }

  DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }

  int _calculateDaysUntil(DateTime? startDate) {
    if (startDate == null) {
      return 0;
    }

    final difference = startDate.difference(DateTime.now()).inDays;

    return difference < 0 ? 0 : difference;
  }

  Future<void> createChallenge({required ChallengeModel challenge}) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in.');
    }

    final challengeRef = FirebaseFirestore.instance
        .collection('challenges')
        .doc();

    await challengeRef.set({
      ...challenge.toMap(),
      'creatorId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    for (final task in challenge.tasks) {
      await challengeRef.collection('tasks').doc().set({
        ...task.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
