import 'package:flutter_test/flutter_test.dart';
import 'package:coldigui/features/chords/presentation/utils/chord_label_spans.dart';

void main() {
  group('splitChordLabelParts', () {
    test('mantem acordes simples e marcadores sem sobrescrito', () {
      for (final simple in ['G', 'Cm', 'Bbm', 'F#m', '*2x', '']) {
        final parts = splitChordLabelParts(simple);
        expect(parts.base, simple);
        expect(parts.superscript, isEmpty);
        expect(parts.bass, isEmpty);
        expect(parts.full, simple);
      }
    });

    test('separa extensoes em sobrescrito mantendo tom e m menor na base', () {
      final fm7 = splitChordLabelParts('Fm7');
      expect(fm7.base, 'Fm');
      expect(fm7.superscript, '7');
      expect(fm7.bass, isEmpty);

      final dbMaj7 = splitChordLabelParts('Dbmaj7');
      expect(dbMaj7.base, 'Db');
      expect(dbMaj7.superscript, 'maj7');
      expect(dbMaj7.bass, isEmpty);

      final aSus4 = splitChordLabelParts('A(Sus4)');
      expect(aSus4.base, 'A');
      expect(aSus4.superscript, '(Sus4)');
      expect(aSus4.bass, isEmpty);

      final bbm7Add11 = splitChordLabelParts('Bbm7(add11)');
      expect(bbm7Add11.base, 'Bbm');
      expect(bbm7Add11.superscript, '7(add11)');
      expect(bbm7Add11.bass, isEmpty);
    });

    test('preserva baixo /Nota apos o sobrescrito', () {
      final fmSlashEb = splitChordLabelParts('Fm/Eb');
      expect(fmSlashEb.base, 'Fm');
      expect(fmSlashEb.superscript, isEmpty);
      expect(fmSlashEb.bass, '/Eb');

      final eb9SlashG = splitChordLabelParts('Eb9/G');
      expect(eb9SlashG.base, 'Eb');
      expect(eb9SlashG.superscript, '9');
      expect(eb9SlashG.bass, '/G');

      final e7SlashGSharp = splitChordLabelParts('E7/G#');
      expect(e7SlashGSharp.base, 'E');
      expect(e7SlashGSharp.superscript, '7');
      expect(e7SlashGSharp.bass, '/G#');

      final gSlashB = splitChordLabelParts('G/B');
      expect(gSlashB.base, 'G');
      expect(gSlashB.superscript, isEmpty);
      expect(gSlashB.bass, '/B');
    });
  });
}
