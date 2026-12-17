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

PraiseTagLightBeamPainter _beamPainter(
  WidgetTester tester,
  PraiseTagTone tone,
) {
  final customPaint = tester.widget<CustomPaint>(
    find.byKey(PraiseTagPill.beamKey(tone)),
  );
  return customPaint.painter! as PraiseTagLightBeamPainter;
}

Finder _anyBeamOrAccent() => find.byWidgetPredicate((widget) {
  if (widget.key is! ValueKey) return false;
  final value = (widget.key as ValueKey).value;
  return value is String &&
      (value.startsWith('praiseTagBeam:') ||
          value.startsWith('praiseTagCoreBeam:') ||
          value.startsWith('praiseTagInnerAccent:'));
});

void main() {
  const canonical = <PraiseTagTone, Color>{
    PraiseTagTone.coletanea4: Color(0xFF9AB86E),
    PraiseTagTone.pes: Color(0xFF0F1523),
    PraiseTagTone.coletanea5: Color(0xFF61839E),
    PraiseTagTone.cias: Color(0xFFCD0203),
    PraiseTagTone.avulsos: Color(0xFF7C3AED),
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
      '$tone: feixe contínuo + elipse interna + miolo marfim e borda colorida sem sombra',
      (tester) async {
        await tester.pumpWidget(_host(PraiseTagPill(label: labels[tone]!)));

        final palette = PraiseTagColors.paletteOf(tone)!;
        expect(palette.base, canonical[tone], reason: 'base canônica de $tone');

        final painter = _beamPainter(tester, tone);
        expect(painter.tone, tone);
        expect(painter.palette.base, canonical[tone]);
        expect(painter.onCreamBackground, isTrue);

        expect(find.byKey(PraiseTagPill.coreBeamKey(tone)), findsOneWidget);
        expect(
          find.byKey(PraiseTagPill.innerAccentKey(tone)),
          findsOneWidget,
        );

        final foreground = tester.widget<Container>(
          find.byKey(PraiseTagPill.foregroundKey),
        );
        final fgDecoration = foreground.decoration as BoxDecoration;
        expect(fgDecoration.color, AppColors.card);
        expect(fgDecoration.boxShadow, isNull);
        final border = fgDecoration.border as Border;
        expect(
          border.top.color,
          praiseTagBorderColor(
            tone,
            onCreamBackground: true,
          )!.withValues(alpha: praiseTagBorderAlpha),
        );
        expect(border.top.width, 1.0);
        final haloPositioned = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byKey(PraiseTagPill.beamKey(tone)),
                matching: find.byType(Positioned),
              )
              .first,
        );
        expect(haloPositioned.left, 12.0);
        expect(haloPositioned.right, 12.0);
        expect(haloPositioned.bottom, -6.5);
        expect(haloPositioned.height, 9.5);
        expect(find.text(labels[tone]!), findsOneWidget);
      },
    );
  }

  test('praiseTagBorderColor unifica bordas de pes e coletanea4 no Modelo 1', () {
    expect(
      praiseTagBorderColor(PraiseTagTone.pes, onCreamBackground: false),
      const Color(0xFF1E40AF),
    );
    expect(
      praiseTagBorderColor(PraiseTagTone.pes, onCreamBackground: true),
      const Color(0xFF1E40AF),
    );
    expect(
      praiseTagBorderColor(PraiseTagTone.coletanea4, onCreamBackground: true),
      PraiseTagColors.paletteOf(PraiseTagTone.coletanea4)!.deep,
    );
    expect(
      praiseTagBorderColor(PraiseTagTone.coletanea4, onCreamBackground: false),
      PraiseTagColors.paletteOf(PraiseTagTone.coletanea4)!.deep,
    );
    expect(
      praiseTagBorderColor(PraiseTagTone.avulsos, onCreamBackground: true),
      const Color(0xFF7C3AED),
    );
    expect(
      praiseTagBorderColor(PraiseTagTone.neutral, onCreamBackground: true),
      isNull,
    );
  });

  test('praiseTagOnCanonicalColor usa branco em pes, cias e avulsos', () {
    expect(praiseTagOnCanonicalColor(PraiseTagTone.pes), Colors.white);
    expect(praiseTagOnCanonicalColor(PraiseTagTone.cias), Colors.white);
    expect(praiseTagOnCanonicalColor(PraiseTagTone.avulsos), Colors.white);
    expect(
      praiseTagOnCanonicalColor(PraiseTagTone.coletanea4),
      const Color(0xFF140B08),
    );
    expect(
      praiseTagOnCanonicalColor(PraiseTagTone.coletanea5),
      const Color(0xFF140B08),
    );
  });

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

  testWidgets('paridade de tamanho (+0px no wrapper e sem inflar a pílula)', (
    tester,
  ) async {
    const sampleText = 'Louvor';
    await tester.pumpWidget(
      _host(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PraiseTagPill(
              key: ValueKey('defaultNeutral'),
              label: sampleText,
              toneSource: 'Diversos',
            ),
            const PraiseTagPill(
              key: ValueKey('defaultColored'),
              label: sampleText,
              toneSource: 'CIAs',
            ),
            PraiseTagPill(
              key: const ValueKey('wrapperNeutral'),
              label: sampleText,
              toneSource: 'Diversos',
              compact: true,
              onCreamBackground: false,
              borderRadius: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                child: const Text(sampleText),
              ),
            ),
            PraiseTagPill(
              key: const ValueKey('wrapperColored'),
              label: sampleText,
              toneSource: 'Avulsos',
              compact: true,
              onCreamBackground: false,
              borderRadius: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                child: const Text(sampleText),
              ),
            ),
          ],
        ),
      ),
    );

    final defaultNeutralSize = tester.getSize(
      find.byKey(const ValueKey('defaultNeutral')),
    );
    final defaultColoredSize = tester.getSize(
      find.byKey(const ValueKey('defaultColored')),
    );
    // Peso w700 + letterSpacing -0,07 + borda 1,0px (vs 1,25px neutra) não
    // infla a pílula colorida.
    expect(defaultColoredSize.width, lessThanOrEqualTo(defaultNeutralSize.width));
    expect(
      (defaultColoredSize.width - defaultNeutralSize.width).abs(),
      lessThanOrEqualTo(3.0),
    );
    expect(
      (defaultColoredSize.height - defaultNeutralSize.height).abs(),
      lessThanOrEqualTo(1.0),
    );

    final wrapperNeutralSize = tester.getSize(
      find.byKey(const ValueKey('wrapperNeutral')),
    );
    final wrapperColoredSize = tester.getSize(
      find.byKey(const ValueKey('wrapperColored')),
    );
    expect(wrapperColoredSize, wrapperNeutralSize);
  });

  testWidgets('modo wrapper: halo, núcleo contínuo e elipse envolvem o child', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        PraiseTagPill(
          label: 'CIAs · Louvor',
          compact: true,
          onCreamBackground: false,
          borderRadius: 20,
          child: Container(
            color: AppColors.card,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: const Text('CIAs · Louvor'),
          ),
        ),
      ),
    );

    final painter = _beamPainter(tester, PraiseTagTone.cias);
    expect(painter.palette.base, PraiseTagColors.cias);
    expect(painter.onCreamBackground, isFalse);
    final haloPositioned = tester.widget<Positioned>(
      find
          .ancestor(
            of: find.byKey(PraiseTagPill.beamKey(PraiseTagTone.cias)),
            matching: find.byType(Positioned),
          )
          .first,
    );
    expect(haloPositioned.left, 8.0);
    expect(haloPositioned.right, 8.0);
    expect(
      find.byKey(PraiseTagPill.coreBeamKey(PraiseTagTone.cias)),
      findsOneWidget,
    );
    expect(
      find.byKey(PraiseTagPill.innerAccentKey(PraiseTagTone.cias)),
      findsOneWidget,
    );
    expect(find.byKey(PraiseTagPill.foregroundKey), findsNothing);
  });

  testWidgets('tag neutra: sem feixe nem elipse, miolo dourado neutro atual', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const PraiseTagPill(label: 'Diversos')));

    expect(_anyBeamOrAccent(), findsNothing);
    final foreground = tester.widget<Container>(
      find.byKey(PraiseTagPill.foregroundKey),
    );
    final decoration = foreground.decoration as BoxDecoration;
    expect(decoration.color, AppColors.gold.withValues(alpha: 0.2));
  });

  testWidgets('onCreamBackground false configura emissão escura no painter', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PraiseTagPill(label: 'PES', onCreamBackground: false)),
    );

    final painter = _beamPainter(tester, PraiseTagTone.pes);
    expect(painter.onCreamBackground, isFalse);
    expect(painter.tone, PraiseTagTone.pes);
    expect(
      find.byKey(PraiseTagPill.coreBeamKey(PraiseTagTone.pes)),
      findsOneWidget,
    );
    expect(
      find.byKey(PraiseTagPill.innerAccentKey(PraiseTagTone.pes)),
      findsOneWidget,
    );
  });

  testWidgets('excluded suprime o feixe e aplica o cinza de exclusão', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PraiseTagPill(label: 'CIAs · Louvor', excluded: true)),
    );

    expect(_anyBeamOrAccent(), findsNothing);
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

    final painter = _beamPainter(tester, PraiseTagTone.coletanea4);
    expect(painter.tone, PraiseTagTone.coletanea4);
    expect(painter.palette.base, PraiseTagColors.coletanea4);
  });
}
