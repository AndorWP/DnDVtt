import 'package:dnd_vtt_client/models/lobby.dart';
import 'package:dnd_vtt_client/widgets/lobby_manager_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleLobbies = [
    const Lobby(
      id: 1,
      name: 'Goblin Barlang',
      joinCode: 'ABC123',
      dmId: 10,
      dmUsername: 'Andor',
      playerCount: 3,
    ),
    const Lobby(
      id: 2,
      name: 'Sárkány Völgye',
      joinCode: 'XYZ789',
      dmId: 20,
      dmUsername: 'Bela',
      playerCount: 4,
    ),
  ];

  Widget buildTestable({
    required List<Lobby> lobbies,
    Future<void> Function(Lobby)? onEnterLobby,
    Future<void> Function(Lobby)? onRenameLobby,
    Future<void> Function(Lobby)? onDeleteLobby,
    Future<void> Function(Lobby)? onLeaveLobby,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: LobbyManagerView(
          currentUserId: 10,
          currentUsername: 'Andor',
          serverOrigin: 'http://localhost:8080',
          lobbies: lobbies,
          isLoading: false,
          onRefresh: () {},
          onCreateLobby: () {},
          onJoinByCode: () {},
          onEnterLobby: onEnterLobby ?? (_) async {},
          onRenameLobby: onRenameLobby ?? (_) async {},
          onDeleteLobby: onDeleteLobby ?? (_) async {},
          onLeaveLobby: onLeaveLobby ?? (_) async {},
        ),
      ),
    );
  }

  testWidgets('lists campaigns and allows filtering by DM and Player role', (tester) async {
    await tester.pumpWidget(buildTestable(lobbies: sampleLobbies));

    expect(find.text('Goblin Barlang'), findsOneWidget);
    expect(find.text('Sárkány Völgye'), findsOneWidget);

    await tester.tap(find.text('Saját kampányok / DM (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Goblin Barlang'), findsOneWidget);
    expect(find.text('Sárkány Völgye'), findsNothing);

    await tester.tap(find.text('Játékosként (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Goblin Barlang'), findsNothing);
    expect(find.text('Sárkány Völgye'), findsOneWidget);
  });

  testWidgets('filters campaigns by search query and enters selected campaign', (tester) async {
    Lobby? entered;
    await tester.pumpWidget(
      buildTestable(
        lobbies: sampleLobbies,
        onEnterLobby: (lobby) async => entered = lobby,
      ),
    );

    await tester.enterText(find.byType(TextField), 'XYZ789');
    await tester.pumpAndSettle();

    expect(find.text('Sárkány Völgye'), findsOneWidget);
    expect(find.text('Goblin Barlang'), findsNothing);

    await tester.tap(find.text('Belépés'));
    await tester.pumpAndSettle();

    expect(entered?.id, 2);
    expect(entered?.joinCode, 'XYZ789');
  });

  testWidgets('shows empty state when user has no campaigns', (tester) async {
    await tester.pumpWidget(buildTestable(lobbies: const []));

    expect(find.text('Még nincs egyetlen kampányod sem'), findsOneWidget);
  });
}
