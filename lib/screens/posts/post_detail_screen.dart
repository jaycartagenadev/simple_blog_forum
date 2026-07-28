import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/comment_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/post_detail_provider.dart';
import '../../providers/post_provider.dart';
import '../../router/app_router.dart';
import '../../services/post_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/comment_edit_sheet.dart';
import '../../widgets/comment_input_bar.dart';
import '../../widgets/comment_tile.dart';
import '../../widgets/image_carousel.dart';
import '../../widgets/state_views.dart';
import '../../widgets/user_avatar.dart';

class PostDetailScreen extends StatelessWidget {
  final String postId;
  const PostDetailScreen({super.key, required this.postId});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PostDetailProvider(postId)..load(),
      child: const _PostDetailView(),
    );
  }
}

class _PostDetailView extends StatelessWidget {
  const _PostDetailView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PostDetailProvider>();
    final auth = context.watch<AuthProvider>();
    final post = provider.post;
    final isOwner = post != null && auth.currentUser?.id == post.userId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Post'),
        actions: [
          if (isOwner)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz, color: AppColors.ink),
              onSelected: (value) async {
                if (value == 'edit') {
                  final updated = await context.push<bool>(
                    AppRoutes.editPost(post.id),
                  );

                  if (updated == true && context.mounted) {
                    await context.read<PostDetailProvider>().load();
                  }
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit post')),
                PopupMenuItem(value: 'delete', child: Text('Delete post')),
              ],
            ),
        ],
      ),
      body: _buildBody(context, provider),
      bottomNavigationBar: (post != null && auth.isAuthenticated)
          ? CommentInputBar(
              isSubmitting: provider.isSubmittingComment,
              onSubmit: (content, images) => provider.addComment(
                userId: auth.currentUser!.id,
                content: content,
                images: images,
              ),
            )
          : (post != null
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: OutlinedButton(
                      onPressed: () => context.push(AppRoutes.login),
                      child: const Text('Sign in to comment'),
                    ),
                  ),
                )
              : null),
    );
  }

  Widget _buildBody(BuildContext context, PostDetailProvider provider) {
    if (provider.isLoading && provider.post == null) {
      return const LoadingView();
    }
    if (provider.errorMessage != null && provider.post == null) {
      return ErrorView(
        message: provider.errorMessage!,
        onRetry: () => provider.load(),
      );
    }
    final post = provider.post!;
    final auth = context.watch<AuthProvider>();

    return RefreshIndicator(
      onRefresh: () => provider.load(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 750),
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.of(context).size.width > 700 ? 32 : 20,
              vertical: 20,
            ),
            children: [
              Card(
                elevation: 0,
                margin: EdgeInsets.zero,
                color: Theme.of(context).colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(
                    color: Theme.of(context).dividerColor.withOpacity(.08),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// ======================
                      /// AUTHOR
                      /// ======================
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UserAvatar(
                            avatarUrl: post.authorAvatarUrl,
                            name: post.authorName,
                            radius: 24,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  post.authorName,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  DateFormat('MMM d • h:mm a')
                                      .format(post.createdAt),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.subtleText,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 28),

                      Text(
                        post.title,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  height: 1.3,
                                ),
                      ),

                      const SizedBox(height: 18),

                      Text(
                        post.content,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              height: 1.7,
                              color: Colors.grey.shade700,
                            ),
                      ),

                      if (post.images.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: ImageCarousel(
                            imageUrls: post.imageUrls,
                            height: 340,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Divider(color: AppColors.divider),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    '${provider.comments.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    provider.comments.length == 1 ? 'comment' : 'comments',
                    style: const TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: 15,
                      color: AppColors.subtleText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (provider.comments.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'No comments yet. Start the conversation!',
                      style: TextStyle(
                        color: AppColors.subtleText,
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
              else
                ...provider.comments.map(
                  (comment) => CommentTile(
                    comment: comment,
                    isOwner: auth.currentUser?.id == comment.userId,
                    onEdit: () => _editComment(context, provider, comment),
                    onDelete: () => _deleteComment(context, provider, comment),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editComment(
    BuildContext context,
    PostDetailProvider provider,
    CommentModel comment,
  ) async {
    final result = await showCommentEditSheet(context, comment: comment);
    if (result == null) return;
    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) return;
    await provider.editComment(
      userId: userId,
      commentId: comment.id,
      content: result.content,
      deletedImageUrls: result.deletedUrls,
      newImages: result.newImages,
      existingImageCount: result.originalImageCount,
    );
  }

  Future<void> _deleteComment(
    BuildContext context,
    PostDetailProvider provider,
    CommentModel comment,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete comment',
      message: 'This comment and its images will be removed.',
    );
    if (confirmed) await provider.deleteComment(comment);
  }

  Future<void> _deletePost(
    BuildContext context,
    String postId,
    List<String> imageUrls,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete post',
      message:
          'This post, its comments and images will be permanently removed.',
    );
    if (!confirmed) return;
    try {
      await PostService().deletePost(postId: postId, imageUrls: imageUrls);
      if (context.mounted) {
        await context.read<PostProvider>().refresh();
      }
      if (context.mounted) context.pop();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete the post.')),
        );
      }
    }
  }
}
