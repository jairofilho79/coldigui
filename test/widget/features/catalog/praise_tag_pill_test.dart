import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:coldigui/features/catalog/domain/utils/praise_tag_tone.dart';
import 'package:coldigui/features/catalog/presentation/widgets/praise_tag_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Align(alignment: Alignment.topLeft, child: child),
  ),
);

DecoratedBox _plate(WidgetTester tester, PraiseTagTone tone) =>
    tester.widget<DecoratedBox>(find.byKey(PraiseTagPill.backplateKey(tone)));

BoxDecoration _plateDecoration(WidgetTester tester, PraiseTagTone tone) =>
    _plate(tester, tone).decoration as BoxDecoration;

Finder _anyBackplate() => find.byWidgetPredicate(
  (widget) =>
      widget.key is ValueKey &&
      (widget.key as ValueKey).value is String &&
      ((widget.key as ValueKey).value as String).startsWith(
        'praiseTagBackplate:',
      ),
);

void main() {
  const canonical = <PraiseTagTone, Color>{
    PraiseTagTone.coletanea4: Color(0xFF9AB86E),
    PraiseTagTone.pes: Color(0xFF0F1523),
    PraiseTagTone.coletanea5: Color(0xFF61839E),
    PraiseTagTone.cias: Color(0xFFCD0203),
    PraiseTagTone.avulsos: Color(0xFFEBEBEB),
  };
  const labels = <PraiseTagTone, String>{
    PraiseTagTone.coletanea4: 'Coletânea 2018 - 4ª Ed. · Dedicação',
    PraiseTagTone.pes: 'PES · tef26',
    PraiseTagTone.coletanea5: 'Coletânea 2027 - 5ª Ed. · Corinhos',
    PraiseTagTone.cias: 'CIAs · Louvor',
    PraiseTagTone.avulsos: 'Avulsos · GLTM',
  };

  for (final tone in [
    PraiseTagTone.coletanea4,
    PraiseTagTone.pes,
    PraiseTagTone.coletanea5,
    PraiseTagTone.cias,
    PraiseTagTone.avulsos,
  ]) {
    testWidgets('$tone: placa traseira na cor canônica atrás do miolo bege', (
      tester,
    ) async {
      await tester.pumpWidget(_host(PraiseTagPill(label: labels[tone]!)));

      expect(
        _plateDecoration(tester, tone).color,
        canonical[tone],
        reason: 'placa de $tone',
      );
      final foreground = tester.widget<Container>(
        find.byKey(PraiseTagPill.foregroundKey),
      );
      final fgDecoration = foreground.decoration as BoxDecoration;
      expect(fgDecoration.color, AppColors.card);
      expect(fgDecoration.border!.top.color, AppColors.gold);
      expect(find.text(labels[tone]!), findsOneWidget);
    });
  }

  testWidgets('tag neutra: sem placa, miolo dourado neutro atual', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const PraiseTagPill(label: 'Diversos')));

    expect(_anyBackplate(), findsNothing);
    final foreground = tester.widget<Container>(
      find.byKey(PraiseTagPill.foregroundKey),
    );
    final decoration = foreground.decoration as BoxDecoration;
    expect(decoration.color, AppColors.gold.withValues(alpha: 0.2));
  });

  testWidgets('avulsos sobre creme ganha micro-contorno na placa', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PraiseTagPill(label: 'Avulsos · GLTM')),
    );

    final border =
        _plateDecoration(tester, PraiseTagTone.avulsos).border as Border;
    expect(border.top.color, PraiseTagColors.avulsosContourOnCream);
    expect(border.top.width, 1);
  });

  testWidgets('pes sobre vinho escuro ganha micro-contorno claro na placa', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PraiseTagPill(label: 'PES', onCreamBackground: false)),
    );

    final border = _plateDecoration(tester, PraiseTagTone.pes).border as Border;
    expect(border.top.color, PraiseTagColors.pesContourOnDark);
  });

  testWidgets('excluded suprime a placa e aplica o cinza de exclusão', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PraiseTagPill(label: 'CIAs · Louvor', excluded: true)),
    );

    expect(_anyBackplate(), findsNothing);
    final foreground = tester.widget<Container>(
      find.byKey(PraiseTagPill.foregroundKey),
    );
    expect(
      (foreground.decoration as BoxDecoration).color,
      AppColors.filterExcludeBg,
    );
  });

  testWidgets('rótulo longo trunca com elipse + tooltip, sem overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const longLabel =
        'Coletânea 2027 - 5ª Ed. · Adoração e Exaltação do Senhor';
    await tester.pumpWidget(
      _host(const PraiseTagPill(label: longLabel, maxTextWidth: 80)),
    );

    final text = tester.widget<Text>(find.text(longLabel));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(find.byType(Tooltip), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('toneSource resolve o tom do rótulo abreviado', (tester) async {
    await tester.pumpWidget(
      _host(
        const PraiseTagPill(
          label: 'Col…',
          toneSource: 'Coletânea 2018 - 4ª Ed. · Dedicação',
        ),
      ),
    );

    expect(
      _plateDecoration(tester, PraiseTagTone.coletanea4).color,
      PraiseTagColors.coletanea4,
    );
  });
}
