import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:guares/core/user_fields.dart';

class UserModel {
  final String uid;
  final String fullName;
  final String username;
  final String email;
  final String profileImage;
  final String? gender;
  final DateTime? birthDate;
  final bool profileCompleted;
  final int streak;
  final int xp;
  final int level;
  final int coins;
  final int totalHabits;
  final Timestamp createdAt;
  final String goal;
  final String bio;

  UserModel({
    required this.bio,
    required this.uid,
    required this.fullName,
    required this.username,
    required this.email,
    required this.profileImage,
    this.gender,
    this.birthDate,
    required this.profileCompleted,
    required this.streak,
    required this.xp,
    required this.level,
    required this.coins,
    required this.totalHabits,
    required this.createdAt,
    required this.goal,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'name': fullName,
      'username': username,
      'usernameLower': username.toLowerCase(),
      'email': email,
      'profileImage': profileImage,
      'profileImageUrl': profileImage,
      'gender': gender,
      'birthDate': birthDate,
      'profileCompleted': profileCompleted,
      'streak': streak,
      'currentStreak': streak,
      'longestStreak': streak,
      'xp': xp,
      'totalXP': xp,
      'level': level,
      'badge': 'Beginner',
      'coins': coins,
      'totalHabits': totalHabits,
      'completedTasks': 0,
      'completedChallenges': 0,
      'ownedBadgeIds': const <String>[],
      'createdAt': createdAt,
      'goal': goal,
      'bio': bio,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    DateTime? birth;
    if (map['birthDate'] is Timestamp) {
      birth = (map['birthDate'] as Timestamp).toDate();
    }

    Timestamp createdAt = Timestamp.now();
    if (map['createdAt'] is Timestamp) {
      createdAt = map['createdAt'] as Timestamp;
    }

    final fullName = (map['fullName'] ?? map['name'] ?? '') as String;
    final image = (map['profileImage'] ?? map['profileImageUrl'] ?? '') as String;
    final xp = asInt(map['xp'] ?? map['totalXP']);
    final streak = asInt(map['streak'] ?? map['currentStreak']);

    return UserModel(
      bio: map['bio'] ?? "",
      uid: map['uid'] ?? "",
      fullName: fullName,
      username: map['username'] ?? "",
      email: map['email'] ?? "",
      profileImage: image,
      gender: map['gender'],
      birthDate: birth,
      profileCompleted: map['profileCompleted'] ?? false,
      streak: streak,
      xp: xp,
      level: map['level'] ?? 1,
      coins: map['coins'] ?? 0,
      totalHabits: map['totalHabits'] ?? 0,
      createdAt: createdAt,
      goal: map['goal'] ?? "",
    );
  }
}
