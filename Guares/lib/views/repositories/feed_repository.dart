import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:guares/core/user_fields.dart';
import 'package:guares/models/post_model.dart';
import 'package:guares/services/firestore_service.dart';
import 'package:guares/views/repositories/friends_repository.dart';

class FeedPostView {
  final PostModel post;
  final String authorName;
  final String authorUsername;
  final String authorImage;

  const FeedPostView({
    required this.post,
    required this.authorName,
    required this.authorUsername,
    required this.authorImage,
  });
}

class FeedRepository {
  final FirestoreService _firestoreService;
  final FriendsRepository _friendsRepository;
  final FirebaseAuth _auth;

  FeedRepository({
    required FirestoreService firestoreService,
    required FriendsRepository friendsRepository,
    FirebaseAuth? auth,
  }) : _firestoreService = firestoreService,
       _friendsRepository = friendsRepository,
       _auth = auth ?? FirebaseAuth.instance;

  String _requireUserId() {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not logged in.');
    }
    return user.uid;
  }

  Future<void> createAchievementPost({
    required String caption,
    String? habitId,
    String visibility = 'friends',
  }) async {
    final uid = _requireUserId();
    final userDoc = await _firestoreService.getDocument(
      collection: 'users',
      documentId: uid,
    );
    final data = userDoc.data() ?? {};

    final postRef = _firestoreService.firestore.collection('posts').doc();
    final post = PostModel(
      id: postRef.id,
      authorId: uid,
      caption: caption.trim(),
      imageUrls: const [],
      visibility: visibility,
      type: 'achievement',
      likesCount: 0,
      commentsCount: 0,
      sharesCount: 0,
      isEdited: false,
      isArchived: false,
      createdAt: Timestamp.now(),
    );

    await postRef.set({
      ...post.toMap(),
      'habitId': habitId,
      'authorName': firstNonEmpty([data['fullName'], data['name']], 'Guares user'),
      'authorUsername': data['username'] ?? '',
      'authorImage': firstNonEmpty([
        data['profileImage'],
        data['profileImageUrl'],
      ]),
    });
  }

  Future<List<FeedPostView>> getFriendsFeed() async {
    final uid = _requireUserId();
    final friendIds = await _friendsRepository.friendIds();
    final authors = {...friendIds, uid}.toList();

    final posts = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (var i = 0; i < authors.length; i += 10) {
      final chunk = authors.sublist(i, i + 10 > authors.length ? authors.length : i + 10);
      final snapshot = await _firestoreService.firestore
          .collection('posts')
          .where('authorId', whereIn: chunk)
          .where('isArchived', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .limit(40)
          .get();
      posts.addAll(snapshot.docs);
    }

    posts.sort((a, b) {
      final aTime = a.data()['createdAt'];
      final bTime = b.data()['createdAt'];
      final aDate = aTime is Timestamp ? aTime.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = bTime is Timestamp ? bTime.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    return posts.take(50).map((doc) {
      final data = doc.data();
      return FeedPostView(
        post: PostModel.fromMap({...data, 'id': doc.id}),
        authorName: firstNonEmpty([data['authorName']], 'Guares user'),
        authorUsername: data['authorUsername'] ?? '',
        authorImage: data['authorImage'] ?? '',
      );
    }).toList();
  }
}
