import 'package:coldigui/features/catalog/domain/utils/praise_tag_tone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('extractPraiseParentTag', () {
    test('segmento anterior ao primeiro « · »', () {
      expect(extractPraiseParentTag('PES · 9.2026'), 'PES');
      expect(
        extractPraiseParentTag('Coletânea 2018 - 4ª Ed. · Dedicação'),
        'Coletânea 2018 - 4ª Ed.',
      );
    });

    test('nunca quebra no hífen da coletânea', () {
      expect(
        extractPraiseParentTag('Coletânea 2027 - 5ª Ed.'),
        'Coletânea 2027 - 5ª Ed.',
      );
    });

    test('apara espaços e aceita «·» sem espaços ao redor', () {
      expect(extractPraiseParentTag('  PES  '), 'PES');
      expect(extractPraiseParentTag('CIAs·Louvor'), 'CIAs');
      expect(extractPraiseParentTag('Avulsos'), 'Avulsos');
    });
  });

  group('resolvePraiseTagTone — 5 tags pai', () {
    final positives = <String, PraiseTagTone>{
      'Coletânea 2018 - 4ª Ed.': PraiseTagTone.coletanea4,
      'Coletânea 2018 - 4ª Ed. · Dedicação': PraiseTagTone.coletanea4,
      'Coletânea 2018 - 4ª Ed. · Crianças e Adolescentes':
          PraiseTagTone.coletanea4,
      'Coletânea 2027 - 5ª Ed.': PraiseTagTone.coletanea5,
      'Coletânea 2027 - 5ª Ed. · Corinhos': PraiseTagTone.coletanea5,
      'Coletânea 2027 - 5ª Ed. · Adoração e Exaltação do Senhor':
          PraiseTagTone.coletanea5,
      'PES': PraiseTagTone.pes,
      'PES · tef26': PraiseTagTone.pes,
      'PES · 9.2026': PraiseTagTone.pes,
      'CIAs': PraiseTagTone.cias,
      'CIAs · Louvor': PraiseTagTone.cias,
      'CIAs · Morte Ressurreição e Salvação': PraiseTagTone.cias,
      'Avulsos': PraiseTagTone.avulsos,
      'Avulsos · GLTM': PraiseTagTone.avulsos,
      'Avulsos · Silmar Correia': PraiseTagTone.avulsos,
    };
    positives.forEach((tag, tone) {
      test('«$tag» → $tone', () {
        expect(resolvePraiseTagTone(tag), tone);
      });
    });

    test('variações de caixa, acento e ano/edição abreviados', () {
      expect(
        resolvePraiseTagTone('coletanea 4 edicao'),
        PraiseTagTone.coletanea4,
      );
      expect(
        resolvePraiseTagTone('COLETÂNEA 2018 - 4ª ED.'),
        PraiseTagTone.coletanea4,
      );
      expect(
        resolvePraiseTagTone('Coletânea 4ª Ed · Dedicação'),
        PraiseTagTone.coletanea4,
      );
      expect(
        resolvePraiseTagTone('Coletânea 2027 - 5 Edição'),
        PraiseTagTone.coletanea5,
      );
      expect(resolvePraiseTagTone('pes'), PraiseTagTone.pes);
      expect(resolvePraiseTagTone('cias · clamor'), PraiseTagTone.cias);
      expect(resolvePraiseTagTone('AVULSOS'), PraiseTagTone.avulsos);
    });

    test('Unicode NFD (marcas combinantes) normaliza', () {
      // «Coletânea 5ª Edição» decomposto: â = a + U+0302, ç = c + U+0327.
      expect(
        resolvePraiseTagTone('Coleta\u0302nea 5ª Edic\u0327a\u0303o'),
        PraiseTagTone.coletanea5,
      );
      expect(resolvePraiseTagTone('CIAs · clamor'), PraiseTagTone.cias);
    });
  });

  group('resolvePraiseTagTone — neutros obrigatórios', () {
    for (final tag in [
      'Cultos Especiais · Casamento',
      'Sugestões · Senhoras',
      'Diversos',
      'Diversos · weider',
      'Coletânea',
      'Coletânea 3ª Ed.',
      'Coletânea 2018',
      'Pesquisa',
      'Esperança',
      'Notícias',
      'Avulso',
      '',
    ]) {
      test('«$tag» → neutral', () {
        expect(resolvePraiseTagTone(tag), PraiseTagTone.neutral);
      });
    }
  });
}
