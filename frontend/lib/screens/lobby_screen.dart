import 'package:flutter/material.dart';
import '../models/lobby.dart';
import '../services/api_service.dart';
import '../widgets/lobby_manager_view.dart';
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

  List<Lobby> _lobbies = [];
  bool _isLoadingLobbies = false;
  String? _lobbiesError;

  @override
  void dispose() {
    _codeController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadUserLobbies() async {
    if (_currentUserId == null) return;
    setState(() {
      _isLoadingLobbies = true;
      _lobbiesError = null;
    });

    final fetched = await _apiService.getUserLobbies();
    if (!mounted) return;

    setState(() {
      _isLoadingLobbies = false;
      if (fetched != null) {
        _lobbies = fetched;
      } else {
        _lobbiesError = 'Nem sikerült betölteni a kampányokat az adatbázisból.';
      }
    });
  }

  Future<void> _enterLobby(Lobby lobby, {bool refreshLatest = true}) async {
    if (_currentUserId == null || _currentUsername == null) return;

    Lobby targetLobby = lobby;
    if (refreshLatest) {
      final latest = await _apiService.getLobby(lobby.joinCode);
      if (!mounted) return;
      if (latest != null) {
        targetLobby = latest;
      }
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VttScreen(
          joinCode: targetLobby.joinCode,
          lobbyName: targetLobby.name,
          currentUserId: _currentUserId!,
          currentUsername: _currentUsername!,
          dmId: targetLobby.dmId,
          initialMapUrl: targetLobby.mapUrl,
          initialGridSize: targetLobby.gridSize,
          initialGridOffsetX: targetLobby.gridOffsetX,
          initialGridOffsetY: targetLobby.gridOffsetY,
        ),
      ),
    );

    if (mounted && _currentUserId != null) {
      await _loadUserLobbies();
    }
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

    if (result.user != null) {
      await _loadUserLobbies();
    } else if (result.error != null) {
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
    nameController.dispose();

    if (enteredName == null || enteredName.isEmpty) return;

    final createdLobby = await _apiService.createLobby(enteredName);

    if (!mounted) return;

    if (createdLobby != null) {
      await _loadUserLobbies();
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Kampány Létrehozva!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('A(z) "${createdLobby.name}" sikeresen létrejött.'),
              const SizedBox(height: 16),
              const Text('Csatlakozási kód a játékosoknak:'),
              SelectableText(
                createdLobby.joinCode,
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
                _enterLobby(createdLobby, refreshLatest: false);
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
        title: const Text('Csatlakozás Kampányhoz'),
        content: TextField(
          controller: _codeController,
          autofocus: true,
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
                final joinedLobby = await _apiService.joinLobby(code);

                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }

                if (!mounted) return;

                if (joinedLobby != null) {
                  await _loadUserLobbies();
                  if (mounted) {
                    _enterLobby(joinedLobby, refreshLatest: false);
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Sikertelen csatlakozás! Helytelen kód.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Csatlakozás'),
          ),
        ],
      ),
    );
  }

  Future<void> _renameLobby(Lobby lobby) async {
    final controller = TextEditingController(text: lobby.name);
    final formKey = GlobalKey<FormState>();

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kampány átnevezése'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Új kampánynév',
              border: OutlineInputBorder(),
            ),
            validator: (value) =>
                (value == null || value.trim().isEmpty) ? 'Add meg az új nevet!' : null,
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
                Navigator.of(dialogContext).pop(controller.text.trim());
              }
            },
            child: const Text('Mentés'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (newName == null || newName == lobby.name) return;

    final updated = await _apiService.renameLobby(lobby.id, newName);
    if (!mounted) return;

    if (updated != null) {
      await _loadUserLobbies();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kampány átnevezve: ${updated.name}')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nem sikerült átnevezni a kampányt.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteLobby(Lobby lobby) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kampány törlése'),
        content: Text(
          'Biztosan véglegesen törlöd a(z) "${lobby.name}" kampányt és az összes hozzá tartozó karaktert?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Mégse'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Törlés'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final success = await _apiService.deleteLobby(lobby.id);
    if (!mounted) return;

    if (success) {
      await _loadUserLobbies();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('A(z) "${lobby.name}" kampány törölve lett.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nem sikerült törölni a kampányt.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _leaveLobby(Lobby lobby) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kilépés a kampányból'),
        content: Text(
          'Biztosan kilépsz a(z) "${lobby.name}" kampányból? Később a kóddal (${lobby.joinCode}) újra csatlakozhatsz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Mégse'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Kilépés'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final success = await _apiService.leaveLobby(lobby.id);
    if (!mounted) return;

    if (success) {
      await _loadUserLobbies();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kiléptél a(z) "${lobby.name}" kampányból.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nem sikerült kilépni a kampányból.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoggedIn = _currentUserId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isLoggedIn ? 'D&D VTT - Lobby Manager' : 'D&D VTT Lobby'),
        centerTitle: true,
        actions: [
          if (isLoggedIn)
            TextButton.icon(
              onPressed: () {
                _apiService.logout();
                setState(() {
                  _currentUserId = null;
                  _currentUsername = null;
                  _lobbies = [];
                  _lobbiesError = null;
                });
              },
              icon: const Icon(Icons.logout),
              label: Text('Kilépés ($_currentUsername)'),
            ),
        ],
      ),
      body: !isLoggedIn
          ? Center(
              child: SizedBox(
                width: 340,
                child: Column(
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
                ),
              ),
            )
          : LobbyManagerView(
              currentUserId: _currentUserId!,
              currentUsername: _currentUsername!,
              serverOrigin: _apiService.serverOrigin,
              lobbies: _lobbies,
              isLoading: _isLoadingLobbies,
              errorMessage: _lobbiesError,
              onRefresh: _loadUserLobbies,
              onCreateLobby: _createLobby,
              onJoinByCode: _showJoinDialog,
              onEnterLobby: (lobby) => _enterLobby(lobby),
              onRenameLobby: _renameLobby,
              onDeleteLobby: _deleteLobby,
              onLeaveLobby: _leaveLobby,
            ),
    );
  }
}
