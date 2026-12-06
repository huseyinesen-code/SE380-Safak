// Placeholder name: change it here and it updates everywhere.
const String appName = 'Shelfie';

// Google Books API key. Pass it at build time so it never lands in Git:
//   flutter run --dart-define=GOOGLE_BOOKS_API_KEY=your_key
// or copy dart_defines.example.json to dart_defines.json (git-ignored) and run
//   flutter run --dart-define-from-file=dart_defines.json
// The API also works without a key, just with a smaller daily quota.
const String googleBooksApiKey = String.fromEnvironment('GOOGLE_BOOKS_API_KEY');

// Ratings, comments and likes need a signed-in user. Until the Accounts
// feature (login / sign up) is merged, the app signs in with a temporary
// anonymous Firebase account. Set this to false once real login exists.
const bool useTemporaryAccount = true;

// Categories for the Search filter. They are sent as `subject:` queries.
const List<String> bookCategories = [
  'Fiction',
  'Science Fiction',
  'Fantasy',
  'Mystery',
  'Romance',
  'History',
  'Biography',
  'Philosophy',
  'Poetry',
  'Science',
];

// The category rows on the Home screen, in order.
const List<String> homeCategories = [
  'Fiction',
  'Science Fiction',
  'Fantasy',
  'Mystery',
  'History',
];

// Languages for the Search filter: ISO code -> name.
const Map<String, String> searchLanguages = {
  'en': 'English',
  'tr': 'Turkish',
  'de': 'German',
  'fr': 'French',
  'es': 'Spanish',
  'it': 'Italian',
};
