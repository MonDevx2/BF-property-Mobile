import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/app_localizations.dart';
import '../models/chat_models.dart';
import '../models/property_model.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../screens/admin/admin_screen.dart';
import '../screens/agent/agent_profile_screen.dart';
import '../screens/alerts/notifications_screen.dart';
import '../screens/alerts/saved_searches_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/sign_in_screen.dart';
import '../screens/auth/sign_up_screen.dart';
import '../screens/chat/chat_conversation_screen.dart';
import '../screens/chat/chat_rooms_screen.dart';
import '../screens/compare/compare_screen.dart';
import '../screens/contact/contact_screen.dart';
import '../screens/crm/crm_screen.dart';
import '../screens/favorites/favorites_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/inquiries/inquiries_screen.dart';
import '../screens/listing_form/listing_form_screen.dart';
import '../screens/my_listings/my_listings_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/profile/change_password_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/property_detail/property_detail_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/terms/terms_screen.dart';

const _authRequiredPaths = {
  '/chat',
  '/crm',
  '/inquiries',
  '/saved-searches',
  '/notifications',
  '/edit-profile',
  '/change-password',
  '/listing-form',
};

final routerProvider = Provider<GoRouter>((ref) {
  final hasSeen = ref.watch(settingsProvider.select((s) => s.hasSeenOnboarding));

  return GoRouter(
    initialLocation: hasSeen ? '/home' : '/onboarding',
    redirect: (context, state) {
      final path = state.matchedLocation;
      final user = ref.read(authProvider).value;
      if (path == '/admin') {
        if (user == null || user.role != 'admin') {
          return '/home';
        }
        return null;
      }
      if ((_authRequiredPaths.contains(path) || path.startsWith('/chat/')) && user == null) {
        return '/signin';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/signin', builder: (_, __) => const SignInScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignUpScreen()),
      GoRoute(path: '/forgot-password', builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(
        path: '/property/:slug',
        builder: (_, state) => PropertyDetailScreen(
          slugOrId: state.pathParameters['slug'] ?? '',
        ),
      ),
      GoRoute(
        path: '/agent/:id',
        builder: (_, state) => AgentProfileScreen(
          agentId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/listing-form',
        builder: (_, state) => ListingFormScreen(
          initialProperty: state.extra as PropertyModel?,
        ),
      ),
      GoRoute(path: '/compare', builder: (_, __) => const CompareScreen()),
      GoRoute(path: '/chat', builder: (_, __) => const ChatRoomsScreen()),
      GoRoute(
        path: '/chat/:roomId',
        builder: (_, state) => ChatConversationScreen(
          roomId: state.pathParameters['roomId'] ?? '',
          initialRoom: state.extra as ChatRoomSummary?,
        ),
      ),
      GoRoute(path: '/crm', builder: (_, __) => const CrmScreen()),
      GoRoute(path: '/saved-searches', builder: (_, __) => const SavedSearchesScreen()),
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: '/inquiries', builder: (_, __) => const InquiriesScreen()),
      GoRoute(path: '/admin', builder: (_, __) => const AdminScreen()),
      GoRoute(path: '/edit-profile', builder: (_, __) => const EditProfileScreen()),
      GoRoute(path: '/change-password', builder: (_, __) => const ChangePasswordScreen()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/contact', builder: (_, __) => const ContactScreen()),
      GoRoute(path: '/terms', builder: (_, __) => const TermsScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _MainShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, __) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/search', builder: (_, __) => const SearchScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/favorites', builder: (_, __) => const FavoritesScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/my-listings', builder: (_, __) => const MyListingsScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen())]),
        ],
      ),
    ],
  );
});

class _MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const _MainShell({required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (idx) => navigationShell.goBranch(
          idx,
          initialLocation: idx == navigationShell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l10n.tr('home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.search_outlined),
            selectedIcon: const Icon(Icons.search),
            label: l10n.tr('search'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_outline),
            selectedIcon: const Icon(Icons.favorite),
            label: l10n.tr('favorites'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.home_work_outlined),
            selectedIcon: const Icon(Icons.home_work),
            label: l10n.tr('myListings'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n.tr('profile'),
          ),
        ],
      ),
    );
  }
}
