/// Normalizes and validates LiveKit server URLs from the backend.
class LiveKitUrl {
  LiveKitUrl._();

  /// Ensures a WebSocket URL (wss/ws) suitable for [Room.connect].
  static String normalize(String raw) {
    var url = raw.trim();
    if (url.isEmpty) return url;

    if (url.startsWith('https://')) {
      url = 'wss://${url.substring(8)}';
    } else if (url.startsWith('http://')) {
      url = 'ws://${url.substring(7)}';
    } else if (!url.startsWith('ws://') && !url.startsWith('wss://')) {
      url = 'wss://$url';
    }

    // Strip trailing slash (LiveKit expects host root, not path)
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }

    return url;
  }

  /// Returns a user-facing error, or null if the URL may work on a physical device.
  static String? deviceReachabilityError(String wsUrl) {
    final uri = Uri.tryParse(wsUrl);
    if (uri == null || uri.host.isEmpty) {
      return 'Invalid LiveKit server URL from backend.';
    }

    final host = uri.host.toLowerCase();
    if (host == 'localhost' || host == '127.0.0.1' || host == '0.0.0.0') {
      return 'LiveKit URL is "$host" — your phone cannot reach the server on this PC.\n'
          'Set LIVEKIT_URL on the backend to a public wss:// address '
          '(LiveKit Cloud, or ngrok/tunnel to port 7880).';
    }

    return null;
  }
}
