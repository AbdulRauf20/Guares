import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:guares/core/user_fields.dart';
import 'package:guares/services/firestore_service.dart';

class FriendUser {
  final String uid;
  final String fullName;
  final String username;
  final String profileImage;
  final int xp;
  final int level;

  const FriendUser({
    required this.uid,
    required this.fullName,
    required this.username,
    required this.profileImage,
    required this.xp,
    required this.level,
  });

  factory FriendUser.fromMap(String uid, Map<String, dynamic> map) {
    return FriendUser(
      uid: uid,
      fullName: firstNonEmpty([map['fullName'], map['name']], 'Guares user'),
      username: map['username'] ?? '',
      profileImage: firstNonEmpty([
        map['profileImage'],
        map['profileImageUrl'],
      ]),
      xp: asInt(map['xp'] ?? map['totalXP']),
      level: asInt(map['level'], 1),
    );
  }
}

class FriendRequestItem {
  final String fromUid;
  final FriendUser fromUser;
  final DateTime createdAt;

  const FriendRequestItem({
    required this.fromUid,
    required this.fromUser,
    required this.createdAt,
  });
}

class FriendsRepository {
  final FirestoreService _firestoreService;
  final FirebaseAuth _auth;

  FriendsRepository({
    required FirestoreService firestoreService,
    FirebaseAuth? auth,
  }) : _firestoreService = firestoreService,
       _auth = auth ?? FirebaseAuth.instance;

  String _requireUserId() {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not logged in.');
    }
    return user.uid;
  }

  Future<FriendUser> _userFromId(String uid) async {
    final doc = await _firestoreService.getDocument(
      collection: 'users',
      documentId: uid,
    );
    return FriendUser.fromMap(uid, doc.data() ?? {});
  }

  Future<List<FriendUser>> searchUsers(String query) async {
    final uid = _requireUserId();
    final prefix = query.trim().toLowerCase();
    if (prefix.length < 2) {
      return const [];
    }

    final snapshot = await _firestoreService.firestore
        .collection('users')
        .where('usernameLower', isGreaterThanOrEqualTo: prefix)
        .where('usernameLower', isLessThan: '$prefix\uf8ff')
        .limit(20)
        .get();

    return snapshot.docs
        .where((doc) => doc.id != uid)
        .map((doc) => FriendUser.fromMap(doc.id, doc.data()))
        .toList();
  }

  Future<List<FriendUser>> getFriends() async {
    final uid = _requireUserId();
    final snapshot = await _firestoreService.getSubCollection(
      collection: 'users',
      documentId: uid,
      subCollection: 'friends',
    );

    final friends = <FriendUser>[];
    for (final doc in snapshot.docs) {
      friends.add(await _userFromId(doc.id));
    }
    return friends;
  }

  Future<List<FriendRequestItem>> getIncomingRequests() async {
    final uid = _requireUserId();
    final snapshot = await _firestoreService.firestore
        .collection('users')
        .doc(uid)
        .collection('friendRequests')
        .where('status', isEqualTo: 'pending')
        .get();

    final requests = <FriendRequestItem>[];
    for (final doc in snapshot.docs) {
      final fromUid = doc.data()['fromUid'] ?? doc.id;
      final createdAt = doc.data()['createdAt'];
      requests.add(
        FriendRequestItem(
          fromUid: fromUid,
          fromUser: await _userFromId(fromUid),
          createdAt: createdAt is Timestamp ? createdAt.toDate() : DateTime.now(),
        ),
      );
    }
    return requests;
  }

  Future<void> sendRequest(String targetUid) async {
    final uid = _requireUserId();
    if (targetUid == uid) {
      throw Exception('You cannot add yourself.');
    }

    final existingFriend = await _firestoreService.firestore
        .collection('users')
        .doc(uid)
        .collection('friends')
        .doc(targetUid)
        .get();
    if (existingFriend.exists) {
      throw Exception('You are already friends.');
    }

    await _firestoreService.firestore
        .collection('users')
        .doc(targetUid)
        .collection('friendRequests')
        .doc(uid)
        .set({
          'fromUid': uid,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> acceptRequest(String fromUid) async {
    final uid = _requireUserId();
    final batch = _firestoreService.batch();
    final me = _firestoreService.firestore.collection('users').doc(uid);
    final them = _firestoreService.firestore.collection('users').doc(fromUid);

    batch.set(me.collection('friends').doc(fromUid), {
      'uid': fromUid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(them.collection('friends').doc(uid), {
      'uid': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.delete(me.collection('friendRequests').doc(fromUid));
    await batch.commit();
  }

  Future<void> rejectRequest(String fromUid) async {
    final uid = _requireUserId();
    await _firestoreService.firestore
        .collection('users')
        .doc(uid)
        .collection('friendRequests')
        .doc(fromUid)
        .delete();
  }

  Future<void> removeFriend(String friendUid) async {
    final uid = _requireUserId();
    final batch = _firestoreService.batch();
    batch.delete(
      _firestoreService.firestore
          .collection('users')
          .doc(uid)
          .collection('friends')
          .doc(friendUid),
    );
    batch.delete(
      _firestoreService.firestore
          .collection('users')
          .doc(friendUid)
          .collection('friends')
          .doc(uid),
    );
    await batch.commit();
  }

  Future<Set<String>> friendIds() async {
    final friends = await getFriends();
    return friends.map((friend) => friend.uid).toSet();
  }
}
