import '../../../../core/utils/louvor_search_tokens.dart';
import 'catalog_tag_hierarchy.dart';

/// Tom visual de uma tag de louvor (PRD-CORES-TAGS-LOUVORES §4).
///
/// Só as 5 tags pai do catálogo Coldigom ganham cor canônica; qualquer outra
/// etiqueta é [neutral] e mantém o estilo neutro da superfície que a exibe.
enum PraiseTagTone { coletanea4, pes, coletanea5, cias, avulsos, neutral }

/// Marcas diacríticas combinantes (Unicode NFD) removidas na normalização —
/// equivalente lógico ao NFC para fins de comparação.
final RegExp _combiningMarks = RegExp(r'[\u0300-\u036f]');
final RegExp _whitespaceRun = RegExp(r'\s+');

/// Segmento anterior ao primeiro `·` (`U+00B7`) de [tag], com `trim()`:
/// `PES · 9.2026` → `PES`; `Coletânea 2018 - 4ª Ed. · Dedicação` →
/// `Coletânea 2018 - 4ª Ed.` (nunca quebra no hífen, que faz parte do nome
/// da tag pai das coletâneas). Sem `·`, devolve a própria [tag] aparada.
String extractPraiseParentTag(String tag) {
  final trimmed = tag.trim();
  var cut = trimmed.indexOf(catalogTagHierarchySeparator);
  if (cut < 0) cut = trimmed.indexOf('·');
  return cut < 0 ? trimmed : trimmed.substring(0, cut).trim();
}

/// Normaliza o segmento pai para comparação: minúsculas, sem acentos
/// (pré-compostos via [LouvorSearchTokens.normalize] e combinantes NFD
/// removidos), sem pontuação decorativa (`.`/`-`) e com espaços colapsados.
/// `Coletânea 2018 - 4ª Ed.` → `coletanea 2018 4a ed`.
String _normalizeParentTag(String parent) {
  final stripped = parent.replaceAll(_combiningMarks, '');
  final lowered = LouvorSearchTokens.normalize(stripped)
      .replaceAll('ª', 'a')
      .replaceAll('.', '')
      .replaceAll('-', '');
  return lowered.replaceAll(_whitespaceRun, ' ').trim();
}

final RegExp _coletanea4Pattern = RegExp(
  r'^coletanea( 2018)? 4\s*a?\s*ed(icao)?$',
);
final RegExp _coletanea5Pattern = RegExp(
  r'^coletanea( 2027)? 5\s*a?\s*ed(icao)?$',
);

/// Resolve o [PraiseTagTone] de [tag] pela tag pai (primeiro segmento).
///
/// Correspondência restrita e sem substring: `pes`/`cias`/`avulsos` exigem
/// igualdade exata do segmento pai normalizado (`Pesquisa`, `Notícias` e
/// `Avulso` ficam [PraiseTagTone.neutral]); coletâneas exigem o número da
/// edição (`Coletânea` genérico fica neutro).
PraiseTagTone resolvePraiseTagTone(String tag) {
  final parent = _normalizeParentTag(extractPraiseParentTag(tag));
  if (parent.isEmpty) return PraiseTagTone.neutral;
  if (_coletanea4Pattern.hasMatch(parent)) return PraiseTagTone.coletanea4;
  if (_coletanea5Pattern.hasMatch(parent)) return PraiseTagTone.coletanea5;
  return switch (parent) {
    'pes' => PraiseTagTone.pes,
    'cias' => PraiseTagTone.cias,
    'avulsos' => PraiseTagTone.avulsos,
    _ => PraiseTagTone.neutral,
  };
}
