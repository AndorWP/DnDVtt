import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'vtt_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isRegisterMode = false;

  int? _currentUserId;
  String? _currentUsername;
  bool _isLoggingIn = false;

  @override
  void dispose() {
    _codeController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

    Future<void> _handleAuth() async {
      final username = _usernameController.text.trim();
      final password = _passwordController.text;
      if (username.length < 3 || password.length < 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A név legalább 3, a jelszó legalább 6 karakter legyen!'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      setState(() => _isLoggingIn = true);
      final result = _isRegisterMode
          ? await _apiService.register(username, password)
          : await _apiService.login(username, password);

      if (!mounted) return;
      setState(() {
        _isLoggingIn = false;
        if (result.user != null) {
          _currentUserId = (result.user!['id'] as num).toInt();
          _currentUsername = result.user!['username'].toString();
          _passwordController.clear();
        }
      });

      if (result.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.error!), backgroundColor: Colors.red),
        );
      }
    }

    Future<void> _createLobby() async {
    if (_currentUserId == null || _currentUsername == null) return;

    final TextEditingController nameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final String? enteredName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Új Kampány Létrehozása'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: nameController,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Kampány / Szoba neve',
              hintText: 'Pl. A Goblin Barlangja',
              border: OutlineInputBorder(),
            ),
            validator: (value) =>
                (value == null || value.trim().isEmpty) ? 'Adj meg egy szobanevet!' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Mégse'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(nameController.text.trim());
              }
            },
            child: const Text('Létrehozás'),
          ),
        ],
      ),
    );

    if (enteredName == null || enteredName.isEmpty) return;

    final response = await _apiService.createLobby(enteredName);

    if (!mounted) return;

    if (response != null) {
      final String joinCode = response['joinCode'];
      final String lobbyName = response['name'];
      final int? dmId = (response['dmId'] as num?)?.toInt();

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Szoba Létrehozva!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('A(z) "$lobbyName" sikeresen létrejött.'),
              const SizedBox(height: 16),
              const Text('Csatlakozási kód a játékosoknak:'),
              SelectableText(
                joinCode,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  color: Colors.deepPurple,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Bezárás'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => VttScreen(
                      joinCode: joinCode,
                      lobbyName: lobbyName,
                      currentUserId: _currentUserId!,
                      currentUsername: _currentUsername!,
                      dmId: dmId,
                      initialMapUrl: response['mapUrl'],
                      initialGridSize: (response['gridSize'] as num?)?.toDouble() ?? 50.0,
                      initialGridOffsetX: (response['gridOffsetX'] as num?)?.toDouble() ?? 0.0,
                      initialGridOffsetY: (response['gridOffsetY'] as num?)?.toDouble() ?? 0.0,
                    ),
                  ),
                );
              },
              child: const Text('Belépés a szobába'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nem sikerült létrehozni a szobát.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showJoinDialog() {
    if (_currentUserId == null || _currentUsername == null) return;

    _codeController.clear();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Csatlakozás Szobához'),
        content: TextField(
          controller: _codeController,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: '6 karakteres kód',
            hintText: 'Pl. A7B9X2',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Mégse'),
          ),
          ElevatedButton(
            onPressed: () async {
              final code = _codeController.text.trim().toUpperCase();
              if (code.length == 6) {
                final lobbyData = await _apiService.joinLobby(code);

                if (mounted) {
                  Navigator.of(dialogContext).pop();

                  if (lobbyData != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => VttScreen(
                          joinCode: code,
                          lobbyName: lobbyData['name'],
                          currentUserId: _currentUserId!,
                          currentUsername: _currentUsername!,
                          dmId: (lobbyData['dmId'] as num?)?.toInt(),
                          initialMapUrl: lobbyData['mapUrl'],
                          initialGridSize: (lobbyData['gridSize'] as num?)?.toDouble() ?? 50.0,
                          initialGridOffsetX: (lobbyData['gridOffsetX'] as num?)?.toDouble() ?? 0.0,
                          initialGridOffsetY: (lobbyData['gridOffsetY'] as num?)?.toDouble() ?? 0.0,
                        ),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Sikertelen csatlakozás! Helytelen kód.'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              }
            },
            child: const Text('Csatlakozás'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoggedIn = _currentUserId != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('D&D VTT Lobby'),
        centerTitle: true,
        actions: [
          if (isLoggedIn)
            TextButton.icon(
                onPressed: () {
                    _apiService.logout();
                    setState(() {
                      _currentUserId = null;
                      _currentUsername = null;
                    });
                  },
              icon: const Icon(Icons.logout),
              label: Text('Kilépés ($_currentUsername)'),
            ),
        ],
      ),
      body: Center(
        child: SizedBox(
          width: 340,
          child: !isLoggedIn
              ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isRegisterMode ? 'Új fiók létrehozása' : 'Bejelentkezés',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Felhasználónév',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Jelszó (min. 6 karakter)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.lock),
                        ),
                        onSubmitted: (_) => _handleAuth(),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoggingIn ? null : _handleAuth,
                          child: _isLoggingIn
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(_isRegisterMode ? 'Regisztráció' : 'Bejelentkezés'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setState(() => _isRegisterMode = !_isRegisterMode),
                        child: Text(
                          _isRegisterMode
                              ? 'Van már fiókod? Jelentkezz be!'
                              : 'Nincs még fiókod? Regisztrálj!',
                        ),
                      ),
                    ],
                  )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Üdv, $_currentUsername!',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _createLobby,
                        icon: const Icon(Icons.shield),
                        label: const Text('Új Kampány Létrehozása (DM)'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _showJoinDialog,
                        icon: const Icon(Icons.group_add),
                        label: const Text('Csatlakozás Kóddal (Játékos)'),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}