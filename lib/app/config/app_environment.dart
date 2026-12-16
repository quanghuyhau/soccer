/// Supported deployment environments matching build flavors / dart-defines.
enum AppEnvironment {
  sit,
  uat,
  pilot,
  production;

  static AppEnvironment fromValue(String raw) {
    final normalized = raw.trim().toLowerCase();
    return AppEnvironment.values.firstWhere(
      (env) => env.name == normalized,
      orElse: () => throw ArgumentError(
        'Unknown AppEnvironment value: "$raw". '
        'Expected one of: ${AppEnvironment.values.map((e) => e.name).join(', ')}.',
      ),
    );
  }

  bool get isProduction => this == AppEnvironment.production;
}
