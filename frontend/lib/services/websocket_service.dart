import 'dart:convert';
import 'package:dnd_vtt_client/config/app_config.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';
import 'api_service.dart';

class WebSocketService {
  StompClient? _stompClient;
  // Csatlakozás a szerverhez és feliratkozás a szoba csatornájára
  void connect({
    required String joinCode,
    required Function(Map<String, dynamic>) onMessageReceived,
  }) {
      final token = ApiService.authToken;

    _stompClient = StompClient(
      config: StompConfig(
        url: AppConfig.wsUrl,
        stompConnectHeaders: token != null
        ? {'Authorization' : 'Bearer $token'}
        : const {},
        onConnect: (StompFrame frame) {
          print('STOMP WebSocket sikeresen csatlakozva!');

            // Publikus szoba csatorna
          _stompClient?.subscribe(
            destination: '/topic/lobby/$joinCode',
            callback: (frame) {
              if (frame.body != null) {
                onMessageReceived(jsonDecode(frame.body!));
              }
            },
          );
          // Privát felhasználói csatorna (pl. DM titkos dobásokhoz)
          _stompClient?.subscribe(
            destination: '/user/queue/lobby/$joinCode',
            callback: (frame) {
              if (frame.body != null) {
                onMessageReceived(jsonDecode(frame.body!));
              }
            },
          );

          // Feliratkozás a specifikus szoba csatornájára: /topic/lobby/{joinCode}
          _stompClient?.subscribe(
            destination: '/topic/lobby/$joinCode',
            callback: (frame) {
              if (frame.body != null) {
                final data = jsonDecode(frame.body!);
                onMessageReceived(data);
              }
            },
          );
        },
        onWebSocketError: (dynamic error) => print('WebSocket hiba: $error'),
        onStompError: (StompFrame frame) => print('STOMP hiba: ${frame.body}'),
      ),
      );

    _stompClient?.activate();
  }

  // Üzenet küldése a szerver felé: /app/lobby/{joinCode}/send
  void sendMessage(String joinCode, String sender, String content, {String type = 'CHAT'}) {
    if (_stompClient != null && _stompClient!.isActive) {
      _stompClient?.send(
        destination: '/app/lobby/$joinCode/send',
        body: jsonEncode({
          'sender': sender,
          'content': content,
          'type': type,
        }),
      );
    } else {
      print('WebSocket nincs aktív állapotban!');
    }
  }

  // Kapcsolat bontása kilépéskor
  void disconnect() {
    _stompClient?.deactivate();
  }

    void sendDiceRoll({
    required String joinCode,
    required String sender,
    required int sides,
    int count = 1,
    int modifier = 0,
    String? label,
    bool secret = false,
  }) {
    final payload = jsonEncode({
      'sides': sides,
      'count': count,
      'modifier': modifier,
      'label': label,
      'secret': secret,
    });
    sendMessage(joinCode, sender, payload, type: 'DICE_ROLL');
  }
  
}