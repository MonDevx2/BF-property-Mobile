/// The app's screen for the website path in an alert, or null when the app has none.
String? appPathFor(String? link) {
  final uri = Uri.tryParse(link ?? '');
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;

  final parts = uri.pathSegments.where((p) => p.isNotEmpty).toList();
  return switch (parts) {
    ['properties', final slug] => '/property/${Uri.encodeComponent(slug)}',
    ['hotel-bookings', final id] => '/hotel-bookings/${Uri.encodeComponent(id)}',
    ['chat'] => switch (uri.queryParameters['room']) {
        final room? when room.isNotEmpty => '/chat/${Uri.encodeComponent(room)}',
        _ => '/chat',
      },
    // The app edits a listing from its card on My listings, which also shows what to fix.
    ['my-properties'] || ['listings', _, 'edit'] => '/my-listings',
    ['inquiries'] || ['crm'] || ['profile'] || ['admin'] || ['saved-searches'] => '/${parts.first}',
    _ => null,
  };
}

/// The path of an alert that only the website can show, or null. Rentals live there.
String? webPathFor(String? link) {
  final uri = Uri.tryParse(link ?? '');
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  final parts = uri.pathSegments.where((p) => p.isNotEmpty).map(Uri.encodeComponent).toList();
  return parts.firstOrNull == 'rentals' && !parts.contains('..') ? '/${parts.join('/')}' : null;
}

/// Tabs replace what is on screen. Other screens open on top, so Back returns.
bool isTabPath(String path) => path == '/my-listings' || path == '/profile';
