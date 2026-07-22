import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/profile_model.dart';
import 'storage_service.dart';

class ProfileService {
  final SupabaseClient _client = Supabase.instance.client;
  final StorageService _storage = StorageService();

  Future<ProfileModel> fetchProfile(String userId) async {
    final response =
        await _client.from('profiles').select().eq('id', userId).single();
    return ProfileModel.fromMap(response);
  }

  Future<void> updateName({
    required String userId,
    required String name,
  }) async {
    await _client.from('profiles').update({'name': name}).eq('id', userId);
  }

  /// Uploads a new avatar (fixed file name per user, so it overwrites the
  /// previous one in storage) and saves the URL on the profile.
  Future<String> updateAvatar({
    required String userId,
    required XFile file,
  }) async {
    final bytes = await file.readAsBytes();
    final ext = _extensionFromName(file.name);
    final path = '$userId/avatar$ext';

    final url = await _storage.uploadBytes(
      bucket: SupabaseConfig.avatarsBucket,
      path: path,
      bytes: bytes,
      contentType: _contentTypeFromExt(ext),
    );

    await _client
        .from('profiles')
        .update({'avatar_url': url}).eq('id', userId);

    return url;
  }

  Future<void> deleteAvatar({
    required String userId,
    required String currentAvatarUrl,
  }) async {
    await _storage.deleteByPublicUrl(
      bucket: SupabaseConfig.avatarsBucket,
      publicUrl: currentAvatarUrl,
    );
    await _client
        .from('profiles')
        .update({'avatar_url': null}).eq('id', userId);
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
      case '.jpg':
      case '.jpeg':
      default:
        return 'image/jpeg';
    }
  }
}
