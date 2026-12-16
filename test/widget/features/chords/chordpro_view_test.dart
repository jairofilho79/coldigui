import 'package:coldigui/core/theme/app_typography.dart';
import 'package:coldigui/features/chords/domain/entities/chordpro_song.dart';
import 'package:coldigui/features/chords/domain/usecases/parse_chordpro.dart';
import 'package:coldigui/features/chords/presentation/theme/chord_reader_theme.dart';
import 'package:coldigui/features/chords/presentation/utils/chord_label_spans.dart';
import 'package:coldigui/features/chords/presentation/utils/transpose_label_memo.dart';
import 'package:coldigui/features/chords/presentation/widgets/chordpro_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// [ChordProView] é um sliver — precisa estar dentro de um [CustomScrollView],
/// nunca direto no `body` de um [Scaffold].
Widget _host(Widget sliver) {
  return MaterialApp(
    home: Scaffold(body: CustomScrollView(slivers: [sliver])),
  );
}

Future<void> _pump(
  WidgetTester tester,
  String source, {
  ChordReaderMode mode = ChordReaderMode.light,
}) {
  return tester.pumpWidget(
    _host(ChordProView(song: parseChordPro(source), palette: mode.palette)),
  );
}

void main() {
  testWidgets('desenha barra na celula encostada', (tester) async {
    await _pump(tester, 'ha[Cm]bi\n');

    expect(find.byKey(chordBarKey(0, 1)), findsOneWidget);
    expect(find.text('Cm'), findsOneWidget);
    expect(find.text('bi'), findsOneWidget);
  });

  testWidgets('nao desenha barra na celula solta', (tester) async {
    await _pump(tester, 'Deus e Amor [C]\n');

    expect(find.byKey(chordBarKey(0, 1)), findsNothing);
    expect(find.text('C'), findsOneWidget);
  });

  testWidgets('preserva espacamento multiplo no texto', (tester) async {
    await _pump(tester, 'Deus e Amor   [C]\n');

    expect(find.text('Deus e Amor   '), findsOneWidget);
  });

  testWidgets('um espaco e tres espacos renderizam textos diferentes', (
    tester,
  ) async {
    await _pump(tester, 'Deus e Amor [C]\n');
    expect(find.text('Deus e Amor '), findsOneWidget);
    expect(find.text('Deus e Amor   '), findsNothing);
  });

  testWidgets('tres espacos ocupam mais largura que um espaco', (tester) async {
    // find.text casa por Text.data, entao um softWrap/overflow que engula os
    // espacos passaria verde. So a largura renderizada prova a promessa.
    await _pump(tester, 'Deus e Amor [C]\nDeus e Amor   [C]\n');

    expect(
      tester.getSize(find.text('Deus e Amor   ')).width,
      greaterThan(tester.getSize(find.text('Deus e Amor ')).width),
    );
  });

  testWidgets(
    'respeita espacamento entre acordes quando ha espacos apos a letra',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 600,
                child: CustomScrollView(
                  slivers: [
                    ChordProView(
                      song: parseChordPro(
                        'O cla[Gm7]mor da meia-noite se ouvi[A(Sus4)]rá. [A]\n',
                      ),
                      palette: ChordReaderMode.light.palette,
                      fontSize: 15,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final a1 = tester.getTopLeft(find.text('A'));
      final sus1 = tester.getTopRight(
        find.byWidgetPredicate(
          (w) => w is ChordLabelText && w.label == 'A(Sus4)',
        ),
      );
      // O acorde A não colide com A(Sus4) mesmo com 1 espaço
      expect(a1.dx - sus1.dx, greaterThanOrEqualTo(10.0));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 600,
                child: CustomScrollView(
                  slivers: [
                    ChordProView(
                      song: parseChordPro(
                        'O cla[Gm7]mor da meia-noite se ouvi[A(Sus4)]rá.         [A]\n',
                      ),
                      palette: ChordReaderMode.light.palette,
                      fontSize: 15,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final a2 = tester.getTopLeft(find.text('A'));
      final sus2 = tester.getTopRight(
        find.byWidgetPredicate(
          (w) => w is ChordLabelText && w.label == 'A(Sus4)',
        ),
      );

      // Espaços adicionais aumentam expressivamente a distância entre os acordes
      expect(a2.dx - sus2.dx, greaterThan(a1.dx - sus1.dx + 30.0));
    },
  );

  testWidgets('celula sem acorde quebra em vez de ser cortada', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const long = 'Quando eu contemplo a cruz gloriosa em que ';
    await _pump(tester, '$long[C]morreu\n');

    final size = tester.getSize(find.text(long));
    expect(size.width, lessThanOrEqualTo(360));
    // Quebrou em duas linhas: sem softWrap seria uma linha so, cortada.
    expect(size.height, greaterThan(20));
  });

  testWidgets('renderiza comentario de diretiva', (tester) async {
    await _pump(tester, '{comment: Instrumentos: C Am}\nletra\n');

    expect(find.text('Instrumentos: C Am'), findsOneWidget);
  });

  testWidgets('nao renderiza comentario de autoria ;', (tester) async {
    await _pump(tester, '; recado de pipeline\nletra\n');

    expect(find.textContaining('recado de pipeline'), findsNothing);
  });

  testWidgets('paleta escura muda a cor da letra', (tester) async {
    await _pump(tester, 'letra\n', mode: ChordReaderMode.dark);

    final text = tester.widget<Text>(find.text('letra'));
    expect(text.style?.color, ChordReaderMode.dark.palette.lyric);
    expect(text.style?.color, isNot(ChordReaderMode.light.palette.lyric));
  });

  group('melhorias de leitura', () {
    testWidgets('zebra listra linhas de letra alternadas', (tester) async {
      await _pump(tester, 'linha um\nlinha dois\nlinha tres\nlinha quatro\n');

      // Índice par sem faixa, ímpar com faixa.
      expect(find.byKey(chordStripeKey(0)), findsNothing);
      expect(find.byKey(chordStripeKey(1)), findsOneWidget);
      expect(find.byKey(chordStripeKey(2)), findsNothing);
      expect(find.byKey(chordStripeKey(3)), findsOneWidget);
    });

    testWidgets('estrofe nao desloca a alternancia da zebra', (tester) async {
      // Sem contar só linhas de letra, a quebra entre estrofes faria a listra
      // "pular" e duas linhas seguidas ficariam com o mesmo fundo.
      await _pump(tester, 'um\ndois\n\n\ntres\nquatro\n');

      expect(find.byKey(chordStripeKey(1)), findsOneWidget);
      expect(find.byKey(chordStripeKey(2)), findsNothing);
      expect(find.byKey(chordStripeKey(3)), findsOneWidget);
    });

    testWidgets('faixa usa a cor da paleta (não transparente) nos dois modos', (
      tester,
    ) async {
      await _pump(tester, 'um\ndois\n');
      var container = tester.widget<Container>(find.byKey(chordStripeKey(1)));
      expect(container.color, ChordReaderMode.light.palette.stripe);
      expect(container.color, isNot(Colors.transparent));

      await _pump(tester, 'um\ndois\n', mode: ChordReaderMode.dark);
      container = tester.widget<Container>(find.byKey(chordStripeKey(1)));
      expect(container.color, ChordReaderMode.dark.palette.stripe);
      expect(container.color, isNot(Colors.transparent));
    });

    testWidgets('frase quebrada em sub-linhas mantém uma faixa só', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(220, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await _pump(
        tester,
        'curta\n[G]uma frase comprida com varias celulas [C]seguindo a linha\n',
      );

      expect(find.byKey(chordStripeKey(1)), findsOneWidget);
    });

    testWidgets('scroll legado de 2 colunas continua a paridade na direita', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final source = List.generate(12, (i) => 'linha $i\n').join();
      await tester.pumpWidget(
        _host(
          ChordProView(
            song: parseChordPro(source),
            palette: ChordReaderMode.light.palette,
            columns: 2,
          ),
        ),
      );

      // Sem o offset, a direita repetiria as chaves 1, 3, 5 da esquerda.
      expect(find.byKey(chordStripeKey(1)), findsOneWidget);
      expect(find.byKey(chordStripeKey(3)), findsOneWidget);
      expect(find.byKey(chordStripeKey(7)), findsOneWidget);
    });

    testWidgets('fontSize escala letra e acorde juntos', (tester) async {
      await tester.pumpWidget(
        _host(
          ChordProView(
            song: parseChordPro('ha[Cm]bi\n'),
            palette: ChordReaderMode.light.palette,
            fontSize: 24,
          ),
        ),
      );

      final lyric = tester.widget<Text>(find.text('bi'));
      final chord = tester.widget<Text>(find.text('Cm'));
      expect(lyric.style?.fontSize, 24);
      // Proporção 13/16 preservada para o rótulo não descolar da sílaba.
      expect(chord.style?.fontSize, closeTo(24 * 13 / 16, 0.01));
    });

    testWidgets('transposicao muda os acordes e nao a letra', (tester) async {
      await tester.pumpWidget(
        _host(
          ChordProView(
            song: parseChordPro('{key: G}\n\nha[G]bi [Am]ta [D7/F#]la\n'),
            palette: ChordReaderMode.light.palette,
            semitones: 2,
          ),
        ),
      );

      expect(find.text('A'), findsOneWidget);
      expect(find.text('Bm'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is ChordLabelText && w.label == 'E7/G#',
        ),
        findsOneWidget,
      );
      // A letra segue intacta.
      expect(find.text('bi '), findsOneWidget);
      expect(find.text('ta '), findsOneWidget);
      // E os rótulos originais sumiram.
      expect(find.text('G'), findsNothing);
      expect(find.text('Am'), findsNothing);
    });

    testWidgets('transposicao respeita a grafia do tom de destino', (
      tester,
    ) async {
      // G subindo um vira Lab (bemois), nao Sol# (oito sustenidos).
      await tester.pumpWidget(
        _host(
          ChordProView(
            song: parseChordPro('{key: G}\n\nca[G]sa [C]la\n'),
            palette: ChordReaderMode.light.palette,
            semitones: 1,
          ),
        ),
      );

      expect(find.text('Ab'), findsOneWidget);
      expect(find.text('Db'), findsOneWidget);
      expect(find.text('G#'), findsNothing);
    });

    testWidgets('transposicao nao mexe em marcadores como [*2x]', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          ChordProView(
            song: parseChordPro('{key: G}\n\nca[*2x]sa\n'),
            palette: ChordReaderMode.light.palette,
            semitones: 3,
          ),
        ),
      );

      expect(find.text('*2x'), findsOneWidget);
    });
  });

  group('auto-fit (valorAutoFit)', () {
    ChordProSong songWithCells(List<ChordCell> cells) =>
        ChordProSong(key: 'G', lines: [ChordProLyricLine(cells)]);

    double? fit(ChordProSong song, double available) =>
        computeChordAutoFitFontSize(
          song: song,
          referenceFontSize: 16,
          availableWidth: available,
          semitones: 0,
          textScaler: TextScaler.noScaling,
        );

    testWidgets('maior frase dita o tamanho e escala com a largura', (
      tester,
    ) async {
      // Fonte Ahem: cada glifo mede exatamente o fontSize (16 aqui).
      // 'abcd' a 16 = 64px; em 320px de coluna o fit é 16 * 320/64 = 80,
      // menos a margem de segurança de 3% da régua (77.6).
      final song = songWithCells(const [ChordCell(chord: 'G', text: 'abcd')]);
      expect(fit(song, 320), closeTo(77.6, 0.1));
      expect(fit(song, 640), closeTo(155.2, 0.1));
      expect(fit(song, 48), closeTo(11.64, 0.1));

      // Linha curta extra não muda o encaixe (quem manda é a maior).
      final withShort = ChordProSong(
        key: 'G',
        lines: [
          const ChordProLyricLine([ChordCell(text: 'oi')]),
          ...song.lines,
        ],
      );
      expect(fit(withShort, 320), closeTo(77.6, 0.1));
    });

    testWidgets('acorde mais largo que a sílaba conta na largura', (
      tester,
    ) async {
      final narrowChord = songWithCells(const [
        ChordCell(chord: 'G', text: 'ab'),
      ]);
      final wideChord = songWithCells(const [
        ChordCell(chord: 'Cmaj7', text: 'ab'),
      ]);
      expect(fit(wideChord, 640), lessThan(fit(narrowChord, 640)!));
    });

    testWidgets('sem linha de letra não há fit', (tester) async {
      final onlyChords = ChordProSong(
        key: 'G',
        lines: [
          const ChordProCommentLine('nota'),
          const ChordProLyricLine([
            ChordCell(chord: 'G', text: ' '),
            ChordCell(chord: 'C', text: ''),
          ]),
        ],
      );
      expect(fit(onlyChords, 320), isNull);
      expect(fit(const ChordProSong(lines: []), 320), isNull);
    });
  });

  group('memo de transposicao (A14)', () {
    testWidgets('usa o memo em vez de recalcular direto', (tester) async {
      var calls = 0;
      final memo = TransposeLabelMemo(
        transpose: (chord, semitones, {required bool preferFlats}) {
          calls++;
          return 'X';
        },
      );

      await tester.pumpWidget(
        _host(
          ChordProView(
            song: parseChordPro('ha[Cm]bi [Cm]la\n'),
            palette: ChordReaderMode.light.palette,
            semitones: 1,
            memo: memo,
          ),
        ),
      );

      // As duas celulas [Cm] batem na mesma chave: o memo poupa a segunda.
      expect(find.text('X'), findsNWidgets(2));
      expect(calls, 1);
    });
  });

  group('colunas em tela larga (C9)', () {
    testWidgets('columns 1 renderiza tudo numa lista so', (tester) async {
      final source = List.generate(40, (i) => 'linha $i\n').join();

      await tester.pumpWidget(
        _host(
          ChordProView(
            song: parseChordPro(source),
            palette: ChordReaderMode.light.palette,
          ),
        ),
      );

      expect(find.text('linha 0'), findsOneWidget);
      expect(find.byType(SliverCrossAxisGroup), findsNothing);

      // A lista e virtualizada (A14): a ultima linha so aparece apos rolar.
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -4000),
        3000,
      );
      await tester.pumpAndSettle();
      expect(find.text('linha 39'), findsOneWidget);
    });

    testWidgets('columns 2 com linhas suficientes divide em duas listas', (
      tester,
    ) async {
      final source = List.generate(40, (i) => 'linha $i\n').join();

      await tester.pumpWidget(
        _host(
          ChordProView(
            song: parseChordPro(source),
            palette: ChordReaderMode.light.palette,
            columns: 2,
          ),
        ),
      );

      expect(find.byType(SliverCrossAxisGroup), findsOneWidget);
      // Nenhuma linha se perde na divisão: a primeira fica na esquerda, a
      // ultima (apos rolar) na direita.
      expect(find.text('linha 0'), findsOneWidget);

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -4000),
        3000,
      );
      await tester.pumpAndSettle();
      expect(find.text('linha 39'), findsOneWidget);
    });

    testWidgets(
      'columns 2 com poucas linhas cai para uma coluna cheia (sem SliverCrossAxisGroup)',
      (tester) async {
        // splitLinesForColumns só divide a partir de 24 linhas — com menos,
        // a segunda coluna ficaria vazia mesmo com columns: 2. Sem o
        // fallback, o conteúdo renderizaria preso à metade esquerda da
        // largura, com a direita em branco — em vez disso cai para o
        // SliverList de coluna única, ocupando a largura inteira.
        await tester.pumpWidget(
          _host(
            ChordProView(
              song: parseChordPro('so uma linha\n'),
              palette: ChordReaderMode.light.palette,
              columns: 2,
            ),
          ),
        );

        expect(find.text('so uma linha'), findsOneWidget);
        expect(find.byType(SliverCrossAxisGroup), findsNothing);
      },
    );
  });

  group('recuo de acorde solto preservado', () {
    testWidgets('solto no inicio da linha mantem os espacos iniciais', (
      tester,
    ) async {
      // No PDF o rótulo solto fica antes da sílaba, com branco entre eles:
      // os espaços iniciais da célula são esse recuo e não podem ser aparados.
      await _pump(tester, '[G]     Por onde quer\n');

      expect(find.text('     Por onde quer'), findsOneWidget);
      final gX = tester
          .getTopLeft(
            find.byWidgetPredicate(
              (w) => w is ChordLabelText && w.label == 'G',
            ),
          )
          .dx;
      final lyricX = tester.getTopLeft(find.text('     Por onde quer')).dx;
      // Rótulo na borda da célula; sílaba recuada pelos espaços iniciais.
      expect(gX, closeTo(lyricX, 1.0));
    });

    testWidgets('solto no meio da linha recua a silaba pelos espacinhos', (
      tester,
    ) async {
      await _pump(tester, 'vida, [C]   e[Am]terna\n');

      expect(find.text('   e'), findsOneWidget);
      final cX = tester
          .getTopLeft(
            find.byWidgetPredicate(
              (w) => w is ChordLabelText && w.label == 'C',
            ),
          )
          .dx;
      final eCellX = tester.getTopLeft(find.text('   e')).dx;
      expect(cX, closeTo(eCellX, 1.0));
    });
  });

  group('acordes suspensos e introducao', () {
    testWidgets(
      'acordes suspensos consecutivos tem espacamento e nao colidem',
      (tester) async {
        await _pump(tester, '[A(Sus4)] [A]\n');

        final sus4Finder = find.byWidgetPredicate(
          (w) => w is ChordLabelText && w.label == 'A(Sus4)',
        );
        final aFinder = find.text('A');

        expect(sus4Finder, findsOneWidget);
        expect(aFinder, findsOneWidget);

        final sus4TopRight = tester.getTopRight(sus4Finder);
        final aTopLeft = tester.getTopLeft(aFinder);

        // Distância entre o fim de A(Sus4) e o início de A deve ser >= 16px (nunca colados em 0px)
        expect(aTopLeft.dx - sus4TopRight.dx, greaterThanOrEqualTo(16.0));
      },
    );

    testWidgets('acordes sem espacos tambem nao colidem', (tester) async {
      await _pump(tester, '[Dm][C]\n');

      final dmTopRight = tester.getTopRight(find.text('Dm'));
      final cTopLeft = tester.getTopLeft(find.text('C'));

      expect(cTopLeft.dx - dmTopRight.dx, greaterThanOrEqualTo(16.0));
    });

    testWidgets('mais espacos aumentam a distancia entre acordes suspensos', (
      tester,
    ) async {
      await _pump(tester, '[Dm] [C]\n[Dm]    [C]\n');

      final dms = find.text('Dm');
      final cs = find.text('C');

      final dist1Space =
          tester.getTopLeft(cs.first).dx - tester.getTopRight(dms.first).dx;
      final dist4Spaces =
          tester.getTopLeft(cs.last).dx - tester.getTopRight(dms.last).dx;

      expect(dist4Spaces, greaterThan(dist1Space));
    });

    testWidgets(
      'acordes de introducao ficam em linha estilo PDF ao lado de Introdução:',
      (tester) async {
        const source =
            'Introdução: [Dm]    [C6(add9)]\n'
            '[A]  [Dm]\n';

        await _pump(tester, source);

        final introFinder = find.text('Introdução:');
        final dm1Finder = find.text('Dm');
        final aFinder = find.text('A');

        expect(introFinder, findsOneWidget);
        expect(dm1Finder, findsNWidgets(2));
        expect(aFinder, findsOneWidget);

        final introRight = tester.getTopRight(introFinder);
        final dmTop = tester.getTopLeft(dm1Finder.first);

        // No estilo PDF, o primeiro acorde fica alinhado na mesma linha ao lado de Introdução:
        expect(dmTop.dx, greaterThan(introRight.dx));
      },
    );

    testWidgets(
      'sufixo (2x) apos o ultimo acorde nao desclassifica a introducao inline',
      (tester) async {
        const source =
            'Introdução: [A] [F#m] [D] [Bm] [E] (2x)\n'
            'Instrumentos: [A] [F#m] [D] [Bm] [E] [A]\n';

        await _pump(tester, source);

        final introFinder = find.text('Introdução:');
        final suffixFinder = find.text('(2x)');
        expect(introFinder, findsOneWidget);
        expect(suffixFinder, findsOneWidget);

        // PDF: rótulo, acordes e o (2x) na mesma fileira, compactos. Antes
        // do fix, o (2x) desclassificava a linha de acordes e ela desenhava
        // em duas fileiras (rótulo acima, acordes espaçados, (2x) abaixo).
        final labelTop = tester.getTopLeft(introFinder).dy;
        final firstChordTop = tester.getTopLeft(find.text('A').first).dy;
        final suffixTop = tester.getTopLeft(suffixFinder).dy;
        expect((suffixTop - labelTop).abs(), lessThan(4));
        expect((firstChordTop - labelTop).abs(), lessThan(4));

        // E o (2x) vem depois do último acorde da sequência, colado nele.
        final lastE = find.text('E').first;
        expect(
          tester.getTopLeft(suffixFinder).dx,
          greaterThan(tester.getTopRight(lastE).dx),
        );
      },
    );

    testWidgets(
      'estilo PDF usa fonte OpenSans, sobrescrito e rotulo Coro sobrio',
      (tester) async {
        await _pump(
          tester,
          '{comment: Coro}\n[Fm7]En[Dbmaj7]tro na ca[Eb(sus4)]sa\n',
        );

        final coroText = tester.widget<Text>(find.text('Coro'));
        expect(coroText.style?.fontStyle, FontStyle.italic);
        expect(coroText.style?.fontWeight, FontWeight.w700);
        expect(coroText.style?.fontFamily, AppTypography.sansFamily);

        final lyricText = tester.widget<Text>(find.text('En'));
        expect(lyricText.style?.fontFamily, AppTypography.sansFamily);

        expect(find.byType(ChordLabelText), findsNWidgets(3));
        expect(
          find.byWidgetPredicate(
            (w) => w is ChordLabelText && w.label == 'Fm7',
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is ChordLabelText && w.label == 'Dbmaj7',
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is ChordLabelText && w.label == 'Eb(sus4)',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
