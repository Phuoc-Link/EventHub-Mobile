abstract final class ApiEndpoints {
  static const login = '/login';
  static const register = '/register';
  static const logout = '/logout';
  static const me = '/me';
  static const events = '/events';
  static const placesAutocomplete = '/places/autocomplete';
  static const myEvents = '$me/events';
  static const myRegistrations = '$me/registrations';
  static const notifications = '/notifications';
  static const notificationUnreadCount = '$notifications/unread-count';
  static const notificationsReadAll = '$notifications/read-all';

  static String event(int id) => '$events/$id';
  static String notificationRead(int id) => '$notifications/$id/read';
  static String scheduleRegistration(int scheduleId) =>
      '/schedules/$scheduleId/registration';
  static String scheduleParticipants(int scheduleId) =>
      '/schedules/$scheduleId/registrations';
}
