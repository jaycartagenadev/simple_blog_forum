import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/post_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../services/post_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/editable_image_grid.dart';
import '../../widgets/state_views.dart';

class EditPostScreen extends StatefulWidget {
  final String postId;
  const EditPostScreen({super.key, required this.postId});

  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _postService = PostService();

  PostModel? _post;
  bool _isLoading = true;
  String? _loadError;
  bool _isSubmitting = false;

  List<String> _existingUrls = [];
  final List<String> _deletedUrls = [];
  final List<XFile> _newImages = [];
  int _originalImageCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final post = await _postService.fetchPostById(widget.postId);
      _post = post;
      _titleController.text = post.title;
      _contentController.text = post.content;
      _existingUrls = List.of(post.imageUrls);
      _originalImageCount = post.imageUrls.length;
    } catch (e) {
      _loadError = 'Could not load this post.';
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null || _post == null) return;

    setState(() => _isSubmitting = true);
    try {
      await _postService.updatePost(
        userId: userId,
        postId: _post!.id,
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        deletedImageUrls: _deletedUrls,
        newImages: _newImages,
        existingImageCount: _originalImageCount,
      );
      if (mounted) {
        await context.read<PostProvider>().refresh();
      }
      if (mounted) context.pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update the post.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit post'),
        actions: [
          if (!_isLoading && _loadError == null)
            TextButton(
              onPressed: _isSubmitting ? null : _submit,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.ink,
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.ink,
                      ),
                    )
                  : const Text('Save'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const LoadingView();
    if (_loadError != null) {
      return ErrorView(message: _loadError!, onRetry: _load);
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Title'),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
            validator: (v) => Validators.required(v, field: 'Title'),
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _contentController,
            decoration: const InputDecoration(
              labelText: 'Content',
              alignLabelWithHint: true,
            ),
            minLines: 6,
            maxLines: 14,
            textCapitalization: TextCapitalization.sentences,
            validator: (v) => Validators.required(v, field: 'Content'),
          ),
          const SizedBox(height: 24),
          const Text(
            'IMAGES',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: AppColors.subtleText,
            ),
          ),
          const SizedBox(height: 12),
          EditableImageGrid(
            existingUrls: _existingUrls,
            newFiles: _newImages,
            onRemoveExisting: (url) => setState(() {
              _existingUrls.remove(url);
              _deletedUrls.add(url);
            }),
            onRemoveNew: (i) => setState(() => _newImages.removeAt(i)),
            onAddImages: (picked) => setState(() => _newImages.addAll(picked)),
          ),
        ],
      ),
    );
  }
}
