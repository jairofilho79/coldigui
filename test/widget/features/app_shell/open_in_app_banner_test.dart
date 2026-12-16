import 'package:coldigui/core/platform/platform_capabilities.dart';
import 'package:coldigui/features/app_shell/presentation/widgets/open_in_app_banner.dart';
import 'package:coldigui/features/pdf_reader/presentation/providers/reader_fullscreen_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/test_overrides.dart';
import '../../../support/pump_app.dart';

/// Fullscreen sempre ligado — não chama a plataforma (SystemChrome/web).
class _FullscreenFixedNotifier extends ReaderFullscreenNotifier {
  @override
  bool build() => true;
}

void main() {
  testWidgets('na web mostra Abrir no app e preserva a página atual', (
    tester,
  ) async {
    Uri? openedUri;
    await pumpApp(
      tester,
      OpenInAppBanner(
        currentUri: Uri.parse(
          'https://v2.plpcg.com/listas/publicas?usuario=maria',
        ),
        launcher: (uri) async {
          openedUri = uri;
          return true;
        },
        child: const SizedBox.expand(),
      ),
      overrides: standardTestOverrides(capabilities: PlatformCapabilities.web),
    );

    expect(find.text('Abrir no app'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('open-in-app-button')));
    await tester.pump();

    expect(openedUri.toString(), 'plpcg:///listas/publicas?usuario=maria');
  });

  testWidgets('no nativo não ocupa espaço nem mostra o botão', (tester) async {
    await pumpApp(
      tester,
      const OpenInAppBanner(child: SizedBox.expand()),
      overrides: standardTestOverrides(
        capabilities: PlatformCapabilities.native,
      ),
    );

    expect(find.text('Abrir no app'), findsNothing);
  });

  testWidgets('no fullscreen do leitor some na web e mantém a página', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const OpenInAppBanner(child: Text('página atual')),
      overrides: [
        ...standardTestOverrides(capabilities: PlatformCapabilities.web),
        readerFullscreenProvider.overrideWith(_FullscreenFixedNotifier.new),
      ],
    );

    expect(find.text('Abrir no app'), findsNothing);
    expect(find.text('página atual'), findsOneWidget);
  });

  testWidgets('quando a abertura falha mantém a web e explica', (tester) async {
    await pumpApp(
      tester,
      OpenInAppBanner(
        currentUri: Uri.parse('https://v2.plpcg.com/perfil'),
        launcher: (_) async => false,
        child: const SizedBox.expand(),
      ),
      overrides: standardTestOverrides(capabilities: PlatformCapabilities.web),
    );

    await tester.tap(find.byKey(const ValueKey('open-in-app-button')));
    await tester.pump();

    expect(
      find.text(
        'Não foi possível abrir o app. Você pode continuar usando a versão web.',
      ),
      findsOneWidget,
    );
  });
}
