/// Shared configuration for the tiny sync server embedded in the admin app.
///
/// The customer app connects to this server to push new tickets and to pull
/// their latest validation status. The token is only a demo shared secret so
/// random clients on the same network cannot modify tickets; it is not a
/// substitute for a production authentication system.
abstract final class CineGoSync {
  static const int port = 8080;

  /// UDP port used so the customer app can find the admin phone automatically.
  static const int discoveryPort = 8087;
  static const String token = 'CINEGO-DEMO-2026';
}
