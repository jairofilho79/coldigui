import 'package:flutter/material.dart';

/// Partes visuais de um rótulo de acorde para renderização fiel ao PDF oficial.
///
/// Exemplo:
/// - `Fm7` → `base: 'Fm'`, `superscript: '7'`, `bass: ''`
/// - `Dbmaj7` → `base: 'Db'`, `superscript: 'maj7'`, `bass: ''`
/// - `Eb9/G` → `base: 'Eb'`, `superscript: '9'`, `bass: '/G'`
/// - `Eb(sus4)` → `base: 'Eb'`, `superscript: '(sus4)'`, `bass: ''`
/// - `Bbm7(add11)` → `base: 'Bbm'`, `superscript: '7(add11)'`, `bass: ''`
class ChordLabelParts {
  const ChordLabelParts({
    required this.base,
    this.superscript = '',
    this.bass = '',
  });

  final String base;
  final String superscript;
  final String bass;

  String get full => '$base$superscript$bass';
}

final _chordRootRe = RegExp(r'^([A-G][#b]?)(.*)$');
final _minorPrefixRe = RegExp(r'^(m(?!aj))(.*)$');

/// Separa [label] em tônica (+ `m` menor), sufixo sobrescrito e baixo `/Nota`.
///
/// Marcadores não musicais (ex.: `*2x`) ficam inteiros em [ChordLabelParts.base].
ChordLabelParts splitChordLabelParts(String label) {
  if (label.isEmpty || label.startsWith('*')) {
    return ChordLabelParts(base: label);
  }

  final slashIndex = label.indexOf('/');
  final mainPart = slashIndex == -1 ? label : label.substring(0, slashIndex);
  final bassPart = slashIndex == -1 ? '' : label.substring(slashIndex);

  final rootMatch = _chordRootRe.firstMatch(mainPart);
  if (rootMatch == null) {
    return ChordLabelParts(base: label);
  }

  final root = rootMatch.group(1)!;
  final ext = rootMatch.group(2) ?? '';
  if (ext.isEmpty) {
    return ChordLabelParts(base: root, bass: bassPart);
  }

  final minorMatch = _minorPrefixRe.firstMatch(ext);
  if (minorMatch != null) {
    return ChordLabelParts(
      base: '$root${minorMatch.group(1)}',
      superscript: minorMatch.group(2) ?? '',
      bass: bassPart,
    );
  }

  return ChordLabelParts(base: root, superscript: ext, bass: bassPart);
}

/// Rótulo de acorde com extensões em sobrescrito alinhado ao estilo PDF.
class ChordLabelText extends StatelessWidget {
  const ChordLabelText({
    required this.label,
    required this.style,
    super.key,
  });

  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final parts = splitChordLabelParts(label);
    final baseSize = style.fontSize ?? 13.0;
    final topPad = baseSize * 0.14;

    if (parts.superscript.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: topPad),
        child: Text(label, style: style, softWrap: false),
      );
    }

    final supStyle = style.copyWith(
      fontSize: baseSize * 0.70,
      height: 1.0,
      fontWeight: style.fontWeight ?? FontWeight.w700,
    );

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.only(top: topPad),
        child: Text.rich(
          softWrap: false,
          TextSpan(
            style: style,
            children: [
              TextSpan(text: parts.base),
              WidgetSpan(
                alignment: PlaceholderAlignment.top,
                child: Text(
                  parts.superscript,
                  style: supStyle,
                  softWrap: false,
                ),
              ),
              if (parts.bass.isNotEmpty) TextSpan(text: parts.bass),
            ],
          ),
        ),
      ),
    );
  }
}
