abstract final class ApiEndpoints {
  static const login = '/login';
  static const register = '/register';
  static const logout = '/logout';
  static const me = '/me';
  static const events = '/events';
  static const placesAutocomplete = '/places/autocomplete';
  static const myEvents = '$me/events';
  static const myRegistrations = '$me/registrations';

  static String event(int id) => '$events/$id';
  static String scheduleRegistration(int scheduleId) =>
      '/schedules/$scheduleId/registration';
  static String scheduleParticipants(int scheduleId) =>
      '/schedules/$scheduleId/registrations';
}
