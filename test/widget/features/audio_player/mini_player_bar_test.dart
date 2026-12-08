import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/features/audio_flags/domain/entities/saved_audio_flag.dart';
import 'package:coldigui/features/audio_flags/presentation/providers/audio_flag_sync_provider.dart';
import 'package:coldigui/features/audio_flags/presentation/providers/audio_flags_for_track_provider.dart';
import 'package:coldigui/features/audio_player/domain/entities/audio_track.dart';
import 'package:coldigui/features/audio_player/presentation/providers/audio_player_position_provider.dart';
import 'package:coldigui/features/audio_player/presentation/providers/audio_player_session_provider.dart';
import 'package:coldigui/features/audio_player/presentation/widgets/audio_player_bottom_sheet.dart';
import 'package:coldigui/features/audio_player/presentation/widgets/audio_seek_bar.dart';
import 'package:coldigui/features/audio_player/presentation/widgets/mini_player_bar.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingAudioSession extends AudioPlayerSessionNotifier {
  _RecordingAudioSession(this._state);

  final AudioPlayerSessionState _state;
  var playPauseCalls = 0;
  var closeCalls = 0;
  Duration? seeked;
  final seekByDeltas = <Duration>[];

  @override
  AudioPlayerSessionState build() => _state;

  @override
  Future<void> playPause() async => playPauseCalls++;

  @override
  Future<void> close() async {
    closeCalls++;
    state = const AudioPlayerSessionState();
  }

  @override
  Future<void> seek(Duration position) async => seeked = position;

  @override
  Future<void> seekBy(Duration delta) async => seekByDeltas.add(delta);
}

class _FixedPosition extends AudioPlayerPositionNotifier {
  _FixedPosition(this._state);

  final AudioPlayerPosition _state;

  @override
  AudioPlayerPosition build() => _state;
}

class _FixedSyncNotifier extends AudioFlagSyncNotifier {
  @override
  AudioFlagSyncState build() => const AudioFlagSyncState();
}

void main() {
  const track = AudioTrack(
    audioId: 'aud-1',
    r2Key: 'assets/praises/p1/a.mp3',
    nome: 'Louvor',
    numero: '12',
    groupId: 'p1',
    categoria: 'Áudio',
    classificacao: 'Coro',
  );

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  List<Override> flagOverrides({List<SavedAudioFlag> flags = const []}) => [
    audioFlagSyncProvider.overrideWith(_FixedSyncNotifier.new),
    audioFlagsForTrackProvider.overrideWith((ref, audioId) async => flags),
  ];

  Widget buildSubject(
    _RecordingAudioSession session, {
    List<SavedAudioFlag> flags = const [],
    List<Override> extraOverrides = const [],
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioPlayerSessionProvider.overrideWith(() => session),
        ...flagOverrides(flags: flags),
        ...extraOverrides,
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('pt'),
        home: Scaffold(body: SizedBox.expand(), bottomNavigationBar: MiniPlayerBar()),
      ),
    );
  }

  testWidgets('sem faixa não renderiza nada', (tester) async {
    final session = _RecordingAudioSession(const AudioPlayerSessionState());
    await tester.pumpWidget(buildSubject(session));
    await tester.pumpAndSettle();

    expect(find.byType(MiniPlayerBar), findsOneWidget);
    expect(tester.getSize(find.byType(MiniPlayerBar)).height, 0);
  });

  testWidgets('em >= 700 px, mostra título, -5s, Play, +5s e seek', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(834, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final session = _RecordingAudioSession(
      const AudioPlayerSessionState(queue: [track]),
    );
    final flag = SavedAudioFlag(
      flagId: 'f1',
      audioId: track.audioId,
      positionMs: const Duration(seconds: 60).inMilliseconds,
      createdAt: DateTime(2026),
    );

    await tester.pumpWidget(
      buildSubject(
        session,
        flags: [flag],
        extraOverrides: [
          audioPlayerPositionProvider.overrideWith(
            () => _FixedPosition(
              const AudioPlayerPosition(
                position: Duration(seconds: 30),
                duration: Duration(minutes: 4),
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('12 — Louvor'), findsOneWidget);
    expect(find.byType(AudioSeekBar), findsOneWidget);
    expect(find.byIcon(Icons.flag), findsOneWidget);
    expect(find.byIcon(Icons.replay_5), findsOneWidget);
    expect(find.byIcon(Icons.forward_5), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pumpAndSettle();
    expect(session.playPauseCalls, 1);

    await tester.tap(find.byIcon(Icons.replay_5));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.forward_5));
    await tester.pumpAndSettle();
    expect(session.seekByDeltas, const [
      Duration(seconds: -5),
      Duration(seconds: 5),
    ]);

    await tester.tap(find.byType(Slider));
    await tester.pump();
    expect(session.seeked, isNotNull);
  });

  testWidgets('em mobile (< 700 px), usa faixa compacta e abre Bottom Sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final session = _RecordingAudioSession(
      const AudioPlayerSessionState(queue: [track]),
    );
    await tester.pumpWidget(buildSubject(session));
    await tester.pumpAndSettle();

    expect(find.text('12 — Louvor'), findsOneWidget);
    expect(find.byType(AudioSeekBar), findsNothing);
    expect(find.byIcon(Icons.replay_5), findsNothing);

    await tester.tap(find.byIcon(Icons.keyboard_arrow_up));
    await tester.pumpAndSettle();

    expect(find.byType(AudioPlayerBottomSheet), findsOneWidget);
  });

  testWidgets('em >= 700 px, botão expandir também abre AudioPlayerBottomSheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final session = _RecordingAudioSession(
      const AudioPlayerSessionState(queue: [track]),
    );
    await tester.pumpWidget(buildSubject(session));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.keyboard_arrow_up));
    await tester.pumpAndSettle();

    expect(find.byType(AudioPlayerBottomSheet), findsOneWidget);
  });

  testWidgets('tap no botão fechar em >= 700 px chama close() na sessão', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(834, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final session = _RecordingAudioSession(
      const AudioPlayerSessionState(queue: [track]),
    );
    await tester.pumpWidget(buildSubject(session));
    await tester.pumpAndSettle();

    final closeButton = find.widgetWithIcon(IconButton, Icons.close);
    expect(closeButton, findsOneWidget);

    await tester.tap(closeButton);
    await tester.pumpAndSettle();

    expect(session.closeCalls, 1);
  });
}
