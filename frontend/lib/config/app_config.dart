import 'package:flutter/foundation.dart';

class AppConfig {
  static const String _envServerUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: '',
  );


  // alap server origin, perjel nélkül a végén pl http://localhost:8080
  static String get serverOrigin {
    if (_envServerUrl.isNotEmpty) {
      return _envServerUrl.replaceFirst(RegExp(r'/+$'), '');
    }

    
    //az android emulátor 10.0.2.2 hostot használ localhost helyett
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }

    return 'http://localhost:8080';
  }

  /// REST API alap url, pl http://localhost:8080/api
  static String get apiBaseUrl => '$serverOrigin/api';

  /// STOMP WebSocket URL, automatikusan átvált http->ws and https->wss
  static String get wsUrl {
    final uri = Uri.parse(serverOrigin);
    final wsScheme = uri.scheme == 'https' ? 'wss' : 'ws';
    return uri.replace(scheme: wsScheme, path: '${uri.path}/ws-vtt').toString();
  }
}