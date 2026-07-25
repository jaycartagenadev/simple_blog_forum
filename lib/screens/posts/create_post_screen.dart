import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../services/post_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/responsive.dart';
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
    final padH = Responsive.pagePadding(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New post'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.plum,
                padding: const EdgeInsets.symmetric(horizontal: 22),
                minimumSize: const Size(0, 40),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Publish'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: Responsive.contentMaxWidth(context)),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: EdgeInsets.fromLTRB(padH, 20, padH, 40),
                children: [
                  TextFormField(
                    controller: _titleController,
                    style: TextStyle(
                      fontSize: Responsive.isMobile(context) ? 24 : 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      height: 1.25,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Title',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                    validator: (v) => Validators.required(v, field: 'Title'),
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: null,
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _contentController,
                    style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.ink),
                    decoration: const InputDecoration(
                      hintText: "What's on your mind?",
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                    minLines: 8,
                    maxLines: 24,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (v) => Validators.required(v, field: 'Content'),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      const Icon(Icons.image_outlined, size: 18, color: AppColors.subtleText),
                      const SizedBox(width: 6),
                      Text(
                        'Images',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  EditableImageGrid(
                    existingUrls: const [],
                    newFiles: _images,
                    tileSize: Responsive.isMobile(context) ? 92 : 108,
                    onRemoveExisting: (_) {},
                    onRemoveNew: (i) => setState(() => _images.removeAt(i)),
                    onAddImages: (picked) => setState(() => _images.addAll(picked)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}