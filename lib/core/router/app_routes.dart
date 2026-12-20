import 'package:flutter/material.dart';

import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/details/presentation/details_screen.dart';
import '../../features/catalog/domain/catalog_discovery.dart';
import '../../features/search/presentation/discovery_screen.dart';
import '../../features/library/application/library_scope.dart';
import '../../features/library/domain/add_title_result.dart';
import '../../features/library/presentation/add_title_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/settings/application/appearance_controller.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../widgets/empty_state.dart';
import '../theme/archive_motion.dart';
import 'details_route_arguments.dart';

abstract final class AppRoutes {
  static const settings = '/settings';
  static const about = '/about';
  static const editProfile = '/edit-profile';
  static const signIn = '/sign-in';
  static const register = '/register';
  static const resetPassword = '/reset-password';
  static const details = '/details';
  static const discovery = '/discovery';
  static const addTitle = '/add-title';

  static Route<dynamic>? onGenerateRoute(
    RouteSettings settings, {
    AppearanceController? appearance,
    bool reducedMotion = false,
  }) {
    final authMode = switch (settings.name) {
      signIn => AuthMode.signIn,
      register => AuthMode.register,
      resetPassword => AuthMode.reset,
      _ => null,
    };
    if (authMode != null && settings.arguments == null) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => AuthScreen(mode: authMode),
      );
    }
    switch (settings.name) {
      case AppRoutes.settings:
        if (appearance != null && settings.arguments == null) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => SettingsScreen(controller: appearance),
          );
        }
      case about:
        if (settings.arguments == null) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const AboutScreen(),
          );
        }
      case editProfile:
        if (settings.arguments case final AuthAccount account) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => EditProfileScreen(account: account),
          );
        }
      case discovery:
        final arguments = settings.arguments;
        if (arguments == null || arguments is CatalogCollection) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) =>
                DiscoveryScreen(collection: arguments as CatalogCollection?),
          );
        }
      case details:
        final arguments = settings.arguments;
        if (arguments is DetailsRouteArguments && arguments.isValid) {
          return _detailsRoute(settings, reducedMotion, (context) {
            final session = arguments.librarySession;
            if (session != null &&
                !identical(LibraryScope.of(context), session)) {
              return Scaffold(
                appBar: AppBar(),
                body: const Center(
                  child: Text('This library is no longer active.'),
                ),
              );
            }
            return DetailsScreen(
              item: arguments.item,
              heroTag: arguments.heroTag,
            );
          });
        }
      case addTitle:
        if (settings.arguments == null) {
          return MaterialPageRoute<AddTitleResult>(
            settings: settings,
            builder: (_) => const AddTitleScreen(),
          );
        }
    }
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const NotFoundScreen(),
    );
  }
}

PageRoute<void> _detailsRoute(
  RouteSettings settings,
  bool reducedMotion,
  WidgetBuilder builder,
) => PageRouteBuilder<void>(
  settings: settings,
  transitionDuration: reducedMotion ? Duration.zero : ArchiveMotion.shared,
  reverseTransitionDuration: reducedMotion ? Duration.zero : ArchiveMotion.page,
  pageBuilder: (context, _, _) => builder(context),
  transitionsBuilder: (context, animation, _, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: animation.drive(CurveTween(curve: const Interval(0, .34))),
          child: ColoredBox(color: Theme.of(context).scaffoldBackgroundColor),
        ),
        FadeTransition(
          opacity: animation.drive(
            CurveTween(
              curve: const Interval(.34, .95, curve: ArchiveMotion.enter),
            ),
          ),
          child: child,
        ),
      ],
    );
  },
);

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: const EmptyState(
        icon: Icons.search_off,
        title: 'Page not found',
        subtitle: 'The requested page is unavailable.',
      ),
    );
  }
}
