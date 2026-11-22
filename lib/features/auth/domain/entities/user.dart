class User {
  final int id;
  final String name;
  final String email;
  final String? category;
  final String? authProvider;
  final bool isGoogleVerified;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.category,
    this.authProvider,
    this.isGoogleVerified = false,
  });
}
