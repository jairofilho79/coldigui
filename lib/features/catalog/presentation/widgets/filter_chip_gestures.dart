import 'package:flutter/material.dart';

/// Envolve um chip ou item de filtro para expor o atalho rápido de «Ocultar»
/// via toque longo (mobile/tablet) ou clique direito (desktop/web), sem
/// interferir no toque simples.
class FilterExcludeShortcutWrapper extends StatelessWidget {
  const FilterExcludeShortcutWrapper({
    super.key,
    required this.onExcludeShortcut,
    required this.child,
  });

  final VoidCallback? onExcludeShortcut;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (onExcludeShortcut == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onLongPress: onExcludeShortcut,
      onSecondaryTap: onExcludeShortcut,
      child: child,
    );
  }
}
