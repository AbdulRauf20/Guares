import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:guares/services/firestore_service.dart';

class ChallengeSeedService {
  ChallengeSeedService._();

  static Future<void> ensureOfficialChallenges() async {
    final firestore = FirestoreService.instance.firestore;

    const seeds = [
      {
        'id': 'official_reading_7',
        'title': '7-Day Reading Challenge',
        'description':
            'Read for at least 20 minutes every day for one week.',
        'category': 'Reading',
        'durationDays': 7,
        'rewardXP': 70,
        'tasks': ['Read for 20 minutes', 'Note one takeaway'],
      },
      {
        'id': 'official_fitness_7',
        'title': '7-Day Fitness Challenge',
        'description':
            'Move your body every day for a week, even if the session is short.',
        'category': 'Fitness',
        'durationDays': 7,
        'rewardXP': 70,
        'tasks': ['Complete a workout', 'Drink water after training'],
      },
      {
        'id': 'official_consistency_30',
        'title': '30-Day Consistency Challenge',
        'description':
            'Complete at least one personal habit every day for 30 days.',
        'category': 'Productivity',
        'durationDays': 30,
        'rewardXP': 300,
        'tasks': ['Complete one habit today'],
      },
    ];

    for (final seed in seeds) {
      final id = seed['id'] as String;
      final ref = firestore.collection('challenges').doc(id);
      final existing = await ref.get();
      if (existing.exists) {
        continue;
      }

      final tasks = (seed['tasks'] as List<String>);
      await ref.set({
        'id': id,
        'title': seed['title'],
        'description': seed['description'],
        'imageUrl': '',
        'creatorId': 'official',
        'creatorName': 'Guares',
        'creatorUsername': 'guares',
        'creatorProfileImageUrl': '',
        'category': seed['category'],
        'difficulty': 'Easy',
        'visibility': 'Public',
        'durationDays': seed['durationDays'],
        'rewardXP': seed['rewardXP'],
        'rewardCoins': 0,
        'participantsCount': 0,
        'maxParticipants': 0,
        'rules': const ['Complete every daily task', 'No fabricated progress'],
        'tasks': [
          for (var i = 0; i < tasks.length; i++)
            {
              'id': '${id}_task_$i',
              'title': tasks[i],
              'description': '',
              'displayOrder': i,
              'xpReward': 10,
              'isRequired': true,
              'estimatedMinutes': 20,
              'isArchived': false,
              'createdAt': Timestamp.now(),
            },
        ],
        'createdAt': FieldValue.serverTimestamp(),
        'isArchived': false,
        'isOfficial': true,
      });

      for (var i = 0; i < tasks.length; i++) {
        await ref.collection('tasks').doc('${id}_task_$i').set({
          'id': '${id}_task_$i',
          'title': tasks[i],
          'description': '',
          'displayOrder': i,
          'xpReward': 10,
          'isRequired': true,
          'estimatedMinutes': 20,
          'isArchived': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }
  }
}
