abstract final class AppConfig {
  static const name = 'NOVA';
  static const apiUrl = String.fromEnvironment(
    'NOVA_API_URL',
    defaultValue: 'https://dummyjson.com/',
  );
  static const timeout = Duration(seconds: 15);
}
