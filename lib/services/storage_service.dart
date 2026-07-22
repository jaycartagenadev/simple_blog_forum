import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Shared helpers for uploading/deleting files in Supabase Storage.
/// Used by posts, comments, and profile avatars.
class StorageService {
  final SupabaseClient _client = Supabase.instance.client;
  static const _uuid = Uuid();

  /// Uploads a picked [XFile] into [bucket] under [folderPath] (e.g.
  /// "<userId>/<postId>") and returns the public URL.
  Future<String> uploadImage({
    required String bucket,
    required String folderPath,
    required XFile file,
  }) async {
    final bytes = await file.readAsBytes();
    final ext = _extensionFromName(file.name);
    final fileName = '${_uuid.v4()}$ext';
    final path = '$folderPath/$fileName';

    await _client.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: _contentTypeFromExt(ext),
            upsert: false,
          ),
        );

    return _client.storage.from(bucket).getPublicUrl(path);
  }

  /// Uploads raw bytes (used for avatar uploads where we always use a
  /// fixed file name so the old avatar is simply overwritten).
  Future<String> uploadBytes({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    await _client.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    // Cache-bust so the new avatar shows immediately even though the
    // path itself did not change.
    final base = _client.storage.from(bucket).getPublicUrl(path);
    return '$base?t=${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> deleteByPublicUrl({
    required String bucket,
    required String publicUrl,
  }) async {
    final path = extractStoragePath(bucket: bucket, publicUrl: publicUrl);
    if (path == null) return;
    await _client.storage.from(bucket).remove([path]);
  }

  Future<void> deleteMany({
    required String bucket,
    required List<String> publicUrls,
  }) async {
    final paths = publicUrls
        .map((u) => extractStoragePath(bucket: bucket, publicUrl: u))
        .whereType<String>()
        .toList();
    if (paths.isEmpty) return;
    await _client.storage.from(bucket).remove(paths);
  }

  /// Supabase public URLs look like:
  /// https://<ref>.supabase.co/storage/v1/object/public/<bucket>/<path>
  /// Extract the "<path>" part so we can pass it to storage.remove().
  String? extractStoragePath({
    required String bucket,
    required String publicUrl,
  }) {
    final marker = '/object/public/$bucket/';
    final idx = publicUrl.indexOf(marker);
    if (idx == -1) return null;
    var path = publicUrl.substring(idx + marker.length);
    // Strip any cache-busting query string (used for avatars).
    final qIdx = path.indexOf('?');
    if (qIdx != -1) path = path.substring(0, qIdx);
    return path;
  }

  String _extensionFromName(String name) {
    final dot = name.lastIndexOf('.');
    if (dot == -1) return '.jpg';
    return name.substring(dot).toLowerCase();
  }

  String _contentTypeFromExt(String ext) {
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.gif':
        return 'image/gif';
      case '.heic':
        return 'image/heic';
      case '.jpg':
      case '.jpeg':
      default:
        return 'image/jpeg';
    }
  }
}
