import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/lobby.dart';

enum LobbyRoleFilter { all, dm, player }

class LobbyManagerView extends StatefulWidget {
  final int currentUserId;
  final String currentUsername;
  final String serverOrigin;
  final List<Lobby> lobbies;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRefresh;
  final VoidCallback onCreateLobby;
  final VoidCallback onJoinByCode;
  final Future<void> Function(Lobby lobby) onEnterLobby;
  final Future<void> Function(Lobby lobby) onRenameLobby;
  final Future<void> Function(Lobby lobby) onDeleteLobby;
  final Future<void> Function(Lobby lobby) onLeaveLobby;

  const LobbyManagerView({
    super.key,
    required this.currentUserId,
    required this.currentUsername,
    required this.serverOrigin,
    required this.lobbies,
    required this.isLoading,
    this.errorMessage,
    required this.onRefresh,
    required this.onCreateLobby,
    required this.onJoinByCode,
    required this.onEnterLobby,
    required this.onRenameLobby,
    required this.onDeleteLobby,
    required this.onLeaveLobby,
  });

  @override
  State<LobbyManagerView> createState() => _LobbyManagerViewState();
}

class _LobbyManagerViewState extends State<LobbyManagerView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  LobbyRoleFilter _filter = LobbyRoleFilter.all;
  int? _enteringLobbyId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String? _resolveMapUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.isEmpty) return null;
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    return '${widget.serverOrigin}$rawUrl';
  }

  Future<void> _copyJoinCode(String joinCode) async {
    await Clipboard.setData(ClipboardData(text: joinCode));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Csatlakozási kód másolva: $joinCode'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleEnter(Lobby lobby) async {
    if (_enteringLobbyId != null) return;
    setState(() => _enteringLobbyId = lobby.id);
    try {
      await widget.onEnterLobby(lobby);
    } finally {
      if (mounted) {
        setState(() => _enteringLobbyId = null);
      }
    }
  }

  List<Lobby> get _filteredLobbies {
    final query = _searchQuery.trim().toLowerCase();
    return widget.lobbies.where((lobby) {
      final isDm = lobby.isDm(widget.currentUserId);
      if (_filter == LobbyRoleFilter.dm && !isDm) return false;
      if (_filter == LobbyRoleFilter.player && isDm) return false;

      if (query.isEmpty) return true;
      return lobby.name.toLowerCase().contains(query) ||
          lobby.joinCode.toLowerCase().contains(query) ||
          (lobby.dmUsername?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final dmCount = widget.lobbies.where((l) => l.isDm(widget.currentUserId)).length;
    final playerCount = widget.lobbies.length - dmCount;
    final filtered = _filteredLobbies;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              const SizedBox(height: 16),
              _buildSearchAndFilters(dmCount, playerCount),
              const SizedBox(height: 16),
              Expanded(child: _buildBody(context, filtered)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Üdv, ${widget.currentUsername}!',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              'Kampányok kezelése (${widget.lobbies.length} mentett kampány)',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[700],
                  ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: widget.onCreateLobby,
              icon: const Icon(Icons.add),
              label: const Text('Új Kampány (DM)'),
            ),
            OutlinedButton.icon(
              onPressed: widget.onJoinByCode,
              icon: const Icon(Icons.group_add),
              label: const Text('Csatlakozás Kóddal'),
            ),
            IconButton(
              onPressed: widget.isLoading ? null : widget.onRefresh,
              tooltip: 'Kampányok frissítése',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchAndFilters(int dmCount, int playerCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Keresés kampánynév, kód vagy DM alapján...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (value) => setState(() => _searchQuery = value),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text('Összes (${widget.lobbies.length})'),
              selected: _filter == LobbyRoleFilter.all,
              onSelected: (_) => setState(() => _filter = LobbyRoleFilter.all),
            ),
            ChoiceChip(
              label: Text('Saját kampányok / DM ($dmCount)'),
              selected: _filter == LobbyRoleFilter.dm,
              onSelected: (_) => setState(() => _filter = LobbyRoleFilter.dm),
            ),
            ChoiceChip(
              label: Text('Játékosként ($playerCount)'),
              selected: _filter == LobbyRoleFilter.player,
              onSelected: (_) => setState(() => _filter = LobbyRoleFilter.player),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, List<Lobby> filtered) {
    if (widget.isLoading && widget.lobbies.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.errorMessage != null && widget.lobbies.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(
                widget.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: widget.onRefresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Újrapróbálkozás'),
              ),
            ],
          ),
        ),
      );
    }

    if (widget.lobbies.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shield_outlined, size: 52, color: Colors.deepPurple.shade300),
                  const SizedBox(height: 12),
                  const Text(
                    'Még nincs egyetlen kampányod sem',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Hozz létre egy új kampányt DM-ként, vagy csatlakozz egy meglévőhöz a 6 karakteres kóddal.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: widget.onCreateLobby,
                        icon: const Icon(Icons.shield),
                        label: const Text('Új Kampány Létrehozása'),
                      ),
                      OutlinedButton.icon(
                        onPressed: widget.onJoinByCode,
                        icon: const Icon(Icons.group_add),
                        label: const Text('Csatlakozás Kóddal'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (filtered.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off, size: 48, color: Colors.grey),
              const SizedBox(height: 8),
              const Text('Nincs a szűrésnek megfelelő kampány.'),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                    _filter = LobbyRoleFilter.all;
                  });
                },
                child: const Text('Szűrők törlése'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => widget.onRefresh(),
      child: ListView.separated(
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _buildLobbyCard(context, filtered[index]),
      ),
    );
  }

  Widget _buildLobbyCard(BuildContext context, Lobby lobby) {
    final isDm = lobby.isDm(widget.currentUserId);
    final isEntering = _enteringLobbyId == lobby.id;
    final resolvedMapUrl = _resolveMapUrl(lobby.mapUrl);

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _handleEnter(lobby),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _buildMapPreview(resolvedMapUrl, isDm),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          lobby.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        _buildRoleBadge(isDm),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.person_outline, size: 15, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              'DM: ${lobby.dmUsername ?? "Ismeretlen"}',
                              style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.groups_outlined, size: 15, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              '${lobby.playerCount} játékos',
                              style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: () => _copyJoinCode(lobby.joinCode),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Kód: ${lobby.joinCode}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.2,
                                    color: Colors.deepPurple,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.copy, size: 13, color: Colors.deepPurple),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: isEntering ? null : () => _handleEnter(lobby),
                icon: isEntering
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login, size: 18),
                label: const Text('Belépés'),
              ),
              PopupMenuButton<String>(
                tooltip: 'Kampány műveletek',
                onSelected: (action) {
                  switch (action) {
                    case 'copy':
                      _copyJoinCode(lobby.joinCode);
                    case 'rename':
                      widget.onRenameLobby(lobby);
                    case 'delete':
                      widget.onDeleteLobby(lobby);
                    case 'leave':
                      widget.onLeaveLobby(lobby);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'copy',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.copy),
                      title: Text('Kód másolása'),
                    ),
                  ),
                  if (isDm) ...[
                    const PopupMenuItem(
                      value: 'rename',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.edit),
                        title: Text('Átnevezés'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.delete, color: Colors.red),
                        title: Text('Törlés', style: TextStyle(color: Colors.red)),
                      ),
                    ),
                  ] else
                    const PopupMenuItem(
                      value: 'leave',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.exit_to_app, color: Colors.red),
                        title: Text('Kilépés a kampányból', style: TextStyle(color: Colors.red)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMapPreview(String? resolvedMapUrl, bool isDm) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: isDm
            ? Colors.amber.withValues(alpha: 0.14)
            : Colors.deepPurple.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDm
              ? Colors.amber.withValues(alpha: 0.5)
              : Colors.deepPurple.withValues(alpha: 0.25),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: resolvedMapUrl != null
          ? Image.network(
              resolvedMapUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(
                isDm ? Icons.shield : Icons.map_outlined,
                color: isDm ? Colors.amber[800] : Colors.deepPurple,
                size: 28,
              ),
            )
          : Icon(
              isDm ? Icons.shield : Icons.map_outlined,
              color: isDm ? Colors.amber[800] : Colors.deepPurple,
              size: 28,
            ),
    );
  }

  Widget _buildRoleBadge(bool isDm) {
    final Color color = isDm ? Colors.amber.shade800 : Colors.blue.shade700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        isDm ? 'DM' : 'Játékos',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
