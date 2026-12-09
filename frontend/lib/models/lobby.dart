class Lobby {
  final int id;
  final String name;
  final String joinCode;
  final int? dmId;
  final String? dmUsername;
  final String? mapUrl;
  final double gridSize;
  final double gridOffsetX;
  final double gridOffsetY;
  final int playerCount;

  const Lobby({
    required this.id,
    required this.name,
    required this.joinCode,
    this.dmId,
    this.dmUsername,
    this.mapUrl,
    this.gridSize = 50.0,
    this.gridOffsetX = 0.0,
    this.gridOffsetY = 0.0,
    this.playerCount = 0,
  });

  bool isDm(int userId) => dmId != null && dmId == userId;

  bool get hasMap => mapUrl != null && mapUrl!.isNotEmpty;

  factory Lobby.fromJson(Map<String, dynamic> json) {
    return Lobby(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? 'Névtelen kaland').toString(),
      joinCode: (json['joinCode'] ?? '').toString(),
      dmId: (json['dmId'] as num?)?.toInt(),
      dmUsername: json['dmUsername']?.toString(),
      mapUrl: json['mapUrl']?.toString(),
      gridSize: (json['gridSize'] as num?)?.toDouble() ?? 50.0,
      gridOffsetX: (json['gridOffsetX'] as num?)?.toDouble() ?? 0.0,
      gridOffsetY: (json['gridOffsetY'] as num?)?.toDouble() ?? 0.0,
      playerCount: (json['playerCount'] as num?)?.toInt() ?? 0,
    );
  }
}
