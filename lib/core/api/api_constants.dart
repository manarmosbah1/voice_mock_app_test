class ApiConstants {
  // ─── Backend ────────────────────────────────────────────────────────────────
  /// Production backend (no trailing slash)
  static const String baseUrl =
      'https://omni-backend.mohamed-rabiee.tech/v1';

  // ─── Supabase ────────────────────────────────────────────────────────────────
  static const String supabaseUrl = 'https://wtcgejudonztjtdishft.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Ind0Y2dlanVkb256dGp0ZGlzaGZ0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjUwMzIyNTcsImV4cCI6MjA4MDYwODI1N30.IYHcQ6mR09hIce8xv9__wkC8SVo2wr-2_8v22HWYm5I';

  // ─── Endpoints ───────────────────────────────────────────────────────────────
  /// No trailing slash — backend returns 307 if present (breaks POST via Dio/ngrok).
  static const String interactions = '/interactions';
  static const String agents = '/agents';
  static const String dashboard = '/supervisors/me/dashboard';

  static String interaction(String id) => '/interactions/$id';
}
