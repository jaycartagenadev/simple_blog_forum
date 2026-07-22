import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/comment_model.dart';
import '../models/post_model.dart';
import '../services/comment_service.dart';
import '../services/post_service.dart';

/// Created fresh for each PostDetailScreen instance (see AppRouter), so
/// state naturally resets when the user navigates to a different post.
class PostDetailProvider extends ChangeNotifier {
  final String postId;
  final PostService _postService = PostService();
  final CommentService _commentService = CommentService();

  PostDetailProvider(this.postId);

  PostModel? _post;
  List<CommentModel> _comments = [];
  bool _isLoading = false;
  bool _isSubmittingComment = false;
  String? _errorMessage;

  PostModel? get post => _post;
  List<CommentModel> get comments => List.unmodifiable(_comments);
  bool get isLoading => _isLoading;
  bool get isSubmittingComment => _isSubmittingComment;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _postService.fetchPostById(postId),
        _commentService.fetchComments(postId),
      ]);
      _post = results[0] as PostModel;
      _comments = results[1] as List<CommentModel>;
    } catch (e) {
      _errorMessage = 'Could not load this post.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addComment({
    required String userId,
    required String content,
    required List<XFile> images,
  }) async {
    _isSubmittingComment = true;
    notifyListeners();
    try {
      await _commentService.createComment(
        userId: userId,
        postId: postId,
        content: content,
        images: images,
      );
      _comments = await _commentService.fetchComments(postId);
      return true;
    } catch (e) {
      _errorMessage = 'Could not post your comment.';
      return false;
    } finally {
      _isSubmittingComment = false;
      notifyListeners();
    }
  }

  Future<bool> editComment({
    required String userId,
    required String commentId,
    required String content,
    required List<String> deletedImageUrls,
    required List<XFile> newImages,
    required int existingImageCount,
  }) async {
    try {
      await _commentService.updateComment(
        userId: userId,
        commentId: commentId,
        content: content,
        deletedImageUrls: deletedImageUrls,
        newImages: newImages,
        existingImageCount: existingImageCount,
      );
      _comments = await _commentService.fetchComments(postId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not update your comment.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteComment(CommentModel comment) async {
    try {
      await _commentService.deleteComment(
        commentId: comment.id,
        imageUrls: comment.imageUrls,
      );
      _comments.removeWhere((c) => c.id == comment.id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not delete your comment.';
      notifyListeners();
      return false;
    }
  }
}
