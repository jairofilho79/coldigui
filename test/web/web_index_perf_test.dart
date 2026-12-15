@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Valida instrumentação de performance em [web/index.html] (Fase H).
///
/// Timing real do cold start é medido por [scripts/measure_web_boot.py],
/// não pelo harness `flutter test --platform chrome`.
void main() {
  late String html;

  setUp(() {
    html = File('web/index.html').readAsStringSync();
  });

  test('contém splash loader HTML', () {
    expect(html, contains('id="loading"'));
    expect(html, contains('#4B2D2B'));
    expect(html, contains('#D4AF37'));
  });

  test('remove loader no flutter-first-frame', () {
    expect(html, contains("'flutter-first-frame'"));
  });

  test('exporta window.__plpcgPerf', () {
    expect(html, contains('window.__plpcgPerf'));
    expect(html, contains('plpcg-perf-ready'));
    expect(html, contains('plpcg-loader-visible'));
    expect(html, contains('plpcg-first-frame'));
  });

  test('preload de WASM críticos (Fase E)', () {
    expect(html, contains('rel="preload" href="main.dart.wasm"'));
    expect(html, contains('rel="preload" href="isar_plus.wasm"'));
  });

  test('preload adaptativo de skwasm (C1)', () {
    expect(html, isNot(contains('rel="preload" href="canvaskit/skwasm.wasm"')));
    expect(html, contains('supportsSkwasmPreload'));
    expect(html, contains('rendererPreload'));
    expect(html, contains('canvaskit/skwasm.wasm'));
  });

  test(
    'avisa depois de 15s sem rede e sem o loader ter saído (Important 3)',
    () {
      // Offline sem o engine em cache o flutter-first-frame nunca chega: sem
      // isto o loader gira para sempre.
      expect(html, contains('window.setTimeout(function () {'));
      expect(html, contains('15000'));
      expect(html, contains('navigator.onLine !== false'));
      expect(
        html,
        contains(
          'Sem ligação — abra o app online uma vez para poder usá-lo offline.',
        ),
      );
    },
  );
  test('wordmark da splash usa a mesma tipografia do app (displayPlcpg)', () {
    // AppTypography.displayPlcpg (sidebar/AppBar): EB Garamond variável 800,
    // 28px, letter-spacing 1.2, cor placeholder #F0E68C, sombra dourada.
    // A splash reusando o TTF já preloadado no <head> via @font-face mantém
    // o PLPCG da abertura idêntico ao do app, sem pedido de fonte novo.
    expect(html, contains('@font-face'));
    // %255B: o arquivo no build chama-se literalmente EBGaramond%5Bwght%5D.ttf;
    // a forma %5B cai no fallback SPA (HTML) em produção — verificado ao vivo.
    expect(
      html,
      contains('url("assets/assets/fonts/EBGaramond%255Bwght%255D.ttf")'),
    );
    expect(
      html,
      contains('rel="preload" href="assets/assets/fonts/EBGaramond%255Bwght%255D.ttf"'),
    );
    expect(html, contains('font-family: "EBGaramond", Georgia'));
    expect(html, contains('font-variation-settings: "wght" 800'));
    expect(html, contains('color: #F0E68C'));
    expect(html, contains('letter-spacing: 1.2px'));
    expect(html, contains('text-shadow: 0 1px 8px rgba(212, 175, 55, 0.4)'));
    expect(html, isNot(contains('font-family: system-ui')));
  });

  test('splash sai em duas fases: conteúdo some, depois o fundo liso', () {
    // Esmaecer o overlay inteiro deixava logo + halo (blur) como «fantasma»
    // sobre a tela já desenhada. Mesma lógica da transição de página:
    // conteúdo some sobre fundo opaco, depois só o marrom liso esmaece.
    expect(html, contains('#loading.leaving .logo-wrap'));
    expect(html, contains('#loading.leaving .title'));
    expect(html, contains('#loading.hidden .logo-wrap'));
    final leaving = html.indexOf("loader.classList.add('leaving')");
    final hidden = html.indexOf("loader.classList.add('hidden')");
    expect(leaving, greaterThan(0));
    expect(hidden, greaterThan(leaving));
  });
}
