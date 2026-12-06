# Shelfie (bookboxd)

A Letterboxd-style Android app for books, built with Flutter.

## Run it

```bash
flutter pub get
flutter run
```

Book data comes from the [Google Books API](https://developers.google.com/books/docs/v1/using).
It works without a key, but the daily quota is small. To use a key without
putting it in Git:

```bash
cp dart_defines.example.json dart_defines.json   # git-ignored; paste your key
flutter run --dart-define-from-file=dart_defines.json
```

## Firebase (ratings, comments, likes)

Without Firebase the app still runs: ratings, comments and likes are kept
in memory and disappear when the app closes. To store them in Firestore:

1. Create a Firebase project and enable **Cloud Firestore** and, under
   Authentication, the **Anonymous** sign-in provider (used as a temporary
   account until login is merged; see `useTemporaryAccount` in
   `lib/app/constants.dart`).
2. Run `flutterfire configure` in this folder and pick Android. It adds
   `android/app/google-services.json` (git-ignored) and the Gradle plugin.
3. Paste `firestore.rules` into Firestore → Rules, and create the index in
   `firestore.indexes.json` (Firestore also shows a link to create it the
   first time comments load).

## Code layout

```
lib/
  app/            theme, constants, bottom-nav shell
  core/
    models/       Book, BookSnapshot, BookStats, BookComment, AppUser
    services/     google_books_api.dart, open_library_api.dart
    widgets/      BookCover, star ratings, empty / error states
    providers.dart  shared Riverpod providers (APIs, current user)
  features/
    home/         dynamic home page (Popular + category rows)
    book/         book details, ratings, likes, comments
      data/       Firestore and in-memory repositories
    search/       search with filters and pagination
```

## Tests

```bash
flutter test
```

The tests use fake APIs and the in-memory repository, so they need no
network or Firebase.
