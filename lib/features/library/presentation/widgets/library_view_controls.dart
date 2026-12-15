import 'package:coldigui/core/theme/app_typography.dart';
import 'package:coldigui/core/widgets/golden_tagged_container.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import 'library_pagination_controls.dart';
import 'library_sort_selector.dart';

/// UC-03 — Painel de ordenação e paginação da biblioteca.
///
/// Agrupa [LibrarySortSelector] e [LibraryPaginationControls] num único
/// [GoldenTaggedContainer] (tag [AppLocalizations.libraryViewTitle]) com
/// hierarquia visual consistente com a Home.
///
/// Consumido pela [HomeScreen] quando o modo Biblioteca está ativo. O resumo de resultados
/// ([LibraryResultsSummary]) é renderizado dentro de [LibraryPaginationControls],
/// no mesmo card Visualização.
class LibraryViewControls extends StatelessWidget {
  const LibraryViewControls({super.key, this.compact = false});

  /// Mobile (<600px): paddings internos menores — o card rola junto com a
  /// lista no celular (ver `CatalogPaginatedSwipeView.listHeader`).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return GoldenTaggedContainer(
      label: l10n.libraryViewTitle,
      contentPadding: compact
          ? const EdgeInsets.fromLTRB(12, 16, 12, 8)
          : const EdgeInsets.fromLTRB(12, 20, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.sortByLabel, style: AppTypography.label),
          const SizedBox(height: 8),
          const SpotlightGuideTarget(
            id: 'library-sort-selector',
            child: LibrarySortSelector(),
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: compact ? 8 : 12),
            child: const Divider(height: 1),
          ),
          const SpotlightGuideTarget(
            id: 'library-pagination-controls',
            child: LibraryPaginationControls(),
          ),
        ],
      ),
    );
  }
}
