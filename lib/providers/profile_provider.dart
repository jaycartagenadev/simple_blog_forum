import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/profile_model.dart';
import '../services/profile_service.dart';

class ProfileProvider extends ChangeNotifier {
  final ProfileService _service = ProfileService();

  ProfileModel? _profile;
  bool _isLoading = false;
  String? _errorMessage;

  ProfileModel? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _profile = await _service.fetchProfile(userId);
    } catch (e) {
      _errorMessage = 'Could not load profile.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _profile = null;
    notifyListeners();
  }

  Future<bool> updateName(String userId, String name) async {
    try {
      await _service.updateName(userId: userId, name: name);
      _profile = _profile?.copyWith(name: name);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not update name.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateAvatar(String userId, XFile file) async {
    try {
      final url = await _service.updateAvatar(userId: userId, file: file);
      _profile = _profile?.copyWith(avatarUrl: url);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not update photo.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAvatar(String userId) async {
    final current = _profile?.avatarUrl;
    if (current == null) return true;
    try {
      await _service.deleteAvatar(userId: userId, currentAvatarUrl: current);
      // copyWith uses `??` internally so it can't express clearing a
      // nullable field — rebuild the model explicitly instead.
      _profile = ProfileModel(
        id: _profile!.id,
        name: _profile!.name,
        avatarUrl: null,
        email: _profile!.email,
        createdAt: _profile!.createdAt,
        updatedAt: _profile!.updatedAt,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Could not remove photo.';
      notifyListeners();
      return false;
    }
  }
}
