import 'package:equatable/equatable.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

class LoadHomeData extends HomeEvent {
  const LoadHomeData();
}

class RefreshHome extends HomeEvent {
  const RefreshHome();
}

class CompleteHabit extends HomeEvent {
  final String habitId;

  const CompleteHabit({required this.habitId});

  @override
  List<Object?> get props => [habitId];
}

class CompleteHomeChallengeTask extends HomeEvent {
  final String challengeId;
  final String taskId;

  const CompleteHomeChallengeTask({
    required this.challengeId,
    required this.taskId,
  });

  @override
  List<Object?> get props => [challengeId, taskId];
}

class ShareHabitAchievement extends HomeEvent {
  final String caption;
  final String habitId;

  const ShareHabitAchievement({required this.caption, required this.habitId});

  @override
  List<Object?> get props => [caption, habitId];
}
