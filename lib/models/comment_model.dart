class CommentImage {
  final String id;
  final String imageUrl;
  final int position;

  const CommentImage({
    required this.id,
    required this.imageUrl,
    required this.position,
  });

  factory CommentImage.fromMap(Map<String, dynamic> map) {
    return CommentImage(
      id: map['id'] as String,
      imageUrl: map['image_url'] as String,
      position: (map['position'] as int?) ?? 0,
    );
  }
}

class CommentModel {
  final String id;
  final String postId;
  final String userId;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<CommentImage> images;
  final String authorName;
  final String? authorAvatarUrl;

  const CommentModel({
    required this.id,
    required this.postId,
    required this.userId,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    required this.images,
    required this.authorName,
    this.authorAvatarUrl,
  });

  List<String> get imageUrls => images.map((e) => e.imageUrl).toList();

  factory CommentModel.fromMap(Map<String, dynamic> map) {
    final profile = map['profiles'] as Map<String, dynamic>?;

    final imagesRaw = (map['comment_images'] as List<dynamic>?) ?? [];
    final images = imagesRaw
        .map((e) => CommentImage.fromMap(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    return CommentModel(
      id: map['id'] as String,
      postId: map['post_id'] as String,
      userId: map['user_id'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      images: images,
      authorName: (profile?['name'] as String?) ?? 'Unknown',
      authorAvatarUrl: profile?['avatar_url'] as String?,
    );
  }
}
