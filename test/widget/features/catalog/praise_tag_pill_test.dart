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

BoxDecoration _decorationOf(WidgetTester tester, Finder finder) =>
    tester.widget<DecoratedBox>(finder).decoration as BoxDecoration;

BoxDecoration _wall(WidgetTester tester, PraiseTagTone tone) =>
    _decorationOf(tester, find.byKey(PraiseTagPill.backplateKey(tone)));

BoxDecoration _ring(WidgetTester tester, PraiseTagTone tone) =>
    _decorationOf(tester, find.byKey(PraiseTagPill.topRingKey(tone)));

List<Color> _gradientColors(BoxDecoration decoration) =>
    (decoration.gradient as LinearGradient).colors;

Finder _anyL2Layer() => find.byWidgetPredicate((widget) {
  if (widget.key is! ValueKey) return false;
  final value = (widget.key as ValueKey).value;
  return value is String &&
      (value.startsWith('praiseTagBackplate:') ||
          value.startsWith('praiseTagTopRing:'));
});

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
    testWidgets(
      '$tone: parede wall + anel [light, base] + face marfim',
      (tester) async {
        await tester.pumpWidget(_host(PraiseTagPill(label: labels[tone]!)));

        final palette = PraiseTagColors.paletteOf(tone)!;
        expect(palette.base, canonical[tone], reason: 'base canônica de $tone');
        expect(_wall(tester, tone).color, palette.wall, reason: 'parede de $tone');
        expect(
          _gradientColors(_ring(tester, tone)),
          [palette.light, palette.base],
          reason: 'anel de $tone',
        );

        final foreground = tester.widget<Container>(
          find.byKey(PraiseTagPill.foregroundKey),
        );
        final fgDecoration = foreground.decoration as BoxDecoration;
        expect(
          _gradientColors(fgDecoration),
          PraiseTagColors.ivoryCoreGradient,
        );
        expect(fgDecoration.border, isNull);
        expect(find.text(labels[tone]!), findsOneWidget);
      },
    );
  }

  testWidgets('hierarquia tipográfica Tag Pai · Subtag na face marfim', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const PraiseTagPill(label: 'CIAs · Louvor')));

    final text = tester.widget<Text>(find.text('CIAs · Louvor'));
    final span = text.textSpan! as TextSpan;
    expect(span.children, hasLength(3));
    final parent = span.children![0] as TextSpan;
    final separator = span.children![1] as TextSpan;
    final subtag = span.children![2] as TextSpan;
    expect(parent.text, 'CIAs');
    expect(parent.style!.color, PraiseTagColors.textParent);
    expect(parent.style!.fontWeight, FontWeight.w700);
    expect(separator.text, ' · ');
    expect(separator.style!.color, PraiseTagColors.textSeparator);
    expect(subtag.text, 'Louvor');
    expect(subtag.style!.color, PraiseTagColors.textSubtag);
    expect(subtag.style!.fontWeight, FontWeight.w500);
  });

  testWidgets('modo wrapper: anel L2 abraça o child sem face marfim', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PraiseTagPill(
          label: 'CIAs · Louvor',
          compact: true,
          borderRadius: 20,
          child: Container(
            color: AppColors.card,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: const Text('CIAs · Louvor'),
          ),
        ),
      ),
    );

    final palette = PraiseTagColors.paletteOf(PraiseTagTone.cias)!;
    expect(_wall(tester, PraiseTagTone.cias).color, palette.wall);
    expect(
      _gradientColors(_ring(tester, PraiseTagTone.cias)),
      [palette.light, palette.base],
    );
    expect(find.byKey(PraiseTagPill.foregroundKey), findsNothing);
  });

  testWidgets('tag neutra: sem camadas L2, miolo dourado neutro atual', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const PraiseTagPill(label: 'Diversos')));

    expect(_anyL2Layer(), findsNothing);
    final foreground = tester.widget<Container>(
      find.byKey(PraiseTagPill.foregroundKey),
    );
    final decoration = foreground.decoration as BoxDecoration;
    expect(decoration.color, AppColors.gold.withValues(alpha: 0.2));
  });

  testWidgets('avulsos sobre creme ganha micro-contorno 0,75 na parede', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PraiseTagPill(label: 'Avulsos · GLTM')),
    );

    final border = _wall(tester, PraiseTagTone.avulsos).border as Border;
    expect(border.top.color, PraiseTagColors.avulsosWallContourOnCream);
    expect(border.top.width, 0.75);
  });

  testWidgets('pes sobre vinho escuro ganha micro-contorno claro na parede', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PraiseTagPill(label: 'PES', onCreamBackground: false)),
    );

    final border = _wall(tester, PraiseTagTone.pes).border as Border;
    expect(border.top.color, PraiseTagColors.pesWallContourOnDark);
    expect(border.top.width, 0.75);
  });

  testWidgets('excluded suprime as camadas e aplica o cinza de exclusão', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PraiseTagPill(label: 'CIAs · Louvor', excluded: true)),
    );

    expect(_anyL2Layer(), findsNothing);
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

    final palette = PraiseTagColors.paletteOf(PraiseTagTone.coletanea4)!;
    expect(_wall(tester, PraiseTagTone.coletanea4).color, palette.wall);
    expect(
      _gradientColors(_ring(tester, PraiseTagTone.coletanea4)),
      contains(PraiseTagColors.coletanea4),
    );
  });
}
