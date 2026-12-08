import 'package:coldigui/core/theme/app_typography.dart';
import 'package:coldigui/core/theme/color_extensions.dart';
import 'package:coldigui/core/tutorial/presentation/providers/tutorial_provider.dart';
import 'package:coldigui/core/widgets/golden_tagged_container.dart';
import 'package:coldigui/features/catalog/presentation/providers/catalog_filters_provider.dart';
import 'package:coldigui/features/catalog/presentation/widgets/catalog_filter_sections.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

/// Notifier para override programático de expansão do painel de filtros.
class FiltersPanelExpandedNotifier extends Notifier<bool?> {
  FiltersPanelExpandedNotifier(this.scope);

  final CatalogFilterScope scope;

  @override
  bool? build() => null;

  void set(bool? value) => state = value;
}

/// Override programático para expansão do painel de filtros (ex.: tutoriais).
/// Quando `null`, segue o estado interno de expansão do usuário.
final filtersPanelExpandedOverrideProvider =
    NotifierProvider.family<
      FiltersPanelExpandedNotifier,
      bool?,
      CatalogFilterScope
    >(FiltersPanelExpandedNotifier.new);

/// Painel de filtros colapsável com container dourado (§5.2).
///
/// Usado na página inicial e na /biblioteca, com o mesmo conteúdo
/// ([CatalogFilterSections]). Com algum filtro ativo o cabeçalho mostra
/// [AppLocalizations.filtersActiveCount] (aberto ou colapsado): filtros
/// gravados restringem a busca mesmo sem nada na URL. Sem filtros, colapsado
/// mostra [AppLocalizations.filtersTapToExpand].
///
/// Cabeçalho compacto: [GoldenTaggedContainer.compactContentPaddingFor] e
/// altura intrínseca alinham texto e chevron.
class FiltersPanel extends ConsumerStatefulWidget {
  const FiltersPanel({
    super.key,
    this.initiallyExpanded = false,
    this.scope = CatalogFilterScope.home,
  });

  /// Expande ao montar quando há filtro ativo (da URL ou gravado).
  final bool initiallyExpanded;

  /// Escopo de filtros associado à tela (página inicial ou biblioteca).
  final CatalogFilterScope scope;

  @override
  ConsumerState<FiltersPanel> createState() => _FiltersPanelState();
}

class _FiltersPanelState extends ConsumerState<FiltersPanel> {
  late var _expanded = widget.initiallyExpanded;

  @override
  void didUpdateWidget(FiltersPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.initiallyExpanded && widget.initiallyExpanded) {
      _expanded = true;
    }
  }

  void _toggle() {
    final override =
        ref.read(filtersPanelExpandedOverrideProvider(widget.scope));
    final current = override ?? _expanded;
    ref
        .read(filtersPanelExpandedOverrideProvider(widget.scope).notifier)
        .set(null);
    setState(() => _expanded = !current);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final activeCount = ref.watch(
      catalogFiltersProviderFor(widget.scope)
          .select((filters) => filters.activeCount),
    );
    final override =
        ref.watch(filtersPanelExpandedOverrideProvider(widget.scope));
    final isExpanded = override ?? _expanded;

    final header = activeCount > 0
        ? l10n.filtersActiveCount(activeCount)
        : isExpanded
        ? l10n.filtersTitle
        : l10n.filtersTapToExpand;

    return Semantics(
      expanded: isExpanded,
      child: GoldenTaggedContainer(
        label: l10n.filtersTitle,
        onTap: isExpanded ? null : _toggle,
        contentPadding: isExpanded
            ? GoldenTaggedContainer.expandedSectionPaddingFor(context)
            : GoldenTaggedContainer.compactContentPaddingFor(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _toggle,
                    child: Text(
                      header,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w500,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
                if (activeCount > 0) ...[
                  const SizedBox(width: 8),
                  SpotlightGuideTarget(
                    id: 'filters-clear-action',
                    child: OutlinedButton.icon(
                      onPressed: () => ref
                          .read(catalogFiltersProviderFor(widget.scope).notifier)
                          .clear(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.title,
                        side: const BorderSide(color: AppColors.gold, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 28),
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: AppTypography.label.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      icon: const Icon(Icons.filter_alt_off, size: 15),
                      label: Text(l10n.filtersClear),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                if (isExpanded) ...[
                  SpotlightGuideTarget(
                    id: 'filters-info',
                    child: IconButton(
                      tooltip: l10n.tutorialTooltipHowToUseFilters,
                      onPressed: () {
                        ref
                            .read(tutorialControllerProvider)
                            .startFiltersTutorial(context, widget.scope);
                      },
                      icon: const Icon(
                        Icons.info_outline,
                        color: AppColors.title,
                        size: 20,
                      ),
                      style: IconButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(32, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                ],
                InkWell(
                  onTap: _toggle,
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: AppColors.title,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            if (isExpanded) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: CatalogFilterSections(scope: widget.scope),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Abre os filtros do catálogo em Bottom Sheet (usado na Home mobile `< 700 px`).
Future<void> showCatalogFiltersBottomSheet(
  BuildContext context, {
  CatalogFilterScope scope = CatalogFilterScope.home,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _CatalogFiltersBottomSheet(scope: scope),
  );
}

class _CatalogFiltersBottomSheet extends ConsumerWidget {
  const _CatalogFiltersBottomSheet({required this.scope});

  final CatalogFilterScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final activeCount = ref.watch(
      catalogFiltersProviderFor(scope).select((f) => f.activeCount),
    );
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 560, maxHeight: maxHeight),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.fromBorderSide(
              BorderSide(color: AppColors.gold, width: 1.5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.title.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
                child: Row(
                  children: [
                    const Icon(Icons.tune, color: AppColors.title, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        activeCount > 0
                            ? l10n.filtersActiveCount(activeCount)
                            : l10n.filtersTitle,
                        style: AppTypography.headline.copyWith(
                          fontSize: 18,
                          color: AppColors.title,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.tutorialTooltipHowToUseFilters,
                      onPressed: () {
                        ref
                            .read(tutorialControllerProvider)
                            .startFiltersTutorial(context, scope);
                      },
                      icon: const Icon(
                        Icons.info_outline,
                        color: AppColors.title,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.carouselListClose,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: AppColors.title),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: AppColors.gold.withValues(alpha: 0.35),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: CatalogFilterSections(scope: scope),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.title,
                          side: const BorderSide(
                            color: AppColors.gold,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: activeCount == 0
                            ? null
                            : () => ref
                                  .read(
                                    catalogFiltersProviderFor(scope).notifier,
                                  )
                                  .clear(),
                        icon: const Icon(Icons.filter_alt_off, size: 18),
                        label: Text(l10n.filtersClear),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.title,
                          foregroundColor: AppColors.textLight,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.check, size: 18),
                        label: Text(l10n.filtersViewResults),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

