import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/posts/create_post_screen.dart';
import '../screens/posts/edit_post_screen.dart';
import '../screens/posts/post_detail_screen.dart';
import '../screens/posts/post_list_screen.dart';
import '../screens/profile/profile_screen.dart';

class AppRoutes {
  static const home = '/';
  static const login = '/login';
  static const register = '/register';
  static const createPost = '/post/create';
  static String postDetail(String id) => '/post/$id';
  static String editPost(String id) => '/post/$id/edit';
  static const profile = '/profile';
}

/// Routes that require an authenticated user.
bool _isProtected(String location) {
  return location == AppRoutes.createPost ||
      location == AppRoutes.profile ||
      location.endsWith('/edit');
}

GoRouter buildRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: authProvider,
    redirect: (context, state) {
      final loggedIn = authProvider.isAuthenticated;
      final location = state.matchedLocation;
      final goingToAuthPage =
          location == AppRoutes.login || location == AppRoutes.register;

      if (!loggedIn && _isProtected(location)) {
        return AppRoutes.login;
      }
      if (loggedIn && goingToAuthPage) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const PostListScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.createPost,
        builder: (context, state) => const CreatePostScreen(),
      ),
      GoRoute(
        path: '/post/:id',
        builder: (context, state) =>
            PostDetailScreen(postId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/post/:id/edit',
        builder: (context, state) =>
            EditPostScreen(postId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
}
