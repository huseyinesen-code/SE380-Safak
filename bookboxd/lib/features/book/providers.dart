import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/book.dart';
import '../../core/models/book_comment.dart';
import '../../core/models/book_stats.dart';
import '../../core/providers.dart';
import 'data/book_repository.dart';
import 'data/firestore_interactions_repository.dart';
import 'data/interactions_repository.dart';
import 'data/local_interactions_repository.dart';

final bookRepositoryProvider = Provider<BookRepository>((ref) {
  return BookRepository(
    ref.watch(googleBooksApiProvider),
    ref.watch(openLibraryApiProvider),
  );
});

/// Firestore when Firebase is set up, otherwise an in-memory store.
final interactionsRepositoryProvider = Provider<InteractionsRepository>((ref) {
  if (ref.watch(firebaseReadyProvider)) {
    return FirestoreInteractionsRepository(FirebaseFirestore.instance);
  }
  return LocalInteractionsRepository();
});

/// The full details of a book, by Google Books volume ID.
final bookDetailsProvider = FutureProvider.autoDispose.family<Book, String>((
  ref,
  bookId,
) {
  return ref.watch(bookRepositoryProvider).loadDetails(bookId);
});

final bookStatsProvider = StreamProvider.autoDispose
    .family<BookStats, String>((ref, bookId) {
      return ref.watch(interactionsRepositoryProvider).watchStats(bookId);
    });

/// The signed-in user's rating of a book (null = not rated / signed out).
final myRatingProvider = StreamProvider.autoDispose.family<int?, String>((
  ref,
  bookId,
) {
  final user = ref.watch(signedInUserProvider);
  if (user == null) {
    return Stream.value(null);
  }
  return ref
      .watch(interactionsRepositoryProvider)
      .watchMyRating(user.uid, bookId);
});

/// Whether the signed-in user likes a book.
final bookLikedProvider = StreamProvider.autoDispose.family<bool, String>((
  ref,
  bookId,
) {
  final user = ref.watch(signedInUserProvider);
  if (user == null) {
    return Stream.value(false);
  }
  return ref.watch(interactionsRepositoryProvider).watchLiked(user.uid, bookId);
});

/// All users' comments on a book, newest first.
final bookCommentsProvider = StreamProvider.autoDispose
    .family<List<BookComment>, String>((ref, bookId) {
      return ref.watch(interactionsRepositoryProvider).watchComments(bookId);
    });
