import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bookboxd/app/theme.dart';
import 'package:bookboxd/core/widgets/book_cover.dart';
import 'package:bookboxd/features/book/presentation/book_details_screen.dart';

import 'helpers/fakes.dart';

void main() {
  testWidgets('Home loads its books from the API and shows 2:3 covers', (
    WidgetTester tester,
  ) async {
    // Phone-sized, because ListView doesn't build what's far off screen.
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final api = FakeGoogleBooksApi();
    await pumpApp(tester, api: api);

    expect(find.text('Shelfie'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Popular now'), findsOneWidget);
    // Nothing is hardcoded: the books came from (fake) API calls.
    expect(api.searches, isNotEmpty);
    // The featured card shows the first popular book.
    expect(find.text('Popular right now'), findsOneWidget);
    expect(find.text('Book 0'), findsWidgets);

    final size = tester.getSize(find.byType(BookCover).first);
    expect(size.width / size.height, closeTo(2 / 3, 0.001));
  });

  testWidgets('Tapping a book on Home opens its details', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpApp(tester);
    await tester.tap(find.text('Popular right now'));
    await tester.pumpAndSettle();

    expect(find.byType(BookDetailsScreen), findsOneWidget);
    expect(find.text('Your rating'), findsOneWidget);
  });

  testWidgets('The featured card button toggles when tapped', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Add to shelf'));
    await tester.pump();
    expect(find.text('On your shelf'), findsOneWidget);

    await tester.tap(find.text('On your shelf'));
    await tester.pump();
    expect(find.text('Add to shelf'), findsOneWidget);
  });

  testWidgets('Tapping a tab shows its screen and turns it orange', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    expect(find.text('Find your next book'), findsOneWidget);

    final bar = tester.widget<BottomNavigationBar>(
      find.byType(BottomNavigationBar),
    );
    expect(bar.currentIndex, 1);
    final icon = tester.widget<RichText>(
      find
          .descendant(
            of: find.descendant(
              of: find.byType(BottomNavigationBar),
              matching: find.byIcon(Icons.search),
            ),
            matching: find.byType(RichText),
          )
          .first,
    );
    expect(icon.text.style?.color, AppColors.primary);
  });

  testWidgets('Search shows results and loads the next page on scroll', (
    WidgetTester tester,
  ) async {
    final api = FakeGoogleBooksApi();
    await pumpApp(tester, api: api);
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    final callsBefore = api.searches.length;

    await tester.enterText(find.byKey(const ValueKey('search-field')), 'book');
    // The search waits until typing stops.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(api.searches.length, callsBefore + 1);
    expect(api.searches.last.text, 'book');
    expect(api.startIndexes.last, 0);
    expect(find.text('Author 0'), findsOneWidget);

    // Scrolling to the end loads results 20 to 39.
    await tester.drag(
      find.byKey(const ValueKey('search-results')),
      const Offset(0, -5000),
    );
    await tester.pumpAndSettle();
    expect(api.startIndexes.last, 20);
  });

  testWidgets('Search filters are sent with the query', (
    WidgetTester tester,
  ) async {
    final api = FakeGoogleBooksApi();
    await pumpApp(tester, api: api);
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();

    // A category alone is enough to search.
    await tester.tap(find.text('Category: Any'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fantasy').last);
    await tester.pumpAndSettle();

    expect(api.searches.last.category, 'Fantasy');
    expect(find.text('Category: Fantasy'), findsOneWidget);
    expect(find.text('Author 0'), findsOneWidget);
  });

  testWidgets('Rate, like and comment on a book', (WidgetTester tester) async {
    // Tall, so the whole details page fits without scrolling.
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final api = FakeGoogleBooksApi();
    await tester.pumpWidget(
      withFakes(
        MaterialApp(
          theme: AppTheme.dark,
          home: BookDetailsScreen(book: api.books.first),
        ),
        api,
      ),
    );
    await tester.pumpAndSettle();

    // Details came from the (fake) API.
    expect(find.text('A story about book 0.'), findsOneWidget);
    expect(find.text('No ratings yet'), findsOneWidget);

    // Rate, change the rating, then tap the same star to remove it.
    await tester.tap(find.byKey(const ValueKey('star-4')));
    await tester.pumpAndSettle();
    expect(find.text('Really liked it'), findsOneWidget);
    expect(find.text('1 rating'), findsOneWidget);
    expect(find.text('4.0'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('star-2')));
    await tester.pumpAndSettle();
    expect(find.text('It was OK'), findsOneWidget);
    expect(find.text('2.0'), findsOneWidget);
    expect(find.text('1 rating'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('star-2')));
    await tester.pumpAndSettle();
    expect(find.text('Tap a star to rate'), findsOneWidget);
    expect(find.text('No ratings yet'), findsOneWidget);

    // Like and unlike.
    await tester.tap(find.byKey(const ValueKey('like-button')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('like-button')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);

    // Write a comment.
    expect(find.text('No comments yet. Be the first!'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('comment-field')),
      'Loved the ending!',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('comment-send')));
    await tester.pumpAndSettle();
    expect(find.text('Loved the ending!'), findsOneWidget);
    expect(find.text('No comments yet. Be the first!'), findsNothing);

    // Edit it.
    final menu = find.byKey(const ValueKey('comment-menu-local-1'));
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('edit-comment-field')),
      'Loved the twist!',
    );
    await tester.tap(find.byKey(const ValueKey('save-comment')));
    await tester.pumpAndSettle();
    expect(find.text('Loved the twist!'), findsOneWidget);
    expect(find.text('Loved the ending!'), findsNothing);

    // Delete it.
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Loved the twist!'), findsNothing);
    expect(find.text('No comments yet. Be the first!'), findsOneWidget);
  });

  testWidgets('Theme colors match the design', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Column(
            children: [
              const Text('Plain'),
              ElevatedButton(onPressed: () {}, child: const Text('Elevated')),
              FilledButton(onPressed: () {}, child: const Text('Filled')),
            ],
          ),
        ),
      ),
    );

    // The text style a widget actually ends up with.
    Color? textColor(String label) => tester
        .renderObject<RenderParagraph>(find.text(label))
        .text
        .style
        ?.color;

    expect(textColor('Plain'), AppColors.text);
    expect(textColor('Elevated'), Colors.black);
    expect(textColor('Filled'), Colors.black);
  });

  testWidgets('Home has no layout overflow on a small phone with large text', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await pumpApp(tester);

    expect(tester.takeException(), isNull);
  });
}
