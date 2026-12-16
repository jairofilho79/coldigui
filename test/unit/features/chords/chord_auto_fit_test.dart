import 'package:coldigui/features/chords/domain/entities/chord_reader_font_size.dart';
import 'package:coldigui/features/chords/presentation/utils/chord_auto_fit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('effectiveChordFontSize', () {
    test('auto ligado passa de 28 sem teto', () {
      expect(
        effectiveChordFontSize(
          base: 16,
          valorAutoFit: 40,
          autoFitEnabled: true,
        ),
        40,
      );
    });

    test('auto ligado encolhe abaixo do base em coluna estreita (7.1)', () {
      expect(
        effectiveChordFontSize(
          base: 16,
          valorAutoFit: 14,
          autoFitEnabled: true,
        ),
        14,
      );
      // Abaixo do piso de legibilidade, mantém o piso.
      expect(
        effectiveChordFontSize(base: 16, valorAutoFit: 9, autoFitEnabled: true),
        ChordReaderFontSize.min,
      );
    });

    test('auto desligado ou sem medição usa o base exato', () {
      expect(
        effectiveChordFontSize(
          base: 20,
          valorAutoFit: 40,
          autoFitEnabled: false,
        ),
        20,
      );
      expect(
        effectiveChordFontSize(
          base: 20,
          valorAutoFit: null,
          autoFitEnabled: true,
        ),
        20,
      );
    });
  });

  group('chordManualMaxFontSize (teto dinâmico 7.2)', () {
    test('max(28, valorAutoFit)', () {
      expect(chordManualMaxFontSize(null), 28);
      expect(chordManualMaxFontSize(20), 28);
      expect(chordManualMaxFontSize(44), 44);
    });
  });

  group('ChordReaderFontSize com teto dinâmico', () {
    test('increase respeita o teto e nunca trunca valor acima dele', () {
      expect(ChordReaderFontSize.increase(28, maxValue: 40), 30);
      expect(ChordReaderFontSize.increase(40, maxValue: 40), 40);
      expect(ChordReaderFontSize.increase(44, maxValue: 40), 44);
      expect(ChordReaderFontSize.canIncrease(28, maxValue: 40), isTrue);
      expect(ChordReaderFontSize.canIncrease(40, maxValue: 40), isFalse);
    });

    test('decrease a partir de valor acima de 28 sobe normalmente', () {
      expect(ChordReaderFontSize.decrease(44), 42);
      expect(ChordReaderFontSize.clampStored(44), 44);
      expect(ChordReaderFontSize.clampStored(8), ChordReaderFontSize.min);
    });
  });

  group('manualFontSizeAfterTap', () {
    test('parte do efetivo, não do base (toque com auto-fit ligado)', () {
      // Efetivo 40 vindo do auto-fit; o toque manual anda a partir dele —
      // mexer só no base (16) deixaria a tela igual.
      expect(
        manualFontSizeAfterTap(efetivo: 40, isIncrease: false, manualMax: 40),
        38,
      );
      expect(
        manualFontSizeAfterTap(efetivo: 14, isIncrease: true, manualMax: 28),
        16,
      );
    });

    test('respeita o teto vigente e o piso de 12', () {
      expect(
        manualFontSizeAfterTap(efetivo: 40, isIncrease: true, manualMax: 40),
        40,
      );
      expect(
        manualFontSizeAfterTap(efetivo: 12, isIncrease: false, manualMax: 28),
        ChordReaderFontSize.min,
      );
    });
  });
}
