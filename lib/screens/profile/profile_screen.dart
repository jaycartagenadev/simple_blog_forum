import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/state_views.dart';
import '../../widgets/user_avatar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  bool _isEditingName = false;
  bool _isSavingName = false;
  bool _isSavingAvatar = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final userId = context.read<AuthProvider>().currentUser?.id;
      if (userId != null) {
        await context.read<ProfileProvider>().load(userId);
        final name = context.read<ProfileProvider>().profile?.name ?? '';
        _nameController.text = name;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final userId = context.read<AuthProvider>().currentUser?.id;
    final name = _nameController.text.trim();
    if (userId == null || name.isEmpty) return;
    setState(() => _isSavingName = true);
    final ok = await context.read<ProfileProvider>().updateName(userId, name);
    if (mounted) {
      setState(() {
        _isSavingName = false;
        if (ok) _isEditingName = false;
      });
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update name.')),
        );
      }
    }
  }

  Future<void> _changeAvatar() async {
    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;
    setState(() => _isSavingAvatar = true);
    final ok =
        await context.read<ProfileProvider>().updateAvatar(userId, picked);
    if (mounted) {
      setState(() => _isSavingAvatar = false);
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update photo.')),
        );
      }
    }
  }

  Future<void> _removeAvatar() async {
    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove photo',
      message: 'Remove your profile photo?',
    );
    if (!confirmed) return;
    setState(() => _isSavingAvatar = true);
    await context.read<ProfileProvider>().deleteAvatar(userId);
    if (mounted) setState(() => _isSavingAvatar = false);
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final auth = context.watch<AuthProvider>();
    final profile = profileProvider.profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: profileProvider.isLoading && profile == null
            ? const LoadingView()
            : profile == null
                ? ErrorView(
                    message: profileProvider.errorMessage ??
                        'Could not load profile.',
                    onRetry: () {
                      final userId = auth.currentUser?.id;
                      if (userId != null) profileProvider.load(userId);
                    },
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth:
                            600, // Change to 500-700 depending on your preference
                      ),
                      child: ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          Center(
                            child: Stack(
                              children: [
                                _isSavingAvatar
                                    ? Container(
                                        width: 96,
                                        height: 96,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: AppColors.divider,
                                          shape: BoxShape.circle,
                                        ),
                                        child:
                                            const CircularProgressIndicator(),
                                      )
                                    : UserAvatar(
                                        avatarUrl: profile.avatarUrl,
                                        name: profile.name,
                                        radius: 48,
                                      ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: GestureDetector(
                                    onTap:
                                        _isSavingAvatar ? null : _changeAvatar,
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: const BoxDecoration(
                                        color: AppColors.plum,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.camera_alt,
                                          size: 16, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (profile.avatarUrl != null) ...[
                            const SizedBox(height: 10),
                            Center(
                              child: TextButton(
                                onPressed:
                                    _isSavingAvatar ? null : _removeAvatar,
                                style: TextButton.styleFrom(
                                    foregroundColor: AppColors.danger),
                                child: const Text('Remove photo'),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          Text(
                            profile.email ?? auth.currentUser?.email ?? '',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.subtleText),
                          ),
                          const SizedBox(height: 24),
                          Text('Name',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          if (_isEditingName)
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _nameController,
                                    autofocus: true,
                                    decoration:
                                        const InputDecoration(isDense: true),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _isSavingName
                                    ? const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        ),
                                      )
                                    : IconButton(
                                        onPressed: _saveName,
                                        icon: const Icon(Icons.check,
                                            color: AppColors.plum),
                                      ),
                                IconButton(
                                  onPressed: () => setState(() {
                                    _isEditingName = false;
                                    _nameController.text = profile.name;
                                  }),
                                  icon: const Icon(Icons.close),
                                ),
                              ],
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    profile.name,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      setState(() => _isEditingName = true),
                                  icon: const Icon(Icons.edit_outlined,
                                      color: AppColors.plum),
                                ),
                              ],
                            ),
                          const SizedBox(height: 36),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton.icon(
                              onPressed: () async {
                                final confirmed = await showConfirmDialog(
                                  context,
                                  title: 'Log out',
                                  message: 'Are you sure you want to log out?',
                                  confirmLabel: 'Log out',
                                  isDestructive: false,
                                );

                                if (confirmed) {
                                  await auth.signOut();
                                }
                              },
                              icon: const Icon(Icons.logout_rounded, size: 20),
                              label: const Text(
                                'Log out',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: .2,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                elevation: 0,
                                backgroundColor:
                                    AppColors.danger.withOpacity(.08),
                                foregroundColor: AppColors.danger,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }
}
