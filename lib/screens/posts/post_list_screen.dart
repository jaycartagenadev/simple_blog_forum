import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../providers/profile_provider.dart';
import '../../router/app_router.dart';
import '../../utils/app_theme.dart';
import '../../utils/responsive.dart';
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

    final padH = Responsive.pagePadding(context);
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: padH,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.plum, AppColors.plumDark]),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.forum_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('The Forum'),
          ],
        ),
        actions: [
          if (auth.isAuthenticated) ...[
            if (!isMobile)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: OutlinedButton.icon(
                  onPressed: () => context.push(AppRoutes.createPost),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('New post'),
                ),
              ),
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
          SizedBox(width: padH.clamp(8, 24).toDouble()),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.divider),
        ),
      ),
      floatingActionButton: (auth.isAuthenticated && isMobile)
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.createPost),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('New post'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => context.read<PostProvider>().loadInitial(),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: Responsive.contentMaxWidth(context)),
            child: _buildBody(context, postProvider, auth),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, PostProvider provider, AuthProvider auth) {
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

    final padH = Responsive.pagePadding(context);
    final showGuestBanner = !auth.isAuthenticated;

    return ListView.separated(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(padH, 16, padH, 100),
      itemCount: provider.posts.length + 1 + (showGuestBanner ? 1 : 0),
      separatorBuilder: (context, i) => const SizedBox(height: 14),
      itemBuilder: (context, i) {
        if (showGuestBanner) {
          if (i == 0) return const _GuestBanner();
          i -= 1;
        }
        if (i == provider.posts.length) {
          if (provider.isLoadingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (!provider.hasMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text("You're all caught up",
                    style: TextStyle(color: AppColors.subtleText)),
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

class _GuestBanner extends StatelessWidget {
  const _GuestBanner();

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.plum, AppColors.plumDark]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _GuestBannerText(),
                const SizedBox(height: 14),
                SizedBox(width: double.infinity, child: _GuestBannerButton()),
              ],
            )
          : Row(
              children: [
                const Expanded(child: _GuestBannerText()),
                const SizedBox(width: 16),
                _GuestBannerButton(),
              ],
            ),
    );
  }
}

class _GuestBannerText extends StatelessWidget {
  const _GuestBannerText();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Join the conversation',
          style: TextStyle(
            color: Colors.white,
            fontSize: Responsive.h2(context),
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Sign in to post, comment, and build your profile.',
          style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 14),
        ),
      ],
    );
  }
}

class _GuestBannerButton extends StatelessWidget {
  const _GuestBannerButton();

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () => context.push(AppRoutes.login),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.plum,
      ),
      child: const Text('Sign in'),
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