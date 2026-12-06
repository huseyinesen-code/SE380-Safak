import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/constants.dart';
import 'models/app_user.dart';
import 'services/google_books_api.dart';
import 'services/open_library_api.dart';

/// Whether Firebase started. main() overrides this; it is false in tests
/// and when the project has no Firebase config yet. When false, ratings,
/// comments and likes are kept in memory instead of Firestore.
final firebaseReadyProvider = Provider<bool>((ref) => false);

final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
});

final googleBooksApiProvider = Provider<GoogleBooksApi>((ref) {
  return GoogleBooksApi(ref.watch(dioProvider), apiKey: googleBooksApiKey);
});

final openLibraryApiProvider = Provider<OpenLibraryApi>((ref) {
  // Open Library asks apps to say who they are.
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'User-Agent': '$appName/1.0 (student project)'},
    ),
  );
  return OpenLibraryApi(dio);
});

/// The signed-in user, or null when nobody is signed in.
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  if (!ref.watch(firebaseReadyProvider)) {
    return Stream.value(AppUser.local);
  }
  return FirebaseAuth.instance.authStateChanges().asyncMap((user) async {
    if (user == null) {
      return null;
    }
    return AppUser(uid: user.uid, username: await _loadUsername(user));
  });
});

/// The signed-in user right now, without the loading/error wrapper.
final signedInUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(currentUserProvider).asData?.value;
});

// The username the Accounts feature saves in users/{uid}. Falls back to the
// display name or e-mail while that feature isn't merged yet.
Future<String> _loadUsername(User user) async {
  try {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final username = doc.data()?['username'];
    if (username is String && username.isNotEmpty) {
      return username;
    }
  } on FirebaseException {
    // No permission or offline: use a fallback below.
  }
  final displayName = user.displayName;
  if (displayName != null && displayName.isNotEmpty) {
    return displayName;
  }
  final email = user.email;
  if (email != null && email.contains('@')) {
    return email.split('@').first;
  }
  return 'Reader ${user.uid.substring(0, 4)}';
}
