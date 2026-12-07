import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:guares/views/repositories/challenge_repository.dart';
import 'package:guares/views/repositories/feed_repository.dart';
import 'package:guares/views/repositories/habit_repository.dart';
import 'package:guares/views/repositories/home_repository.dart';

import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final HomeRepository homeRepository;
  final ChallengeRepository challengeRepository;
  final HabitRepository habitRepository;
  final FeedRepository? feedRepository;

  HomeBloc({
    required this.homeRepository,
    required this.challengeRepository,
    required this.habitRepository,
    this.feedRepository,
  }) : super(const HomeInitial()) {
    on<LoadHomeData>(_onLoadHomeData);
    on<RefreshHome>(_onRefreshHome);
    on<CompleteHabit>(_onCompleteHabit);
    on<CompleteHomeChallengeTask>(_onCompleteChallengeTask);
    on<ShareHabitAchievement>(_onShareAchievement);
  }

  Future<void> _onLoadHomeData(
    LoadHomeData event,
    Emitter<HomeState> emit,
  ) async {
    emit(const HomeLoading());

    try {
      final dashboard = await homeRepository.getHomeData();
      emit(
        HomeLoaded(
          home: dashboard.home,
          challenges: dashboard.home.joinedChallenges,
          todayHabits: dashboard.todayHabits,
        ),
      );
    } catch (e) {
      emit(HomeError(message: e.toString()));
    }
  }

  Future<void> _onRefreshHome(
    RefreshHome event,
    Emitter<HomeState> emit,
  ) async {
    add(const LoadHomeData());
  }

  Future<void> _onCompleteHabit(
    CompleteHabit event,
    Emitter<HomeState> emit,
  ) async {
    try {
      final result = await habitRepository.toggleTodayCompletion(
        habitId: event.habitId,
      );
      final dashboard = await homeRepository.getHomeData();
      final badgeText = result.newBadgeIds.isEmpty
          ? ''
          : ' Badge unlocked: ${result.newBadgeIds.join(', ')}.';
      final message = result.completed
          ? 'Habit completed. +${result.xpAwarded} XP.$badgeText'
          : 'Completion undone.';

      emit(
        HomeLoaded(
          home: dashboard.home,
          challenges: dashboard.home.joinedChallenges,
          todayHabits: dashboard.todayHabits,
          feedback: message,
        ),
      );
    } catch (e) {
      emit(HomeError(message: e.toString()));
    }
  }

  Future<void> _onCompleteChallengeTask(
    CompleteHomeChallengeTask event,
    Emitter<HomeState> emit,
  ) async {
    try {
      await challengeRepository.completeTask(
        challengeId: event.challengeId,
        taskId: event.taskId,
      );
      add(const LoadHomeData());
    } catch (e) {
      emit(HomeError(message: e.toString()));
    }
  }

  Future<void> _onShareAchievement(
    ShareHabitAchievement event,
    Emitter<HomeState> emit,
  ) async {
    final feed = feedRepository;
    if (feed == null) {
      return;
    }

    try {
      await feed.createAchievementPost(
        caption: event.caption,
        habitId: event.habitId,
      );
      if (state is HomeLoaded) {
        emit(
          (state as HomeLoaded).copyWith(feedback: 'Shared to your friends feed.'),
        );
      }
    } catch (e) {
      emit(HomeError(message: e.toString()));
    }
  }
}
