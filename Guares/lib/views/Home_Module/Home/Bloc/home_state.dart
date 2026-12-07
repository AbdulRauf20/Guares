import 'package:equatable/equatable.dart';
import 'package:guares/Auth/models/habit_model.dart';
import 'package:guares/models/%20home_model.dart';
import 'package:guares/models/challenge_preview_model.dart';

abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {
  const HomeInitial();
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

class HomeLoaded extends HomeState {
  final HomeModel home;
  final List<ChallengePreviewModel> challenges;
  final List<HabitTodayModel> todayHabits;
  final String? feedback;

  const HomeLoaded({
    required this.home,
    required this.challenges,
    this.todayHabits = const [],
    this.feedback,
  });

  int get completedTodayCount =>
      todayHabits.where((habit) => habit.isCompletedToday).length;

  int get scheduledTodayCount => todayHabits.length;

  double get todayPercent => scheduledTodayCount == 0
      ? 0
      : completedTodayCount / scheduledTodayCount;

  HomeLoaded copyWith({
    HomeModel? home,
    List<ChallengePreviewModel>? challenges,
    List<HabitTodayModel>? todayHabits,
    String? feedback,
  }) {
    return HomeLoaded(
      home: home ?? this.home,
      challenges: challenges ?? this.challenges,
      todayHabits: todayHabits ?? this.todayHabits,
      feedback: feedback,
    );
  }

  @override
  List<Object?> get props => [home, challenges, todayHabits, feedback];
}

class HomeError extends HomeState {
  final String message;

  const HomeError({required this.message});

  @override
  List<Object?> get props => [message];
}
