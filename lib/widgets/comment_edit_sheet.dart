import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/comment_model.dart';
import '../utils/app_theme.dart';
import 'editable_image_grid.dart';

/// Result returned by the edit sheet when the user saves.
class CommentEditResult {
  final String content;
  final List<String> keptExistingUrls;
  final List<String> deletedUrls;
  final List<XFile> newImages;
  final int originalImageCount;

  CommentEditResult({
    required this.content,
    required this.keptExistingUrls,
    required this.deletedUrls,
    required this.newImages,
    required this.originalImageCount,
  });
}

Future<CommentEditResult?> showCommentEditSheet(
  BuildContext context, {
  required CommentModel comment,
}) {
  return showModalBottomSheet<CommentEditResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _CommentEditSheet(comment: comment),
  );
}

class _CommentEditSheet extends StatefulWidget {
  final CommentModel comment;
  const _CommentEditSheet({required this.comment});

  @override
  State<_CommentEditSheet> createState() => _CommentEditSheetState();
}

class _CommentEditSheetState extends State<_CommentEditSheet> {
  late final TextEditingController _controller;
  late List<String> _existingUrls;
  final List<String> _deletedUrls = [];
  final List<XFile> _newImages = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.comment.content);
    _existingUrls = List.of(widget.comment.imageUrls);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty && _existingUrls.isEmpty && _newImages.isEmpty) return;
    setState(() => _saving = true);
    Navigator.of(context).pop(
      CommentEditResult(
        content: text,
        keptExistingUrls: _existingUrls,
        deletedUrls: _deletedUrls,
        newImages: _newImages,
        originalImageCount: widget.comment.imageUrls.length,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('Edit comment', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(hintText: 'Update your comment…'),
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
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
