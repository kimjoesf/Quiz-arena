// App settings that change between dev and prod builds.
// Pick one when building:  flutter run --dart-define=ENV=prod
// (no ENV given means dev). Screens and view-models never hard-code these.
class Env {
  const Env({
    required this.name,
    required this.baseUrl,
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.minRequestGap,
    required this.defaultHeaders,
  });

  final String name;
  final String baseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;

  // Open Trivia DB allows one request every 5 seconds per IP address.
  final Duration minRequestGap;
  final Map<String, String> defaultHeaders;

  bool get isDev => name == 'dev';

  static const dev = Env(
    name: 'dev',
    baseUrl: 'https://opentdb.com',
    connectTimeout: Duration(seconds: 15),
    receiveTimeout: Duration(seconds: 15),
    minRequestGap: Duration(seconds: 5),
    defaultHeaders: {'Accept': 'application/json'},
  );

  static const prod = Env(
    name: 'prod',
    baseUrl: 'https://opentdb.com',
    connectTimeout: Duration(seconds: 10),
    receiveTimeout: Duration(seconds: 10),
    minRequestGap: Duration(seconds: 5),
    defaultHeaders: {'Accept': 'application/json'},
  );

  /// Reads --dart-define=ENV=... at build time.
  static Env fromDefine() {
    const name = String.fromEnvironment('ENV', defaultValue: 'dev');
    return name == 'prod' ? prod : dev;
  }
}
