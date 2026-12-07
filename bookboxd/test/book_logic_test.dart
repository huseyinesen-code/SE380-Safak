import 'package:flutter_test/flutter_test.dart';

import 'package:bookboxd/core/models/app_user.dart';
import 'package:bookboxd/core/models/book.dart';
import 'package:bookboxd/core/services/google_books_api.dart';
import 'package:bookboxd/core/utils/text_utils.dart';
import 'package:bookboxd/features/book/data/local_interactions_repository.dart';
import 'package:bookboxd/features/search/search_pager.dart';

import 'helpers/fakes.dart';

void main() {
  group('Book.fromGoogleVolume', () {
    final book = Book.fromGoogleVolume({
      'id': 'abc123',
      'volumeInfo': {
        'title': ' Dune ',
        'authors': ['Frank Herbert'],
        'publishedDate': '1965-08-01',
        'description': '<p>Set on the desert planet <b>Arrakis</b>.</p>'
            '<p>Spice &amp; sand.</p>',
        'pageCount': 0,
        'categories': ['Fiction / Science Fiction / General'],
        'industryIdentifiers': [
          {'type': 'ISBN_10', 'identifier': '0441013597'},
          {'type': 'ISBN_13', 'identifier': '9780441013593'},
        ],
        'imageLinks': {
          'thumbnail':
              'http://books.google.com/books/content?id=abc123&zoom=1&edge=curl',
        },
      },
    });

    test('reads the basic fields', () {
      expect(book.id, 'abc123');
      expect(book.title, 'Dune');
      expect(book.authorsText, 'Frank Herbert');
      expect(book.year, '1965');
      expect(book.isbn, '9780441013593');
    });

    test('cleans up the API quirks', () {
      expect(book.description, 'Set on the desert planet Arrakis.\n\nSpice & sand.');
      expect(book.pageCount, isNull); // 0 means unknown.
      expect(book.categories, ['Fiction', 'Science Fiction']);
      expect(
        book.thumbnailUrl,
        'https://books.google.com/books/content?id=abc123&zoom=1',
      );
    });

    test('snapshot keeps what Firestore needs', () {
      final map = book.toSnapshot().toMap();
      final back = BookSnapshot.fromMap(map);
      expect(back.id, 'abc123');
      expect(back.title, 'Dune');
      expect(back.authors, ['Frank Herbert']);
      expect(back.coverUrl, book.thumbnailUrl);
    });
  });

  group('BookSearchQuery.toQ', () {
    test('builds title, author and ISBN searches', () {
      expect(
        const BookSearchQuery(text: 'the hobbit', field: SearchField.title).toQ(),
        'intitle:the intitle:hobbit',
      );
      expect(
        const BookSearchQuery(text: 'le guin', field: SearchField.author).toQ(),
        'inauthor:le inauthor:guin',
      );
      expect(
        const BookSearchQuery(text: '978-0-441-01359-3', field: SearchField.isbn)
            .toQ(),
        'isbn:9780441013593',
      );
    });

    test('adds the category as a subject', () {
      expect(
        const BookSearchQuery(text: 'dune', category: 'Science Fiction').toQ(),
        'dune subject:"science fiction"',
      );
      expect(const BookSearchQuery(category: 'Fantasy').toQ(), 'subject:fantasy');
      expect(const BookSearchQuery().isEmpty, isTrue);
      expect(const BookSearchQuery(category: 'Fantasy').isEmpty, isFalse);
    });
  });

  test('htmlToPlainText decodes entities and line breaks', () {
    expect(htmlToPlainText('A&nbsp;&quot;b&quot;<br>c &#39;d&#39;'), 'A "b"\nc \'d\'');
    expect(htmlToPlainText('&amp;lt;'), '&lt;');
  });

  group('LocalInteractionsRepository', () {
    const alice = AppUser(uid: 'alice', username: 'Alice');
    const bob = AppUser(uid: 'bob', username: 'Bob');
    const book = BookSnapshot(id: 'b1', title: 'Book One');

    test('keeps one rating per user and a correct average', () async {
      final repo = LocalInteractionsRepository();
      await repo.setRating(alice, book, 5);
      await repo.setRating(bob, book, 2);
      await repo.setRating(alice, book, 3); // Changed, not added.

      var stats = await repo.watchStats('b1').first;
      expect(stats.ratingCount, 2);
      expect(stats.averageRating, 2.5);
      expect(await repo.watchMyRating('alice', 'b1').first, 3);

      await repo.removeRating(alice, 'b1');
      stats = await repo.watchStats('b1').first;
      expect(stats.ratingCount, 1);
      expect(stats.averageRating, 2);
      expect(await repo.watchMyRating('alice', 'b1').first, isNull);
      await expectLater(repo.setRating(alice, book, 6), throwsArgumentError);
    });

    test('counts likes once per user', () async {
      final repo = LocalInteractionsRepository();
      await repo.setLiked(alice, book, true);
      await repo.setLiked(alice, book, true);
      await repo.setLiked(bob, book, true);
      expect((await repo.watchStats('b1').first).likeCount, 2);

      await repo.setLiked(alice, book, false);
      expect((await repo.watchStats('b1').first).likeCount, 1);
      expect(await repo.watchLiked('alice', 'b1').first, isFalse);
    });

    test('adds, edits and deletes comments, newest first', () async {
      final repo = LocalInteractionsRepository();
      await repo.addComment(alice, book, 'First');
      await repo.addComment(bob, book, 'Second');

      var comments = await repo.watchComments('b1').first;
      expect(comments.map((c) => c.text), ['Second', 'First']);
      expect((await repo.watchStats('b1').first).commentCount, 2);

      await repo.editComment(comments.last, 'First, edited');
      comments = await repo.watchComments('b1').first;
      expect(comments.last.text, 'First, edited');

      await repo.deleteComment(comments.first);
      comments = await repo.watchComments('b1').first;
      expect(comments.map((c) => c.username), ['Alice']);
      expect((await repo.watchStats('b1').first).commentCount, 1);
    });

    test('lists the most-rated books', () async {
      final repo = LocalInteractionsRepository();
      const other = BookSnapshot(id: 'b2', title: 'Book Two');
      await repo.setRating(alice, book, 4);
      await repo.setRating(alice, other, 4);
      await repo.setRating(bob, other, 5);

      final top = await repo.mostRatedBooks();
      expect(top.map((b) => b.id), ['b2', 'b1']);
    });
  });

  group('BookSearchPager', () {
    test('loads pages of 20 until the results run out', () async {
      final api = FakeGoogleBooksApi();
      final pager = BookSearchPager(api);
      addTearDown(pager.dispose);

      await pager.search(const BookSearchQuery(text: 'book'));
      expect(pager.books.length, 20);
      expect(pager.hasMore, isTrue);

      await pager.loadMore();
      await pager.loadMore();
      expect(pager.books.length, 45);
      expect(pager.hasMore, isFalse);
      expect(api.startIndexes, [0, 20, 40]);

      await pager.loadMore(); // Nothing left: no extra call.
      expect(api.startIndexes.length, 3);
    });

    test('an empty query clears the results without calling the API', () async {
      final api = FakeGoogleBooksApi();
      final pager = BookSearchPager(api);
      addTearDown(pager.dispose);

      await pager.search(const BookSearchQuery(text: 'book'));
      await pager.search(const BookSearchQuery(text: '  '));
      expect(pager.books, isEmpty);
      expect(api.searches.length, 1);
    });
  });
}
