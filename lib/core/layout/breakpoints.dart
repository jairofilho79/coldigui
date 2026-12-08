import 'package:flutter/widgets.dart';

/// Largura mínima para o split view do leitor (A.6) e para a cifra em duas
/// colunas (C9).
const double kWideLayoutBreakpoint = 900;

/// Largura mínima para exibir a sidebar fixa em modo compacto (`700–1023 px`,
/// cobrindo iPad Mini `744 px`, iPad Air `820 px` e iPad 11" retrato `834 px`).
/// Abaixo disto, a navegação lateral abre como Drawer via botão hambúrguer.
const double kSidebarCompactBreakpoint = 700;

/// Largura mínima para exibir a sidebar expandida por padrão e o grid de
/// duas colunas na Home (`>= 1024 px`: iPad 13" retrato, tablets em paisagem
/// e desktop).
const double kSidebarExpandedBreakpoint = 1024;

/// Modo de apresentação da navegação principal do shell.
enum ShellNavigationMode {
  /// `< 700 px`: menu lateral em `Drawer` acionado pela AppBar.
  drawer,

  /// `700–1023 px`: sidebar compacta (`68 px`) expansível em overlay.
  compactSidebar,

  /// `>= 1024 px`: sidebar expandida (`248 px`) retrátil inline.
  expandedSidebar,
}

/// Resolve o [ShellNavigationMode] para a largura [width].
ShellNavigationMode shellNavigationModeFor(double width) {
  if (width < kSidebarCompactBreakpoint) return ShellNavigationMode.drawer;
  if (width < kSidebarExpandedBreakpoint) {
    return ShellNavigationMode.compactSidebar;
  }
  return ShellNavigationMode.expandedSidebar;
}

/// `true` quando [width] já cabe o layout largo.
bool isWideWidth(double width) => width >= kWideLayoutBreakpoint;

/// `true` quando a largura atual de [context] já cabe o layout largo.
bool isWideLayout(BuildContext context) =>
    isWideWidth(MediaQuery.sizeOf(context).width);
