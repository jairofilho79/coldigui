import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:coldigui/core/network/connectivity_stream_provider.dart';
import 'package:coldigui/features/auth/domain/entities/auth_user.dart';
import 'package:coldigui/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:coldigui/features/contributions/data/device/device_snapshot_provider.dart';
import 'package:coldigui/features/contributions/data/voice/voice_recorder_provider.dart';
import 'package:coldigui/features/contributions/domain/entities/contribution_attachment.dart';
import 'package:coldigui/features/contributions/domain/ports/voice_recorder_port.dart';
import 'package:coldigui/features/contributions/presentation/pages/contribute_screen.dart';
import 'package:coldigui/features/contributions/presentation/utils/screen_capture_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes/fake_auth_notifier.dart';
import '../../../support/fakes/fake_device_snapshot_port.dart';
import '../../../support/pump_app.dart';

final Uint8List _kValid1x1Png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==',
);

class _FakeVoiceRecorderPort implements VoiceRecorderPort {
  _FakeVoiceRecorderPort({this.failPermission = false});

  final bool failPermission;
  final _amp = StreamController<double>.broadcast();
  bool started = false;
  bool stopped = false;
  bool cancelled = false;

  @override
  Stream<double> get amplitudeStream => _amp.stream;

  @override
  Future<void> start() async {
    if (failPermission) {
      throw const VoiceRecorderException(VoiceRecorderError.permissionDenied);
    }
    started = true;
    _amp.add(0.6);
  }

  @override
  Future<RecordedVoice?> stop() async {
    stopped = true;
    return RecordedVoice(
      bytes: Uint8List.fromList([1, 2, 3, 4]),
      filename: 'audio_teste.m4a',
      durationMs: 12000,
    );
  }

  @override
  Future<void> cancel() async {
    cancelled = true;
  }

  @override
  void dispose() {
    _amp.close();
  }
}

class _PreloadedAutoShotNotifier extends PendingAutoScreenshotNotifier {
  _PreloadedAutoShotNotifier(this._shot);
  final ContributionAttachment _shot;

  @override
  ContributionAttachment? build() => _shot;
}

List<Override> _overrides(VoiceRecorderPort recorder) => [
  authStateProvider.overrideWith(
    () => FakeAuthNotifier(
      const AuthUser(googleSub: 'u', sessionToken: 'sess_t'),
    ),
  ),
  deviceSnapshotPortProvider.overrideWithValue(FakeDeviceSnapshotPort()),
  connectivityStreamProvider.overrideWith((ref) => Stream.value(true)),
  voiceRecorderPortProvider.overrideWithValue(recorder),
];

void main() {
  testWidgets(
    'gravar áudio in-app anexa voice_note com duração e habilita Enviar sem texto',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRecorder = _FakeVoiceRecorderPort();
      await pumpApp(
        tester,
        const ContributeScreen(),
        overrides: _overrides(fakeRecorder),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('contribute-add-audio')));
      await tester.tap(find.byKey(const Key('contribute-add-audio')));
      await tester.pumpAndSettle();

      expect(fakeRecorder.started, isTrue);
      expect(find.byKey(const Key('voice-recorder-bar')), findsOneWidget);
      final stopBtn = tester.widget<FilledButton>(
        find.byKey(const Key('voice-recorder-stop')),
      );
      expect(stopBtn.onPressed, isNotNull, reason: 'stop button should be enabled');

      await tester.ensureVisible(find.byKey(const Key('voice-recorder-stop')));
      await tester.tap(find.byKey(const Key('voice-recorder-stop')));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(fakeRecorder.stopped, isTrue, reason: 'recorder.stop() should be called');
      expect(find.byKey(const Key('voice-recorder-bar')), findsNothing);
      expect(find.text('audio_teste.m4a'), findsOneWidget);
      expect(find.text('0:00 / 0:12'), findsOneWidget);
      expect(find.textContaining('0:12 ·'), findsOneWidget);
      expect(
        find.byKey(const Key('audio-preview-play-audio_teste.m4a')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('contribute-send')))
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets(
    'permissão de microfone negada exibe mensagem explicativa sem quebrar a tela',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRecorder = _FakeVoiceRecorderPort(failPermission: true);
      await pumpApp(
        tester,
        const ContributeScreen(),
        overrides: _overrides(fakeRecorder),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('contribute-add-audio')));
      await tester.tap(find.byKey(const Key('contribute-add-audio')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('voice-recorder-bar')), findsNothing);
      expect(
        find.text(
          'Permita o acesso ao microfone para gravar mensagens de áudio.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'print automático aparece como cartão removível e editor de rabisco atualiza para Anotado',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRecorder = _FakeVoiceRecorderPort();
      final autoShot = ContributionAttachment(
        name: 'print_tela.png',
        size: _kValid1x1Png.length,
        bytes: _kValid1x1Png,
        mediaRole: ContributionMediaRole.screenshot,
        isAutoScreenshot: true,
      );
      await pumpApp(
        tester,
        const ContributeScreen(),
        overrides: [
          ..._overrides(fakeRecorder),
          pendingAutoScreenshotProvider.overrideWith(
            () => _PreloadedAutoShotNotifier(autoShot),
          ),
        ],
      );
      await tester.pumpAndSettle();

      expect(find.text('print_tela.png'), findsOneWidget);
      expect(find.textContaining('Print automático desta tela'), findsOneWidget);
      expect(find.byKey(const Key('contribute-annotate-0')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('contribute-annotate-0')));
      await tester.tap(find.byKey(const Key('contribute-annotate-0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('annotator-tool-brush')), findsOneWidget);
      expect(find.byKey(const Key('annotator-tool-arrow')), findsOneWidget);
      expect(find.byKey(const Key('annotator-tool-circle')), findsOneWidget);

      await tester.tap(find.byKey(const Key('annotator-tool-circle')));
      await tester.pump();
      await tester.drag(
        find.byKey(const Key('annotator-canvas')),
        const Offset(80, 60),
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('annotator-done')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('print_tela_anotado.png'), findsOneWidget);
      expect(find.textContaining('Anotado'), findsOneWidget);
    },
  );
}
