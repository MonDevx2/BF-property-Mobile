import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/chat_models.dart';
import '../models/hotel_models.dart';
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
import '../screens/hotels/hotel_book_screen.dart';
import '../screens/hotels/hotel_booking_screen.dart';
import '../screens/hotels/hotel_bookings_screen.dart';
import '../screens/hotels/hotel_screen.dart';
import '../screens/inquiries/inquiries_screen.dart';
import '../screens/listing_form/listing_form_screen.dart';
import '../screens/my_listings/my_listings_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/profile/change_password_screen.dart';
import '../screens/profile/delete_account_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/property_detail/property_detail_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/terms/terms_screen.dart';
import '../widgets/bf_bottom_nav_bar.dart';

const _authRequiredPaths = {
  '/chat',
  '/crm',
  '/inquiries',
  '/saved-searches',
  '/notifications',
  '/edit-profile',
  '/change-password',
  '/delete-account',
  '/listing-form',
};

bool _isHotelBookingPath(String path) =>
    path == '/hotels/book' || path == '/hotel-bookings' || path.startsWith('/hotel-bookings/');

/// Signing in only leads on to the hotel screens, whatever a link asks for.
String? _nextAfterSignIn(GoRouterState state) {
  final next = state.uri.queryParameters['next'];
  return next != null && _isHotelBookingPath(Uri.tryParse(next)?.path ?? '') ? next : null;
}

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
      if (_isHotelBookingPath(path) && user == null) {
        return authLocation('/signin', state.uri.toString());
      }
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/signin', builder: (_, state) => SignInScreen(next: _nextAfterSignIn(state))),
      GoRoute(path: '/signup', builder: (_, state) => SignUpScreen(next: _nextAfterSignIn(state))),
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
      GoRoute(path: '/hotels', builder: (_, __) => const HotelScreen()),
      GoRoute(
        path: '/hotels/book',
        builder: (_, state) => HotelBookScreen(
          roomTypeId: int.tryParse(state.uri.queryParameters['room'] ?? '') ?? 0,
          stay: HotelStay.fromQuery(state.uri.queryParameters),
        ),
      ),
      GoRoute(path: '/hotel-bookings', builder: (_, __) => const HotelBookingsScreen()),
      GoRoute(
        path: '/hotel-bookings/:id',
        builder: (_, state) => HotelBookingScreen(bookingId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(path: '/admin', builder: (_, __) => const AdminScreen()),
      GoRoute(path: '/edit-profile', builder: (_, __) => const EditProfileScreen()),
      GoRoute(path: '/change-password', builder: (_, __) => const ChangePasswordScreen()),
      GoRoute(path: '/delete-account', builder: (_, __) => const DeleteAccountScreen()),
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
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BfBottomNavBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (idx) => navigationShell.goBranch(
          idx,
          initialLocation: idx == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
