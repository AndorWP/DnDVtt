import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/lobby.dart';
import '../models/token.dart';
import '../config/app_config.dart';

typedef JsonMap = Map<String, dynamic>;
typedef AuthResult = ({JsonMap? user, String? error});

class ApiService {
  String get baseUrl => AppConfig.apiBaseUrl;
  String get serverOrigin => AppConfig.serverOrigin;

  static String? _authToken;
  static String? get authToken => _authToken;

  void logout() {
    _authToken = null;
  }

  Map<String, String> _authHeaders({bool jsonContent = true}) {
    return {
      if (jsonContent) 'Content-Type': 'application/json',
      if (_authToken != null) 'Authorization': 'Bearer $_authToken',
    };
  }

  Future<AuthResult> register(String username, String password) =>
      _authenticate('/auth/register', username, password);

  Future<AuthResult> login(String username, String password) =>
      _authenticate('/auth/login', username, password);

  Future<AuthResult> _authenticate(String path, String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl$path'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as JsonMap;
        _authToken = data['token']?.toString();
        return (user: data, error: null);
      }
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : null;
      final message = (body is Map && body['error'] != null)
          ? body['error'].toString()
          : 'Sikertelen hitelesítés (${response.statusCode}).';
      return (user: null, error: message);
    } catch (e) {
      return (user: null, error: 'Nem sikerült csatlakozni a szerverhez.');
    }
  }

  Future<List<Lobby>?> getUserLobbies() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/lobbies'),
        headers: _authHeaders(jsonContent: false),
      );
      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body) as List<dynamic>;
        return list
            .map((item) => Lobby.fromJson(item as JsonMap))
            .toList();
      }
      return null;
    } catch (e) {
      debugPrint("Hiba a kampányok lekérésekor: $e");
      return null;
    }
  }

  Future<Lobby?> getLobby(String joinCode) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/lobbies/$joinCode'),
        headers: _authHeaders(jsonContent: false),
      );
      if (response.statusCode == 200) {
        return Lobby.fromJson(jsonDecode(response.body) as JsonMap);
      }
      return null;
    } catch (e) {
      debugPrint("Hiba a kampány lekérésekor: $e");
      return null;
    }
  }

  Future<Lobby?> createLobby(String name) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/lobbies'),
        headers: _authHeaders(),
        body: jsonEncode({'name': name}),
      );
      if (response.statusCode == 200) {
        return Lobby.fromJson(jsonDecode(response.body) as JsonMap);
      }
      return null;
    } catch (e) {
      debugPrint("Hiba szoba létrehozásakor: $e");
      return null;
    }
  }

  Future<Lobby?> joinLobby(String joinCode) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/lobbies/join/$joinCode'),
        headers: _authHeaders(jsonContent: false),
      );
      if (response.statusCode == 200) {
        return Lobby.fromJson(jsonDecode(response.body) as JsonMap);
      }
      return null;
    } catch (e) {
      debugPrint("Hiba csatlakozáskor: $e");
      return null;
    }
  }

  Future<Lobby?> renameLobby(int lobbyId, String newName) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/lobbies/$lobbyId'),
        headers: _authHeaders(),
        body: jsonEncode({'name': newName}),
      );
      if (response.statusCode == 200) {
        return Lobby.fromJson(jsonDecode(response.body) as JsonMap);
      }
      return null;
    } catch (e) {
      debugPrint("Hiba kampány átnevezésekor: $e");
      return null;
    }
  }

  Future<bool> deleteLobby(int lobbyId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/lobbies/$lobbyId'),
        headers: _authHeaders(jsonContent: false),
      );
      return response.statusCode == 204 || response.statusCode == 200;
    } catch (e) {
      debugPrint("Hiba kampány törlésekor: $e");
      return false;
    }
  }

  Future<bool> leaveLobby(int lobbyId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/lobbies/$lobbyId/leave'),
        headers: _authHeaders(jsonContent: false),
      );
      return response.statusCode == 204 || response.statusCode == 200;
    } catch (e) {
      debugPrint("Hiba kampányból kilépéskor: $e");
      return false;
    }
  }

  Future<List<dynamic>?> getLobbyTokens(String joinCode) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/lobbies/$joinCode/tokens'),
        headers: _authHeaders(jsonContent: false),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print("Hiba a tokenek lekérésekor: $e");
      return null;
    }
  }

  Future<Token?> createToken(String joinCode, Token token) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/lobbies/$joinCode/tokens'),
        headers: _authHeaders(),
        body: jsonEncode(token.toJson()),
      );
      if (response.statusCode == 200) {
        return Token.fromJson(jsonDecode(response.body));
      }
      return null;
    } catch (e) {
      print("Hiba token létrehozáskor: $e");
      return null;
    }
  }

  Future<Token?> updateToken(String joinCode, Token token) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/lobbies/$joinCode/tokens/${token.id}'),
        headers: _authHeaders(),
        body: jsonEncode(token.toJson()),
      );
      if (response.statusCode == 200) {
        return Token.fromJson(jsonDecode(response.body));
      }
      return null;
    } catch (e) {
      print("Hiba token módosításkor: $e");
      return null;
    }
  }

  Future<bool> deleteToken(String joinCode, String tokenId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/lobbies/$joinCode/tokens/$tokenId'),
        headers: _authHeaders(jsonContent: false),
      );
      return response.statusCode == 204 || response.statusCode == 200;
    } catch (e) {
      print("Hiba token törléskor: $e");
      return false;
    }
  }

  Future<String?> uploadLobbyMap(String joinCode, Uint8List fileBytes, String fileName) async {
    try {
      final uri = Uri.parse('$baseUrl/lobbies/$joinCode/map');
      final request = http.MultipartRequest('POST', uri);
      if (_authToken != null) {
        request.headers['Authorization'] = 'Bearer $_authToken';
      }
      request.files.add(
        http.MultipartFile.fromBytes('file', fileBytes, filename: fileName),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['mapUrl']?.toString();
      }
      return null;
    } catch (e) {
      print("Hiba térkép feltöltéskor: $e");
      return null;
    }
  }

  Future<bool> clearLobbyMap(String joinCode) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/lobbies/$joinCode/map'),
        headers: _authHeaders(jsonContent: false),
      );
      return response.statusCode == 200;
    } catch (e) {
      print("Hiba térkép törlésekor: $e");
      return false;
    }
  }

  Future<bool> updateLobbyGrid(String joinCode, double gridSize, double offsetX, double offsetY) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/lobbies/$joinCode/grid'),
        headers: _authHeaders(),
        body: jsonEncode({
          'gridSize': gridSize,
          'gridOffsetX': offsetX,
          'gridOffsetY': offsetY,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      print("Hiba rács mentésekor: $e");
      return false;
    }
  }
}