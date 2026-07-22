class PostImage {
  final String id;
  final String imageUrl;
  final int position;

  const PostImage({
    required this.id,
    required this.imageUrl,
    required this.position,
  });

  factory PostImage.fromMap(Map<String, dynamic> map) {
    return PostImage(
      id: map['id'] as String,
      imageUrl: map['image_url'] as String,
      position: (map['position'] as int?) ?? 0,
    );
  }
}

class PostModel {
  final String id;
  final String userId;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<PostImage> images;
  final String authorName;
  final String? authorAvatarUrl;
  final int commentCount;

  const PostModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    required this.images,
    required this.authorName,
    this.authorAvatarUrl,
    required this.commentCount,
  });

  List<String> get imageUrls => images.map((e) => e.imageUrl).toList();

  factory PostModel.fromMap(Map<String, dynamic> map) {
    final profile = map['profiles'] as Map<String, dynamic>?;

    final imagesRaw = (map['post_images'] as List<dynamic>?) ?? [];
    final images = imagesRaw
        .map((e) => PostImage.fromMap(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    // PostgREST returns an aggregate count as a list with one map: [{count: N}]
    int commentCount = 0;
    final commentsRaw = map['comments'];
    if (commentsRaw is List && commentsRaw.isNotEmpty) {
      final first = commentsRaw.first;
      if (first is Map && first['count'] != null) {
        commentCount = first['count'] as int;
      }
    }

    return PostModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      title: map['title'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      images: images,
      authorName: (profile?['name'] as String?) ?? 'Unknown',
      authorAvatarUrl: profile?['avatar_url'] as String?,
      commentCount: commentCount,
    );
  }
}
