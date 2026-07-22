import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../utils/app_theme.dart';
import 'editable_image_grid.dart';

/// Persistent input bar at the bottom of the post detail screen for
/// adding a new comment, with optional multiple images.
class CommentInputBar extends StatefulWidget {
  final bool isSubmitting;
  final Future<bool> Function(String content, List<XFile> images) onSubmit;

  const CommentInputBar({
    super.key,
    required this.isSubmitting,
    required this.onSubmit,
  });

  @override
  State<CommentInputBar> createState() => _CommentInputBarState();
}

class _CommentInputBarState extends State<CommentInputBar> {
  final TextEditingController _controller = TextEditingController();
  final List<XFile> _images = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty && _images.isEmpty) return;
    final ok = await widget.onSubmit(text, List.of(_images));
    if (ok && mounted) {
      _controller.clear();
      setState(() => _images.clear());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 10,
        bottom: MediaQuery.of(context).viewInsets.bottom > 0 ? 10 : 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_images.isNotEmpty) ...[
              EditableImageGrid(
                existingUrls: const [],
                newFiles: _images,
                tileSize: 64,
                onRemoveExisting: (_) {},
                onRemoveNew: (i) => setState(() => _images.removeAt(i)),
                onAddImages: (picked) =>
                    setState(() => _images.addAll(picked)),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: widget.isSubmitting
                      ? null
                      : () async {
                          final picked = await ImagePicker()
                              .pickMultiImage(imageQuality: 85);
                          if (picked.isNotEmpty) {
                            setState(() => _images.addAll(picked));
                          }
                        },
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  color: AppColors.plum,
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    decoration: const InputDecoration(
                      hintText: 'Write a comment…',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                widget.isSubmitting
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        onPressed: _submit,
                        icon: const Icon(Icons.send_rounded),
                        color: AppColors.plum,
                      ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
