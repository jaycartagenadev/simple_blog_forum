import 'package:flutter/foundation.dart';

import '../models/post_model.dart';
import '../services/post_service.dart';

/// Drives the public, paginated post listing (visible whether or not the
/// user is logged in).
class PostProvider extends ChangeNotifier {
  final PostService _service = PostService();
  static const int pageSize = 10;

  final List<PostModel> _posts = [];
  int _page = 0;
  bool _isLoadingInitial = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;

  List<PostModel> get posts => List.unmodifiable(_posts);
  bool get isLoadingInitial => _isLoadingInitial;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get errorMessage => _errorMessage;

  Future<void> loadInitial() async {
    _isLoadingInitial = true;
    _errorMessage = null;
    _page = 0;
    _hasMore = true;
    notifyListeners();
    try {
      final result =
          await _service.fetchPosts(page: 0, pageSize: pageSize);
      _posts
        ..clear()
        ..addAll(result);
      _hasMore = result.length == pageSize;
      _page = 1;
    } catch (e) {
      _errorMessage = 'Could not load posts. Pull down to retry.';
    } finally {
      _isLoadingInitial = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore || _isLoadingInitial) return;
    _isLoadingMore = true;
    notifyListeners();
    try {
      final result =
          await _service.fetchPosts(page: _page, pageSize: pageSize);
      _posts.addAll(result);
      _hasMore = result.length == pageSize;
      _page++;
    } catch (e) {
      _errorMessage = 'Could not load more posts.';
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  /// Called after a post is created/edited/deleted elsewhere so the list
  /// reflects the change next time it's visible.
  Future<void> refresh() => loadInitial();
}
