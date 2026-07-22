import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/comment_model.dart';
import 'storage_service.dart';

class CommentService {
  final SupabaseClient _client = Supabase.instance.client;
  final StorageService _storage = StorageService();

  static const String _selectWithRelations =
      '*, profiles(name, avatar_url), comment_images(id, image_url, position)';

  Future<List<CommentModel>> fetchComments(String postId) async {
    final response = await _client
        .from('comments')
        .select(_selectWithRelations)
        .eq('post_id', postId)
        .order('created_at', ascending: true)
        .order('position', referencedTable: 'comment_images', ascending: true);

    return (response as List)
        .map((e) => CommentModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> createComment({
    required String userId,
    required String postId,
    required String content,
    required List<XFile> images,
  }) async {
    final inserted = await _client
        .from('comments')
        .insert({'user_id': userId, 'post_id': postId, 'content': content})
        .select('id')
        .single();

    final commentId = inserted['id'] as String;

    await _uploadAndLinkImages(
      userId: userId,
      commentId: commentId,
      images: images,
      startPosition: 0,
    );

    return commentId;
  }

  Future<void> updateComment({
    required String userId,
    required String commentId,
    required String content,
    required List<String> deletedImageUrls,
    required List<XFile> newImages,
    required int existingImageCount,
  }) async {
    await _client
        .from('comments')
        .update({'content': content}).eq('id', commentId);

    if (deletedImageUrls.isNotEmpty) {
      await _storage.deleteMany(
        bucket: SupabaseConfig.commentImagesBucket,
        publicUrls: deletedImageUrls,
      );
      await _client
          .from('comment_images')
          .delete()
          .inFilter('image_url', deletedImageUrls);
    }

    await _uploadAndLinkImages(
      userId: userId,
      commentId: commentId,
      images: newImages,
      startPosition: existingImageCount,
    );
  }

  Future<void> deleteComment({
    required String commentId,
    required List<String> imageUrls,
  }) async {
    if (imageUrls.isNotEmpty) {
      await _storage.deleteMany(
        bucket: SupabaseConfig.commentImagesBucket,
        publicUrls: imageUrls,
      );
    }
    await _client.from('comments').delete().eq('id', commentId);
  }

  Future<void> _uploadAndLinkImages({
    required String userId,
    required String commentId,
    required List<XFile> images,
    required int startPosition,
  }) async {
    for (var i = 0; i < images.length; i++) {
      final url = await _storage.uploadImage(
        bucket: SupabaseConfig.commentImagesBucket,
        folderPath: '$userId/$commentId',
        file: images[i],
      );
      await _client.from('comment_images').insert({
        'comment_id': commentId,
        'image_url': url,
        'position': startPosition + i,
      });
    }
  }
}
