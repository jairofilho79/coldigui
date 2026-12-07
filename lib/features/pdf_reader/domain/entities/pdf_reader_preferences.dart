/// Modo de encaixe da página no viewport do leitor PDF (UC-11 Fase 2.3).
enum PdfFitMode {
  /// Encaixa a página pela altura do viewport (`page-fit` na PWA).
  pageFit,

  /// Encaixa a página pela largura do viewport (`page-width` na PWA).
  pageWidth;

  /// Serializa para [StorageKeys.pdfPreferredFitMode].
  String toStorageString() => switch (this) {
    PdfFitMode.pageFit => 'page-fit',
    PdfFitMode.pageWidth => 'page-width',
  };

  /// Restaura a partir de SharedPreferences; retorna `null` se inválido.
  static PdfFitMode? fromStorageString(String? value) => switch (value) {
    'page-fit' => PdfFitMode.pageFit,
    'page-width' => PdfFitMode.pageWidth,
    _ => null,
  };

  /// Alterna entre page-fit e page-width (toggle da AppBar).
  PdfFitMode toggle() =>
      this == PdfFitMode.pageFit ? PdfFitMode.pageWidth : PdfFitMode.pageFit;
}

/// Modo de navegação por toque simples na área do documento do leitor PDF.
enum PdfPageTapMode {
  /// Toque na tela não troca de página (padrão).
  disabled,

  /// 25% esquerda volta, 50% centro neutro, 25% direita avança.
  quarters,

  /// 50% esquerda volta, 50% direita avança.
  halves;

  /// Serializa para [StorageKeys.pdfTapNavigationMode].
  String toStorageString() => switch (this) {
    PdfPageTapMode.disabled => 'disabled',
    PdfPageTapMode.quarters => 'quarters',
    PdfPageTapMode.halves => 'halves',
  };

  /// Restaura a partir de SharedPreferences; retorna `null` se inválido.
  static PdfPageTapMode? fromStorageString(String? value) => switch (value) {
    'disabled' => PdfPageTapMode.disabled,
    'quarters' => PdfPageTapMode.quarters,
    'halves' => PdfPageTapMode.halves,
    _ => null,
  };
}

/// Preferências de visualização e navegação do leitor PDF (UC-11).
///
/// Duas páginas lado a lado em viewport largo é automático no modo de rolagem
/// vertical contínua quando o fit efetivo é `pageFit` — ver
/// `pdfReaderEffectiveSpreadEnabledProvider` e `spreadPageLayout`.
class PdfReaderViewSettings {
  const PdfReaderViewSettings({
    required this.fitMode,
    this.horizontalSwipeEnabled = false,
    this.verticalScrollEnabled = true,
    this.tapNavigationMode = PdfPageTapMode.disabled,
  });

  final PdfFitMode fitMode;

  /// Habilita swipe horizontal com trava de página inteira (avança ou volta 1).
  final bool horizontalSwipeEnabled;

  /// Habilita scroll vertical contínuo entre páginas.
  final bool verticalScrollEnabled;

  /// Modo de toque na tela para troca de página.
  final PdfPageTapMode tapNavigationMode;

  /// Default: page-fit, scroll vertical contínuo ligado, swipe horizontal e
  /// toque na tela desligados.
  static const defaults = PdfReaderViewSettings(
    fitMode: PdfFitMode.pageFit,
    horizontalSwipeEnabled: false,
    verticalScrollEnabled: true,
    tapNavigationMode: PdfPageTapMode.disabled,
  );

  /// `true` quando o toque na tela (`25%/25%` ou `50%/50%`) está ativo.
  bool get isTapNavigationEnabled =>
      tapNavigationMode != PdfPageTapMode.disabled;

  /// Só permite desligar o deslize horizontal se outro método estiver ativo.
  bool get canDisableHorizontalSwipe =>
      !horizontalSwipeEnabled || verticalScrollEnabled || isTapNavigationEnabled;

  /// Só permite desligar a rolagem vertical se outro método estiver ativo.
  bool get canDisableVerticalScroll =>
      !verticalScrollEnabled || horizontalSwipeEnabled || isTapNavigationEnabled;

  /// Só permite desativar o toque na tela se deslize ou rolagem estiver ativo.
  bool get canDisableTapNavigation =>
      horizontalSwipeEnabled || verticalScrollEnabled;

  /// Garante as invariantes de navegação:
  /// 1. Deslize horizontal e rolagem vertical nunca ficam ativos juntos.
  /// 2. Pelo menos um método (deslize, rolagem ou toque) permanece ativo.
  PdfReaderViewSettings normalized() {
    var horizontal = horizontalSwipeEnabled;
    var vertical = verticalScrollEnabled;

    if (horizontal && vertical) {
      vertical = false;
    }

    if (!horizontal && !vertical && !isTapNavigationEnabled) {
      vertical = true;
    }

    if (horizontal == horizontalSwipeEnabled &&
        vertical == verticalScrollEnabled) {
      return this;
    }

    return copyWith(
      horizontalSwipeEnabled: horizontal,
      verticalScrollEnabled: vertical,
    );
  }

  PdfReaderViewSettings copyWith({
    PdfFitMode? fitMode,
    bool? horizontalSwipeEnabled,
    bool? verticalScrollEnabled,
    PdfPageTapMode? tapNavigationMode,
  }) {
    return PdfReaderViewSettings(
      fitMode: fitMode ?? this.fitMode,
      horizontalSwipeEnabled:
          horizontalSwipeEnabled ?? this.horizontalSwipeEnabled,
      verticalScrollEnabled:
          verticalScrollEnabled ?? this.verticalScrollEnabled,
      tapNavigationMode: tapNavigationMode ?? this.tapNavigationMode,
    );
  }
}
