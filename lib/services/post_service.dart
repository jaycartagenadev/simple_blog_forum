import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/post_model.dart';
import 'storage_service.dart';

class PostService {
  final SupabaseClient _client = Supabase.instance.client;
  final StorageService _storage = StorageService();

  static const String _selectWithRelations =
      '*, profiles(name, avatar_url), post_images(id, image_url, position), comments(count)';

  /// Paginated public post listing, newest first.
  Future<List<PostModel>> fetchPosts({
    required int page,
    int pageSize = 10,
  }) async {
    final from = page * pageSize;
    final to = from + pageSize - 1;

    final response = await _client
        .from('posts')
        .select(_selectWithRelations)
        .order('created_at', ascending: false)
        .order('position', referencedTable: 'post_images', ascending: true)
        .range(from, to);

    return (response as List)
        .map((e) => PostModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<PostModel> fetchPostById(String postId) async {
    final response = await _client
        .from('posts')
        .select(
            '*, profiles(name, avatar_url), post_images(id, image_url, position)')
        .eq('id', postId)
        .order('position', referencedTable: 'post_images', ascending: true)
        .single();

    return PostModel.fromMap(response);
  }

  /// Creates a post, uploads any picked images, and links them via
  /// post_images rows. Returns the new post id.
  Future<String> createPost({
    required String userId,
    required String title,
    required String content,
    required List<XFile> images,
  }) async {
    final inserted = await _client
        .from('posts')
        .insert({'user_id': userId, 'title': title, 'content': content})
        .select('id')
        .single();

    final postId = inserted['id'] as String;

    await _uploadAndLinkImages(
      userId: userId,
      postId: postId,
      images: images,
      startPosition: 0,
    );

    return postId;
  }

  /// Updates a post's text, deletes any removed images (from storage +
  /// DB), and uploads/links any newly added images.
  Future<void> updatePost({
    required String userId,
    required String postId,
    required String title,
    required String content,
    required List<String> deletedImageUrls,
    required List<XFile> newImages,
    required int existingImageCount,
  }) async {
    await _client.from('posts').update({
      'title': title,
      'content': content,
    }).eq('id', postId);

    if (deletedImageUrls.isNotEmpty) {
      await _storage.deleteMany(
        bucket: SupabaseConfig.postImagesBucket,
        publicUrls: deletedImageUrls,
      );
      await _client
          .from('post_images')
          .delete()
          .inFilter('image_url', deletedImageUrls);
    }

    await _uploadAndLinkImages(
      userId: userId,
      postId: postId,
      images: newImages,
      startPosition: existingImageCount,
    );
  }

  /// Deletes a post. Storage files are removed explicitly; the DB rows
  /// for post_images/comments/comment_images cascade automatically.
  Future<void> deletePost({
    required String postId,
    required List<String> imageUrls,
  }) async {
    if (imageUrls.isNotEmpty) {
      await _storage.deleteMany(
        bucket: SupabaseConfig.postImagesBucket,
        publicUrls: imageUrls,
      );
    }
    await _client.from('posts').delete().eq('id', postId);
  }

  Future<void> _uploadAndLinkImages({
    required String userId,
    required String postId,
    required List<XFile> images,
    required int startPosition,
  }) async {
    for (var i = 0; i < images.length; i++) {
      final url = await _storage.uploadImage(
        bucket: SupabaseConfig.postImagesBucket,
        folderPath: '$userId/$postId',
        file: images[i],
      );
      await _client.from('post_images').insert({
        'post_id': postId,
        'image_url': url,
        'position': startPosition + i,
      });
    }
  }
}
