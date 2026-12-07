import 'package:firebase_auth/firebase_auth.dart';

import 'package:guares/Auth/models/habit_model.dart';
import 'package:guares/models/%20home_model.dart';
import 'package:guares/services/challenge_seed_service.dart';
import 'package:guares/services/firestore_service.dart';
import 'package:guares/views/repositories/challenge_repository.dart';
import 'package:guares/views/repositories/habit_repository.dart';

class HomeDashboardData {
  final HomeModel home;
  final List<HabitTodayModel> todayHabits;

  const HomeDashboardData({required this.home, required this.todayHabits});
}

class HomeRepository {
  final FirestoreService _firestoreService;
  final FirebaseAuth _auth;
  final ChallengeRepository _challengeRepository;
  final HabitRepository _habitRepository;

  HomeRepository({
    required FirestoreService firestoreService,
    FirebaseAuth? auth,
    required ChallengeRepository challengeRepository,
    required HabitRepository habitRepository,
  }) : _firestoreService = firestoreService,
       _auth = auth ?? FirebaseAuth.instance,
       _challengeRepository = challengeRepository,
       _habitRepository = habitRepository;

  Future<HomeDashboardData> getHomeData() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in.');
    }

    final userDoc = await _firestoreService.getDocument(
      collection: 'users',
      documentId: user.uid,
    );

    if (!userDoc.exists || userDoc.data() == null) {
      throw Exception('User data not found.');
    }

    try {
      await ChallengeSeedService.ensureOfficialChallenges();
    } catch (_) {
      // Seeding is best-effort so home still loads if rules block writes.
    }

    final joinedChallenges = await _challengeRepository.getJoinedChallenges();
    final todayHabits = await _habitRepository.getTodayHabits();
    final home = HomeModel.fromMap(userDoc.data()!);

    return HomeDashboardData(
      home: home.copyWith(joinedChallenges: joinedChallenges),
      todayHabits: todayHabits,
    );
  }
}
