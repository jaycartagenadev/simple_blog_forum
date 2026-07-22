import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../providers/profile_provider.dart';
import '../../router/app_router.dart';
import '../../utils/app_theme.dart';
import '../../widgets/post_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/user_avatar.dart';

class PostListScreen extends StatefulWidget {
  const PostListScreen({super.key});

  @override
  State<PostListScreen> createState() => _PostListScreenState();
}

class _PostListScreenState extends State<PostListScreen> {
  final _scrollController = ScrollController();
  String? _lastLoadedProfileForUserId;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PostProvider>().loadInitial();
    });
  }

  /// Keeps the app bar's avatar in sync with whichever account is
  /// currently signed in (handles sign-in, sign-out, and switching
  /// accounts within the same session).
  void _syncProfileForCurrentUser(String? userId) {
    if (userId == null) {
      _lastLoadedProfileForUserId = null;
      return;
    }
    if (_lastLoadedProfileForUserId == userId) return;
    _lastLoadedProfileForUserId = userId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProfileProvider>().load(userId);
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >
        _scrollController.position.maxScrollExtent - 300) {
      context.read<PostProvider>().loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final postProvider = context.watch<PostProvider>();
    _syncProfileForCurrentUser(auth.currentUser?.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'THE FORUM',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
            color: AppColors.ink,
          ),
        ),
        actions: [
          if (auth.isAuthenticated) ...[
            IconButton(
              tooltip: 'Profile',
              onPressed: () => context.push(AppRoutes.profile),
              icon: const Padding(
                padding: EdgeInsets.all(4),
                child: _AvatarButtonIcon(),
              ),
            ),
            IconButton(
              tooltip: 'Log out',
              onPressed: () async {
                final confirmed = await showConfirmDialog(
                  context,
                  title: 'Log out',
                  message: 'Are you sure you want to log out?',
                  confirmLabel: 'Log out',
                  isDestructive: false,
                );
                if (confirmed) await auth.signOut();
              },
              icon: const Icon(Icons.logout),
            ),
          ] else
            TextButton(
              onPressed: () => context.push(AppRoutes.login),
              child: const Text('Sign in'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: auth.isAuthenticated
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.createPost),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text(
                'New post',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => context.read<PostProvider>().loadInitial(),
        child: _buildBody(context, postProvider),
      ),
    );
  }

  Widget _buildBody(BuildContext context, PostProvider provider) {
    if (provider.isLoadingInitial && provider.posts.isEmpty) {
      return const LoadingView();
    }
    if (provider.errorMessage != null && provider.posts.isEmpty) {
      return ErrorView(
        message: provider.errorMessage!,
        onRetry: () => provider.loadInitial(),
      );
    }
    if (provider.posts.isEmpty) {
      return const EmptyView(
        message: 'No posts yet. Be the first to share something!',
        icon: Icons.article_outlined,
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
      itemCount: provider.posts.length + 1,
      separatorBuilder: (context, i) => const SizedBox(height: 14),
      itemBuilder: (context, i) {
        if (i == provider.posts.length) {
          if (provider.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (!provider.hasMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  '— end —',
                  style: TextStyle(
                    color: AppColors.subtleText,
                    fontSize: 12,
                    letterSpacing: 2,
                  ),
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        }
        return PostCard(post: provider.posts[i]);
      },
    );
  }
}

class _AvatarButtonIcon extends StatelessWidget {
  const _AvatarButtonIcon();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = context.watch<ProfileProvider>().profile;
    final fallbackName = auth.currentUser?.email ?? '?';
    return UserAvatar(
      avatarUrl: profile?.avatarUrl,
      name: profile?.name ?? fallbackName,
      radius: 14,
    );
  }
}
