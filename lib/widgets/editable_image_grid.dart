import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../utils/app_theme.dart';

/// A grid of image thumbnails used by the create/edit post and
/// create/edit comment forms.
///
/// - [existingUrls]: images already saved (network URLs), only present
///   when editing.
/// - [newFiles]: images picked in this session, not uploaded yet.
/// - Tapping the "Add" tile opens the gallery multi-picker.
/// - Each thumbnail has a small delete button.
class EditableImageGrid extends StatelessWidget {
  final List<String> existingUrls;
  final List<XFile> newFiles;
  final ValueChanged<String> onRemoveExisting;
  final ValueChanged<int> onRemoveNew;
  final ValueChanged<List<XFile>> onAddImages;
  final double tileSize;

  const EditableImageGrid({
    super.key,
    required this.existingUrls,
    required this.newFiles,
    required this.onRemoveExisting,
    required this.onRemoveNew,
    required this.onAddImages,
    this.tileSize = 96,
  });

  Future<void> _pickImages(BuildContext context) async {
    final picker = ImagePicker();
    try {
      final picked = await picker.pickMultiImage(imageQuality: 85);
      if (picked.isNotEmpty) onAddImages(picked);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the image picker.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ...existingUrls.map(
          (url) => _Thumb(
            size: tileSize,
            child: Image.network(url, fit: BoxFit.cover),
            onDelete: () => onRemoveExisting(url),
          ),
        ),
        ...newFiles.asMap().entries.map(
              (entry) => _Thumb(
                size: tileSize,
                child: _LocalImage(file: entry.value),
                onDelete: () => onRemoveNew(entry.key),
              ),
            ),
        _AddTile(size: tileSize, onTap: () => _pickImages(context)),
      ],
    );
  }
}

class _LocalImage extends StatelessWidget {
  final XFile file;
  const _LocalImage({required this.file});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Image.network(file.path, fit: BoxFit.cover);
    }
    return Image.file(File(file.path), fit: BoxFit.cover);
  }
}

class _Thumb extends StatelessWidget {
  final double size;
  final Widget child;
  final VoidCallback onDelete;

  const _Thumb({
    required this.size,
    required this.child,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox.expand(child: child),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onDelete,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.black87,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  final double size;
  final VoidCallback onTap;

  const _AddTile({required this.size, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.divider, width: 1.4),
          color: AppColors.paper,
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_outlined, color: AppColors.plum),
            SizedBox(height: 2),
            Text(
              'Add',
              style: TextStyle(fontSize: 11, color: AppColors.subtleText),
            ),
          ],
        ),
      ),
    );
  }
}
