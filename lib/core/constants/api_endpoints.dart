abstract final class ApiEndpoints {
  static const login = '/login';
  static const register = '/register';
  static const logout = '/logout';
  static const me = '/me';
  static const events = '/events';

  static String event(int id) => '$events/$id';
}
