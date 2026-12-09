import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/token.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';
import '../widgets/token_form_dialog.dart';
import '../widgets/vtt_grid_painter.dart';
import '../models/dice_roll.dart';
import '../widgets/dice_roller_dialog.dart';

class VttScreen extends StatefulWidget {
  final String joinCode;
  final String? lobbyName;
  final int currentUserId;
  final String currentUsername;
  final int? dmId;
  final String? initialMapUrl;
  final double initialGridSize;
  final double initialGridOffsetX;
  final double initialGridOffsetY;

  const VttScreen({
    super.key,
    required this.joinCode,
    this.lobbyName,
    required this.currentUserId,
    required this.currentUsername,
    this.dmId,
    this.initialMapUrl,
    this.initialGridSize = 50.0,
    this.initialGridOffsetX = 0.0,
    this.initialGridOffsetY = 0.0,
  });

  @override
  State<VttScreen> createState() => _VttScreenState();
}

class _VttScreenState extends State<VttScreen> {
  final List<DiceRoll> _rollHistory = [];
  late double _cellSize;
  late double _gridOffsetX;
  late double _gridOffsetY;
  double _gridOpacity = 0.45;

  Size? _mapImageSize;
  final GlobalKey _boardKey = GlobalKey();
  String? selectedTokenId;
  Offset? _initialTokenPosition;
  String? _currentMapUrl;

  final WebSocketService _wsService = WebSocketService();
  final ApiService _apiService = ApiService();

  List<Token> tokens = [];
  bool isLoading = true;

  bool get _isDm => widget.dmId != null && widget.currentUserId == widget.dmId;

  bool _canControlToken(Token token) {
    return _isDm || (token.ownerId != null && token.ownerId == widget.currentUserId);
  }

  @override
  void initState() {
    super.initState();
    _cellSize = widget.initialGridSize;
    _gridOffsetX = widget.initialGridOffsetX;
    _gridOffsetY = widget.initialGridOffsetY;
    _currentMapUrl = widget.initialMapUrl;

    _resolveMapImageSize();
    _loadInitialTokens();

    _wsService.connect(
      joinCode: widget.joinCode,
      onMessageReceived: _handleIncomingWebSocketMessage,
    );
  }

  @override
  void dispose() {
    _wsService.disconnect();
    super.dispose();
  }

  String? _resolveMapUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.isEmpty) return null;
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    return '${_apiService.serverOrigin}$rawUrl';
  }

  void _resolveMapImageSize() {
    final resolved = _resolveMapUrl(_currentMapUrl);
    if (resolved == null) {
      setState(() => _mapImageSize = null);
      return;
    }

    final ImageStream stream = NetworkImage(resolved).resolve(const ImageConfiguration());
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, bool _) {
        if (mounted) {
          setState(() {
            _mapImageSize = Size(
              info.image.width.toDouble(),
              info.image.height.toDouble(),
            );
          });
        }
        stream.removeListener(listener);
      },
      onError: (_, __) => stream.removeListener(listener),
    );
    stream.addListener(listener);
  }

  Future<void> _loadInitialTokens() async {
    final fetchedTokens = await _apiService.getLobbyTokens(widget.joinCode);

    if (mounted) {
      setState(() {
        if (fetchedTokens != null) {
          tokens = fetchedTokens.map((data) => Token.fromJson(data)).toList();
        }
        isLoading = false;
      });
    }
  }

  void _handleIncomingWebSocketMessage(Map<String, dynamic> message) {
    final String type = message['type'] ?? '';

    if (type == 'TOKEN_MOVE') {
      final Map<String, dynamic> content = jsonDecode(message['content']);
      final String incomingTokenId = content['tokenId'].toString();
      final double newX = (content['x'] as num).toDouble();
      final double newY = (content['y'] as num).toDouble();

      setState(() {
        final index = tokens.indexWhere((t) => t.id == incomingTokenId);
        if (index != -1) {
          tokens[index].position = Offset(newX, newY);
        }
      });
    } else if (type == 'TOKEN_ADD') {
      final Token newToken = Token.fromJson(jsonDecode(message['content']));
      setState(() {
        if (!tokens.any((t) => t.id == newToken.id)) {
          tokens.add(newToken);
        }
      });
    } else if (type == 'TOKEN_UPDATE') {
      final Token updatedToken = Token.fromJson(jsonDecode(message['content']));
      setState(() {
        final index = tokens.indexWhere((t) => t.id == updatedToken.id);
        if (index != -1) {
          tokens[index] = updatedToken;
        }
      });
    } else if (type == 'TOKEN_DELETE') {
      final String deletedId = message['content'].toString();
      setState(() {
        tokens.removeWhere((t) => t.id == deletedId);
      });
    } else if (type == 'MAP_UPDATE') {
      setState(() {
        _currentMapUrl = message['content']?.toString();
      });
      _resolveMapImageSize();
    } else if (type == 'GRID_UPDATE') {
      final Map<String, dynamic> content = jsonDecode(message['content']);
      setState(() {
        _cellSize = (content['gridSize'] as num).toDouble();
        _gridOffsetX = (content['gridOffsetX'] as num).toDouble();
        _gridOffsetY = (content['gridOffsetY'] as num).toDouble();
        for (final t in tokens) {
          t.position = _snapToGrid(t.position);
        }
      });
    } else if (type == 'LOBBY_DELETED') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A DM törölte ezt a kampányt.'),
            backgroundColor: Colors.orange,
          ),
        );
        Navigator.of(context).pop();
      }
    }
     else if (type == 'DICE_ROLL' || type == 'DICE_SECRET_ROLL') {
      final DiceRoll roll = DiceRoll.fromJson(jsonDecode(message['content']));
      setState(() {
        _rollHistory.add(roll);
      });
      if (mounted) {
        final labelPart = (roll.label != null && roll.label!.isNotEmpty) ? ' [${roll.label}]' : '';
        final prefix = roll.secret ? '🔒 Titkos DM dobás' : '🎲 ${roll.rollerUsername}';
        final natTag = roll.isNat20
            ? ' — KRITIKUS (NAT 20)!'
            : (roll.isNat1 ? ' — BALSZERENCSE (NAT 1)!' : '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$prefix$labelPart: ${roll.notation} = ${roll.total} (${roll.rolls.join(", ")})$natTag',
            ),
            backgroundColor: roll.secret
                ? Colors.amber[900]
                : (roll.isNat20
                    ? Colors.green[700]
                    : (roll.isNat1 ? Colors.red[700] : Colors.deepPurple)),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } else if (type == 'DICE_SECRET_NOTICE' && !_isDm) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🎲 ${message['content']}'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _openGridCalibrationDialog() async {
    final double prevSize = _cellSize;
    final double prevOffX = _gridOffsetX;
    final double prevOffY = _gridOffsetY;

    final TextEditingController sizeCtrl = TextEditingController(text: _cellSize.toStringAsFixed(0));

    final bool? saved = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black26,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void updateSize(double val) {
              final clamped = val.clamp(20.0, 300.0);
              setDialogState(() {
                sizeCtrl.text = clamped.toStringAsFixed(0);
              });
              setState(() => _cellSize = clamped);
            }

            return AlertDialog(
              title: const Text('Rács és tokenméret igazítása'),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Állítsd a kék segédrácsot a térkép négyzeteire. A tokenek mérete automatikusan követi!',
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [50.0, 70.0, 100.0, 125.0, 140.0].map((preset) {
                        return ActionChip(
                          label: Text('${preset.toInt()} px'),
                          onPressed: () => updateSize(preset),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text('Cellaméret (px): '),
                        Expanded(
                          child: Slider(
                            min: 20,
                            max: 250,
                            value: _cellSize.clamp(20.0, 250.0),
                            onChanged: updateSize,
                          ),
                        ),
                        SizedBox(
                          width: 60,
                          child: TextField(
                            controller: sizeCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                            onSubmitted: (v) {
                              final parsed = double.tryParse(v);
                              if (parsed != null) updateSize(parsed);
                            },
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Text('X eltolás: '),
                        Expanded(
                          child: Slider(
                            min: 0,
                            max: _cellSize,
                            value: (_gridOffsetX % _cellSize).clamp(0.0, _cellSize),
                            onChanged: (v) {
                              setDialogState(() {});
                              setState(() => _gridOffsetX = v);
                            },
                          ),
                        ),
                        Text('${_gridOffsetX.toInt()} px'),
                      ],
                    ),
                    Row(
                      children: [
                        const Text('Y eltolás: '),
                        Expanded(
                          child: Slider(
                            min: 0,
                            max: _cellSize,
                            value: (_gridOffsetY % _cellSize).clamp(0.0, _cellSize),
                            onChanged: (v) {
                              setDialogState(() {});
                              setState(() => _gridOffsetY = v);
                            },
                          ),
                        ),
                        Text('${_gridOffsetY.toInt()} px'),
                      ],
                    ),
                    Row(
                      children: [
                        const Text('Segédrács láthatóság: '),
                        Expanded(
                          child: Slider(
                            min: 0.0,
                            max: 1.0,
                            value: _gridOpacity,
                            onChanged: (v) {
                              setDialogState(() {});
                              setState(() => _gridOpacity = v);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      _cellSize = prevSize;
                      _gridOffsetX = prevOffX;
                      _gridOffsetY = prevOffY;
                    });
                    Navigator.of(dialogContext).pop(false);
                  },
                  child: const Text('Mégse'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Mentés mindenkinél'),
                ),
              ],
            );
          },
        );
      },
    );
    sizeCtrl.dispose();
    
    if (saved == true) {
      final ok = await _apiService.updateLobbyGrid(
        widget.joinCode,
        _cellSize,
        _gridOffsetX,
        _gridOffsetY,
      );

      if (mounted) {
        if (ok) {
          setState(() {
            for (final t in tokens) {
              t.position = _snapToGrid(t.position);
            }
          });
        } else {
          setState(() {
            _cellSize = prevSize;
            _gridOffsetX = prevOffX;
            _gridOffsetY = prevOffY;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Nincs jogosultságod a rács mentéséhez (csak a DM módosíthatja).'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _openMapSettingsDialog() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Harci térkép kezelése'),
        content: const Text(
          'Válassz ki egy képfájlt (.jpg, .png) az eszközödről a játéktér háttereként.',
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          if (_currentMapUrl != null && _currentMapUrl!.isNotEmpty)
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final ok = await _apiService.clearLobbyMap(widget.joinCode);
                if (ok && mounted) {
                  setState(() {
                    _currentMapUrl = null;
                    _mapImageSize = null;
                  });
                }
              },
              child: const Text('Térkép törlése', style: TextStyle(color: Colors.redAccent)),
            )
          else
            const SizedBox.shrink(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Mégse'),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.upload_file),
                label: const Text('Kép kiválasztása'),
                onPressed: () async {
                  Navigator.of(dialogContext).pop();
                  await _pickAndUploadMap();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadMap() async {
    final result = await FilePicker.pickFiles(type: FileType.image);
    if (result.isEmpty) return;

    final pickedFile = result.single;

    try {
      final bytesBuilder = BytesBuilder();
      await for (final chunk in pickedFile.readAsByteStream()) {
        bytesBuilder.add(chunk);
      }
      final Uint8List fileBytes = bytesBuilder.takeBytes();

      final uploadedUrl = await _apiService.uploadLobbyMap(
        widget.joinCode,
        fileBytes,
        pickedFile.name,
      );

      if (mounted) {
        if (uploadedUrl != null) {
          setState(() => _currentMapUrl = uploadedUrl);
          _resolveMapImageSize();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sikertelen térképfeltöltés (nincs jogosultság vagy szerverhiba).'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hiba a fájl beolvasásakor: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Offset _findFirstFreeCell() {
    for (int row = 0; row < 15; row++) {
      for (int col = 0; col < 15; col++) {
        final candidate = Offset(
          _gridOffsetX + col * _cellSize + _cellSize / 2,
          _gridOffsetY + row * _cellSize + _cellSize / 2,
        );
        if (!tokens.any((t) => (t.position - candidate).distance < 5.0)) {
          return candidate;
        }
      }
    }
    return Offset(_gridOffsetX + _cellSize / 2, _gridOffsetY + _cellSize / 2);
  }

  Future<void> _openCreateTokenDialog() async {
    final result = await showDialog<TokenFormResult>(
      context: context,
      builder: (_) => TokenFormDialog(
        defaultPosition: _findFirstFreeCell(),
        currentUserId: widget.currentUserId,
        currentUsername: widget.currentUsername,
      ),
    );

    if (result?.token != null) {
      final created = await _apiService.createToken(
        widget.joinCode,
        result!.token!,
      );
      if (created != null && mounted) {
        setState(() {
          if (!tokens.any((t) => t.id == created.id)) {
            tokens.add(created);
          }
        });
      }
    }
  }

  Future<void> _openEditTokenDialog(Token token) async {
    final result = await showDialog<TokenFormResult>(
      context: context,
      builder: (_) => TokenFormDialog(
        existingToken: token,
        defaultPosition: token.position,
        currentUserId: widget.currentUserId,
        currentUsername: widget.currentUsername,
      ),
    );

    if (result == null) return;

    if (result.deleted) {
      final success = await _apiService.deleteToken(
        widget.joinCode,
        token.id,
      );
      if (mounted) {
        if (success) {
          setState(() => tokens.removeWhere((t) => t.id == token.id));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Nincs jogosultságod a karakter törléséhez!'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else if (result.token != null) {
      final updated = await _apiService.updateToken(
        widget.joinCode,
        result.token!,
      );
      if (mounted) {
        if (updated != null) {
          setState(() {
            final index = tokens.indexWhere((t) => t.id == updated.id);
            if (index != -1) tokens[index] = updated;
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Nincs jogosultságod a karakter módosításához!'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Offset _snapToGrid(Offset localPosition) {
    final double boardW = _mapImageSize?.width ?? 2000.0;
    final double boardH = _mapImageSize?.height ?? 2000.0;

    final double clampedX = localPosition.dx.clamp(0.0, boardW - 1);
    final double clampedY = localPosition.dy.clamp(0.0, boardH - 1);

    final double col = ((clampedX - _gridOffsetX) / _cellSize).floorToDouble();
    final double row = ((clampedY - _gridOffsetY) / _cellSize).floorToDouble();

    final double snappedX = _gridOffsetX + col * _cellSize + (_cellSize / 2);
    final double snappedY = _gridOffsetY + row * _cellSize + (_cellSize / 2);
    return Offset(snappedX, snappedY);
  }

  void _onTokenDragUpdate(Token token, DragUpdateDetails details) {
    final RenderBox? boardBox = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (boardBox == null) return;

    final Offset localBoardPos = boardBox.globalToLocal(details.globalPosition);
    setState(() {
      token.position = localBoardPos;
    });
  }

  void _onTokenDragEnd(Token token) {
    final snappedPos = _snapToGrid(token.position);

    final isOccupied = tokens.any(
      (t) => t.id != token.id && (t.position - snappedPos).distance < 5.0,
    );

    if (isOccupied && _initialTokenPosition != null) {
      setState(() {
        token.position = _initialTokenPosition!;
        selectedTokenId = null;
        _initialTokenPosition = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ez a mező már foglalt!'),
          duration: Duration(seconds: 1),
          backgroundColor: Colors.orange,
        ),
      );
    } else {
      setState(() {
        token.position = snappedPos;
        selectedTokenId = null;
        _initialTokenPosition = null;
      });

      final movePayload = jsonEncode({
        'tokenId': token.id,
        'x': snappedPos.dx,
        'y': snappedPos.dy,
      });

      _wsService.sendMessage(
        widget.joinCode,
        widget.currentUsername,
        movePayload,
        type: 'TOKEN_MOVE',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedMapUrl = _resolveMapUrl(_currentMapUrl);
    final hasMap = resolvedMapUrl != null;

    final double boardWidth = _mapImageSize?.width ?? 2000.0;
    final double boardHeight = _mapImageSize?.height ?? 2000.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          (widget.lobbyName != null && widget.lobbyName!.isNotEmpty)
              ? '${widget.lobbyName} (Kód: ${widget.joinCode})'
              : 'VTT Játéktér - Szoba: ${widget.joinCode}',
        ),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _isDm
                    ? Colors.amber.withValues(alpha: 0.2)
                    : Colors.blueAccent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _isDm ? Colors.amber : Colors.blueAccent),
              ),
              child: Text(
                _isDm ? 'DM (${widget.currentUsername})' : 'Játékos (${widget.currentUsername})',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _isDm ? Colors.amber : Colors.lightBlueAccent,
                ),
              ),
            ),
          ),
          if (_isDm) ...[
            IconButton(
              onPressed: _openGridCalibrationDialog,
              icon: const Icon(Icons.grid_on),
              tooltip: 'Rács és tokenméret igazítása',
            ),
            IconButton(
              onPressed: _openMapSettingsDialog,
              icon: const Icon(Icons.map),
              tooltip: 'Térkép beállítása',
            ),
          ],
            IconButton(
              onPressed: _openDiceRollerDialog,
              icon: const Icon(Icons.casino),
              tooltip: 'Kockadobás',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateTokenDialog,
        icon: const Icon(Icons.person_add),
        label: const Text('Új karakter'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Container(
              color: const Color(0xFF121212),
              child: InteractiveViewer(
                constrained: false,
                boundaryMargin: const EdgeInsets.all(300),
                minScale: 0.1,
                maxScale: 3.0,
                child: SizedBox(
                  key: _boardKey,
                  width: boardWidth,
                  height: boardHeight,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Container(
                          color: const Color(0xFF1E1E1E),
                          child: hasMap
                              ? Image.network(
                                  resolvedMapUrl,
                                  fit: BoxFit.fill,
                                  errorBuilder: (context, error, stackTrace) => const Center(
                                    child: Text(
                                      'Nem sikerült betölteni a térképképet.',
                                      style: TextStyle(color: Colors.redAccent),
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: VttGridPainter(
                            cellSize: _cellSize,
                            offsetX: _gridOffsetX,
                            offsetY: _gridOffsetY,
                            gridOpacity: _gridOpacity,
                            tokens: tokens,
                            selectedTokenId: selectedTokenId,
                          ),
                        ),
                      ),
                      ...tokens.map((token) {
                        final canControl = _canControlToken(token);

                        return Positioned(
                          left: token.position.dx - (_cellSize / 2),
                          top: token.position.dy - (_cellSize / 2),
                          width: _cellSize,
                          height: _cellSize,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (canControl) {
                                _openEditTokenDialog(token);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${token.name} karaktert ${token.ownerName ?? "a DM"} irányítja.',
                                    ),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                            onPanStart: canControl
                                ? (_) {
                                    setState(() {
                                      selectedTokenId = token.id;
                                      _initialTokenPosition = token.position;
                                    });
                                  }
                                : null,
                            onPanUpdate: canControl ? (details) => _onTokenDragUpdate(token, details) : null,
                            onPanEnd: canControl ? (_) => _onTokenDragEnd(token) : null,
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

    Future<void> _openDiceRollerDialog() async {
    final selection = await showDialog<DiceRollSelection>(
      context: context,
      builder: (_) => DiceRollerDialog(isDm: _isDm),
    );
    if (selection == null) return;

    _wsService.sendDiceRoll(
      joinCode: widget.joinCode,
      sender: widget.currentUsername,
      sides: selection.sides,
      count: selection.count,
      modifier: selection.modifier,
      label: selection.label,
      secret: selection.secret,
    );
  }
}