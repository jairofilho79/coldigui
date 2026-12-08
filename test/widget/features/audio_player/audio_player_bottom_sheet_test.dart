import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/features/audio_flags/domain/entities/saved_audio_flag.dart';
import 'package:coldigui/features/audio_flags/presentation/providers/audio_flag_sync_provider.dart';
import 'package:coldigui/features/audio_flags/presentation/providers/audio_flags_for_track_provider.dart';
import 'package:coldigui/features/audio_player/domain/entities/audio_track.dart';
import 'package:coldigui/features/audio_player/presentation/providers/audio_player_position_provider.dart';
import 'package:coldigui/features/audio_player/presentation/providers/audio_player_session_provider.dart';
import 'package:coldigui/features/audio_player/presentation/widgets/audio_player_bottom_sheet.dart';
import 'package:coldigui/features/audio_player/presentation/widgets/audio_seek_bar.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingSheetAudioSession extends AudioPlayerSessionNotifier {
  _RecordingSheetAudioSession(this._state);

  final AudioPlayerSessionState _state;
  final seekByDeltas = <Duration>[];
  var playPauseCalls = 0;
  var closeCalls = 0;

  @override
  AudioPlayerSessionState build() => _state;

  @override
  Future<void> playPause() async => playPauseCalls++;

  @override
  Future<void> seekBy(Duration delta) async => seekByDeltas.add(delta);

  @override
  Future<void> close() async {
    closeCalls++;
    state = const AudioPlayerSessionState();
  }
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
    nome: 'Cantai ao Senhor',
    numero: '101',
    groupId: 'p1',
    categoria: 'Áudio',
    classificacao: 'Coro',
  );

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> openSheet(
    WidgetTester tester,
    _RecordingSheetAudioSession session, {
    required Size size,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          audioPlayerSessionProvider.overrideWith(() => session),
          audioPlayerPositionProvider.overrideWith(
            () => _FixedPosition(
              const AudioPlayerPosition(
                position: Duration(seconds: 25),
                duration: Duration(minutes: 3),
              ),
            ),
          ),
          audioFlagSyncProvider.overrideWith(_FixedSyncNotifier.new),
          audioFlagsForTrackProvider.overrideWith(
            (ref, audioId) async => const <SavedAudioFlag>[],
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAudioPlayerBottomSheet(context),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  for (final size in const [
    Size(390, 844),
    Size(834, 1194),
    Size(1280, 800),
  ]) {
    testWidgets(
      'renderiza seeker em linha exclusiva, -5s/+5s e Encerrar áudio com ícone (${size.width.toInt()} px)',
      (tester) async {
        final session = _RecordingSheetAudioSession(
          const AudioPlayerSessionState(queue: [track]),
        );
        await openSheet(tester, session, size: size);

        expect(find.byType(AudioPlayerBottomSheet), findsOneWidget);
        expect(find.byType(AudioSeekBar), findsOneWidget);

        // O AudioSeekBar ocupa uma largura substancial (linha dedicada).
        final seekWidth = tester.getSize(find.byType(AudioSeekBar)).width;
        expect(seekWidth, greaterThan(260));

        // Botões -5s, +5s, Play e Encerrar áudio com ícones próprios.
        expect(find.byIcon(Icons.replay_5), findsOneWidget);
        expect(find.byIcon(Icons.forward_5), findsOneWidget);
        expect(find.byIcon(Icons.play_arrow), findsOneWidget);
        expect(find.byIcon(Icons.stop_circle_outlined), findsOneWidget);
        expect(find.text('Encerrar áudio'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.replay_5));
        await tester.tap(find.byIcon(Icons.forward_5));
        await tester.tap(find.byIcon(Icons.play_arrow));
        expect(session.seekByDeltas, const [
          Duration(seconds: -5),
          Duration(seconds: 5),
        ]);
        expect(session.playPauseCalls, 1);

        final stopFinder = find.byIcon(Icons.stop_circle_outlined);
        await tester.ensureVisible(stopFinder);
        await tester.tap(stopFinder);
        await tester.pumpAndSettle();

        expect(session.closeCalls, 1);
        expect(find.byType(AudioPlayerBottomSheet), findsNothing);
      },
    );
  }
}
