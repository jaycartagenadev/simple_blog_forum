import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../services/post_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/editable_image_grid.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _postService = PostService();
  final List<XFile> _images = [];
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) return;

    setState(() => _isSubmitting = true);
    try {
      await _postService.createPost(
        userId: userId,
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        images: _images,
      );
      if (mounted) {
        await context.read<PostProvider>().refresh();
      }
      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create the post.')),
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
        title: const Text('New post'),
        actions: [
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
                : const Text('Post'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Form(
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
                  labelText: "What's on your mind?",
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
                existingUrls: const [],
                newFiles: _images,
                onRemoveExisting: (_) {},
                onRemoveNew: (i) => setState(() => _images.removeAt(i)),
                onAddImages: (picked) =>
                    setState(() => _images.addAll(picked)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
