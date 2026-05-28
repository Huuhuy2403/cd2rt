import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/vsmov_repository.dart';
import '../../features/actors/controllers/actors_controller.dart';
import '../../features/actors/presentation/actors_screen.dart';
import '../../features/explore/controllers/explore_controller.dart';
import '../../features/explore/presentation/explore_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/movie_detail/controllers/movie_detail_controller.dart';
import '../../features/movie_detail/presentation/movie_detail_screen.dart';
import '../../features/search/controllers/movie_search_controller.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/admin/presentation/admin_dashboard_screen.dart';
import '../../features/admin/presentation/admin_actors_screen.dart';
import '../../features/admin/presentation/admin_movie_form_screen.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/watch/controllers/watch_controller.dart';
import '../../features/watch/presentation/watch_screen.dart';

abstract final class AppRoutes {
  static const String home = '/';
  static const String explore = '/explore';
  static const String actors = '/actors';
  static String actorsForMovie(String slug) => '$actors?movie=${Uri.encodeComponent(slug)}';
  static const String search = '/search';
  static const String auth = '/auth';
  static String movieDetail(String slug) => '/movie/$slug';
  static String watch(String slug) => '/watch/$slug';
  static const String admin = '/admin';
  static const String adminActors = '/admin/actors';
  static const String adminMovieNew = '/admin/movie/new';
  static String adminMovieEdit(String slug) => '/admin/movie/${Uri.encodeComponent(slug)}/edit';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  redirect: (context, state) {
    final p = state.uri.path;

    // App mobile (Android/iOS/desktop) không cho vào khu vực admin.
    // Admin chỉ dành cho bản Web (route tồn tại để dev/test trên web).
    if (!kIsWeb && (p == AppRoutes.admin || p.startsWith('/admin/'))) {
      return AppRoutes.home;
    }
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.explore,
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => ExploreController(context.read<VsmovRepository>()),
        child: const ExploreScreen(),
      ),
    ),
    GoRoute(
      path: AppRoutes.actors,
      builder: (context, state) {
        final movie = state.uri.queryParameters['movie'];
        return ChangeNotifierProvider(
          key: ValueKey<String>('actors_${movie ?? ''}'),
          create: (_) => ActorsController(context.read<VsmovRepository>(), movieSlug: movie)..load(),
          child: const ActorsScreen(),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.search,
      builder: (context, state) => ChangeNotifierProvider(
        create: (_) => MovieSearchController(context.read<VsmovRepository>()),
        child: const SearchScreen(),
      ),
    ),
    GoRoute(
      path: AppRoutes.auth,
      builder: (context, state) {
        final mode = state.uri.queryParameters['mode'];
        return AuthScreen(mode: mode);
      },
    ),
    GoRoute(
      path: '/movie/:slug',
      builder: (context, state) {
        final slug = state.pathParameters['slug'] ?? '';
        return ChangeNotifierProvider(
          create: (_) => MovieDetailController(context.read<VsmovRepository>(), slug)..load(),
          child: MovieDetailScreen(slug: slug),
        );
      },
    ),
    GoRoute(
      path: '/watch/:slug',
      builder: (context, state) {
        final slug = state.pathParameters['slug'] ?? '';
        return ChangeNotifierProvider(
          create: (_) => WatchController(context.read<VsmovRepository>(), slug)..load(),
          child: const WatchScreen(),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.admin,
      builder: (context, state) => const AdminDashboardScreen(),
    ),
    GoRoute(
      path: AppRoutes.adminActors,
      builder: (context, state) => const AdminActorsScreen(),
    ),
    GoRoute(
      path: AppRoutes.adminMovieNew,
      builder: (context, state) => const AdminMovieFormScreen(),
    ),
    GoRoute(
      path: '/admin/movie/:slug/edit',
      builder: (context, state) {
        final slug = Uri.decodeComponent(state.pathParameters['slug'] ?? '');
        return AdminMovieFormScreen(editSlug: slug);
      },
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    body: Center(child: Text('Không tìm thấy: ${state.uri}')),
  ),
);
