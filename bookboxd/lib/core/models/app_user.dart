/// The signed-in user, as far as book interactions need to know.
/// (The Accounts feature owns the full profile.)
class AppUser {
  final String uid;
  final String username;

  const AppUser({required this.uid, required this.username});

  /// Used when Firebase isn't set up, so the app still works offline.
  static const local = AppUser(uid: 'local-user', username: 'You');
}
