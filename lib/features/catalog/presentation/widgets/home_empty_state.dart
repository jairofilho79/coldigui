import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/route_paths.dart';
import '../../../../core/routing/shell_navigation.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../carousel/domain/entities/carousel_item.dart';
import '../../../carousel/presentation/widgets/carousel_louvor_chip.dart';
import '../../../coldigom/presentation/providers/coldigom_catalog_providers.dart';
import '../../domain/entities/catalog_material.dart';
import '../providers/catalog_filters_provider.dart';
import '../providers/catalog_material_lookup_provider.dart';
import '../providers/home_search_state.dart';
import '../providers/open_material_provider.dart';
import '../providers/recently_opened_provider.dart';

/// Largura de cada cartão na «janela deslizante» de recentes (C6).
const _recentCardWidth = 220.0;

/// Estado vazio da Home (C4) — renderizado por `HomeSearchResultsSliver` no
/// lugar do antigo `SizedBox.shrink()`.
///
/// Dois ramos mutuamente exclusivos, escolhidos só por [HomeSearchState.query]
/// (o chamador só monta este widget quando `state.groups` já está vazio):
/// - sem consulta: chips "abertos recentemente" + hint de busca (o cartão da
///   lista ativa que a onda 4 pôs aqui saiu na 4.2: a barra do carousel já
///   mostra a lista, o louvor em foco e o botão de abrir — product owner);
/// - consulta sem resultado: "nenhum louvor" + dicas + limpar filtros (se
///   houver algum ativo) + aviso de catálogo incompleto (sem rede e sem
///   catálogo local).
class HomeEmptyState extends ConsumerWidget {
  const HomeEmptyState({required this.state, super.key});

  final HomeSearchState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: state.isEmptyQuery
          ? const _NoQueryContent()
          : _NoResultsContent(state: state),
    );
  }
}

/// Material resolvido por id para os cartões/chips desta tela — mesmo
/// vocabulário do `openMaterialProvider` (C.5).
CatalogMaterial? _resolveMaterial(CatalogMaterialLookup lookup, String id) {
  final louvor = lookup.louvor(id);
  if (louvor != null) return PdfMaterial(louvor);
  final chord = lookup.chord(id);
  if (chord != null) return ChordMaterialRef(chord);
  final gesture = lookup.gesture(id);
  if (gesture != null) return GestureMaterialRef(gesture);
  final score = lookup.score(id);
  if (score != null) return ScoreMaterialRef(score);
  final track = lookup.audioTrack(id);
  if (track != null) return AudioMaterial(track);
  return null;
}

/// Adapta um [CatalogMaterial] já resolvido para o `item` que
/// [CarouselLouvorChip] espera — o mesmo chip da barra de playlist do leitor
/// (C6): a borda dourada e a linha "classificação · categoria" vêm de graça.
CarouselItem _toCarouselItem(CatalogMaterial material, int index) {
  final (numero, nome, classificacao) = switch (material) {
    PdfMaterial(:final louvor) => (
      louvor.numero,
      louvor.nome,
      louvor.classificacao,
    ),
    ChordMaterialRef(:final chord) => (
      chord.numero,
      chord.nome,
      chord.classificacao,
    ),
    GestureMaterialRef(:final gesture) => (
      gesture.numero,
      gesture.nome,
      gesture.classificacao,
    ),
    ScoreMaterialRef(:final score) => (
      score.numero,
      score.nome,
      score.classificacao,
    ),
    AudioMaterial(:final track) => (
      track.numero,
      track.nome,
      track.classificacao,
    ),
    YoutubeMaterialRef(material: final youtube) => (
      youtube.numero,
      youtube.nome,
      youtube.classificacao,
    ),
    LyricsMaterial(:final numero, :final nome) => (numero, nome, ''),
  };
  return CarouselItem(
    materialId: material.id,
    kind: material.kind,
    index: index,
    numero: numero,
    nome: nome,
    categoria: material.categoria,
    classificacao: classificacao,
  );
}

class _NoQueryContent extends ConsumerWidget {
  const _NoQueryContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final recentIds = ref.watch(recentlyOpenedProvider);
    final lookup = ref.watch(catalogMaterialLookupProvider);

    final recentMaterials = <CatalogMaterial>[
      for (final id in recentIds) ?_resolveMaterial(lookup, id),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recentMaterials.isNotEmpty) ...[
          // Cartão creme próprio (C6, feedback do product owner): a seção
          // não fica mais solta sobre o fundo vinho do `Scaffold` — mesmo
          // contraste que os demais cards do tema (`AppColors.card` + borda
          // dourada do `CardThemeData`).
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.homeEmptyRecent,
                    style: AppTypography.label.copyWith(color: AppColors.title),
                  ),
                  const SizedBox(height: 8),
                  // «Janela deslizante» (C6): rolagem horizontal em vez de
                  // `Wrap` — a seção nunca cresce verticalmente, e o teto de
                  // [kRecentlyOpenedMaxSize] já garante no máximo 5 cartões.
                  SizedBox(
                    height: carouselChipBarHeight,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: recentMaterials.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final material = recentMaterials[index];
                        return SizedBox(
                          width: _recentCardWidth,
                          child: CarouselLouvorChip(
                            key: ValueKey(material.id),
                            item: _toCarouselItem(material, index),
                            onTap: () => ref
                                .read(openMaterialProvider)
                                .open(context, ref, material),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 540;
            final shortcuts = [
              _EmptyShortcutCard(
                icon: Icons.playlist_play,
                iconColor: AppColors.goldLight,
                title: l10n.tabPlaylists,
                onTap: () {
                  if (GoRouter.maybeOf(context) != null) {
                    goToShellDestination(context, RoutePaths.playlists);
                  }
                },
              ),
              _EmptyShortcutCard(
                icon: Icons.library_books,
                iconColor: AppColors.goldLight,
                title: l10n.libraryTitle,
                onTap: () {
                  if (GoRouter.maybeOf(context) != null) {
                    goToShellDestination(context, RoutePaths.library);
                  }
                },
              ),
              _EmptyShortcutCard(
                icon: Icons.cloud_download,
                iconColor: AppColors.offlineReady,
                title: l10n.offlineTitle,
                onTap: () {
                  if (GoRouter.maybeOf(context) != null) {
                    goToShellDestination(context, RoutePaths.offline);
                  }
                },
              ),
            ];

            if (compact) {
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in shortcuts)
                    SizedBox(
                      width: (constraints.maxWidth - 8) / 2,
                      child: s,
                    ),
                ],
              );
            }

            return Row(
              children: [
                for (var i = 0; i < shortcuts.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: shortcuts[i]),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            l10n.homeEmptyHint,
            // Fundo vinho do `Scaffold` da Home (product owner, onda 4.1):
            // `AppTypography.hint()` é vinho, pensado para o card creme.
            style: AppTypography.hint().copyWith(
              color: AppColors.textLight.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _EmptyShortcutCard extends StatelessWidget {
  const _EmptyShortcutCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.btnBackground,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.gold.withValues(alpha: 0.28),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    color: AppColors.textLight,
                    fontSize: 13,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: AppColors.gold.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoResultsContent extends ConsumerWidget {
  const _NoResultsContent({required this.state});

  final HomeSearchState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final hasActiveFilter = !ref.watch(catalogFiltersProvider).isEmpty;
    // §5.5: com catálogo Coldigom local a busca já respondeu do índice — o
    // aviso só faz sentido quando não há catálogo nenhum no aparelho.
    // `state.offline` já é o sinal de "o remoto nem foi chamado" (não dá
    // para reusar `remoteFailed`: com a redefinição da task 1 ele é sempre
    // `false` quando offline). O índice fica por último no `&&` de
    // propósito: o curto-circuito evita hidratar/ler Isar quando o aviso já
    // não apareceria por outro motivo.
    final showColdigomOffline =
        state.offline && ref.watch(coldigomSearchIndexProvider).isEmpty;

    // Fundo vinho do `Scaffold` da Home (product owner, onda 4.1):
    // `AppTypography.body`/`hint()` e o `foregroundColor` default de
    // `OutlinedButton` (`colorScheme.primary`) são vinho, pensados para o
    // card creme — este estado vazio precisa de branco explícito.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.homeNoResults(state.query),
          style: AppTypography.body.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textLight,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.homeNoResultsTips,
          style: AppTypography.hint().copyWith(
            color: AppColors.textLight.withValues(alpha: 0.7),
          ),
        ),
        if (hasActiveFilter) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textLight,
              side: BorderSide(
                color: AppColors.textLight.withValues(alpha: 0.7),
              ),
            ),
            onPressed: () => ref.read(catalogFiltersProvider.notifier).clear(),
            icon: const Icon(Icons.filter_alt_off, size: 18),
            label: Text(l10n.homeClearFilters),
          ),
        ],
        if (showColdigomOffline) ...[
          const SizedBox(height: 12),
          Text(
            l10n.homeColdigomOffline,
            style: AppTypography.body.copyWith(
              color: AppColors.textLight.withValues(alpha: 0.75),
            ),
          ),
        ],
      ],
    );
  }
}
