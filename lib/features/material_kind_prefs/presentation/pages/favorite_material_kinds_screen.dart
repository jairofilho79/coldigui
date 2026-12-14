import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../../core/errors/user_message_for.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/color_extensions.dart';
import '../../../../core/utils/louvor_search_tokens.dart';
import '../../../../core/widgets/golden_tagged_container.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../../auth/presentation/widgets/google_sign_in_button.dart';
import '../../../coldigom/data/models/praise_dto.dart';
import '../../../coldigom/presentation/providers/coldigom_catalog_providers.dart';
import '../../domain/entities/material_kind_prefs.dart';
import '../../domain/entities/material_favorite_policy.dart';
import '../providers/coldigom_material_kinds_provider.dart';
import '../providers/material_kind_prefs_provider.dart';
import '../providers/material_kind_prefs_sync_provider.dart';
import '../providers/favorite_material_options_provider.dart';
import '../providers/material_types_for_kind_provider.dart';
import '../widgets/material_kind_card.dart';
import '../widgets/material_type_preference_control.dart';

/// «Materiais favoritos»: até [kMaxFavoriteMaterialKinds] material kinds
/// Coldigom em ordem de preferência. Salva a cada mudança — sem botão.
///
/// Sub-página do Perfil como Sobre/Offline: sem `Scaffold`/`AppBar` próprio
/// (o header e a seta de voltar vêm do [ShellScaffold]/[PlpcgPrimaryAppBar]).
/// Visual no padrão da Pesquisar: texto branco no fundo escuro, busca em
/// [GoldenTaggedContainer] e linhas como chip vinho com borda dourada
/// ([MaterialKindCard]).
///
/// Deslogado vê só o convite para entrar (a preferência é da conta), mas a
/// rota existe para quem chega por URL.
class FavoriteMaterialKindsScreen extends ConsumerStatefulWidget {
  const FavoriteMaterialKindsScreen({super.key});

  static const double _maxContentWidth = 896;

  @override
  ConsumerState<FavoriteMaterialKindsScreen> createState() =>
      _FavoriteMaterialKindsScreenState();
}

class _FavoriteMaterialKindsScreenState
    extends ConsumerState<FavoriteMaterialKindsScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  var _searchFocused = false;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onSearchFocusChanged);
  }

  void _onSearchFocusChanged() {
    if (_searchFocus.hasFocus == _searchFocused) return;
    setState(() => _searchFocused = _searchFocus.hasFocus);
  }

  @override
  void dispose() {
    _searchFocus.removeListener(_onSearchFocusChanged);
    _searchFocus.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _persist(Future<void> Function() write) async {
    try {
      await write();
    } on Object catch (error, stack) {
      AppLogger.of('material-kind-prefs')
          .error('Não foi possível salvar favoritos', error, stack);
      if (!mounted) return;
      showAppSnackbar(
        context,
        userMessageFor(AppLocalizations.of(context)!, error),
      );
    }
  }

  Future<void> _save(List<String> kindIds) => _persist(
    () => ref.read(materialKindPrefsProvider.notifier).save(kindIds),
  );

  Future<void> _setPreferredType(String kindId, String type) => _persist(
    () => ref
        .read(materialKindPrefsProvider.notifier)
        .setPreferredType(kindId, type),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).asData?.value;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: FavoriteMaterialKindsScreen._maxContentWidth,
        ),
        child: user == null ? _signedOut(l10n) : _signedIn(l10n),
      ),
    );
  }

  Widget _signedOut(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: SpotlightGuideTarget(
        id: 'fav-signin-prompt',
        child: Column(
          children: [
            Text(
              l10n.favoriteMaterialKindsSignInPrompt,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: AppColors.textLight),
            ),
            const SizedBox(height: 16),
            const GoogleSignInButton(),
          ],
        ),
      ),
    );
  }

  Widget _signedIn(AppLocalizations l10n) {
    final prefsAsync = ref.watch(materialKindPrefsProvider);
    final kindsAsync = ref.watch(coldigomMaterialKindsProvider);
    final syncState = ref.watch(materialKindPrefsSyncProvider);
    // `.value` (não `.asData?.value`): quando o provider recarrega porque o
    // auth reemitiu (refresh de token), o Riverpod 3 entrega `AsyncLoading`
    // com o valor anterior — `asData` seria `null` e a lista colapsaria para
    // «Nenhum favorito ainda» por um frame (mesma correção do rank provider).
    final prefs = prefsAsync.value ?? MaterialKindPrefs.empty;
    final kinds = kindsAsync.value ?? const <ColdigomMaterialKindDto>[];
    String nameFor(ColdigomMaterialKindDto kind) => kind.id.startsWith('type:')
        ? MaterialTypePreferenceControl.labelFor(l10n, kind.id.substring(5))
        : kind.name;
    final labels = {
      for (final kind in kinds) kind.id: nameFor(kind),
      kLyricsFavoriteKindId: l10n.lyricsTab,
    };
    final typesByKind = {
      for (final kind in kinds)
        kind.id:
            ref.watch(materialTypesForKindProvider(kind.id)).value ??
            const <String>[],
    };
    final chosen = prefs.kindIds;
    final full = chosen.length >= kMaxFavoriteMaterialKinds;
    final normalizedQuery = LouvorSearchTokens.normalize(_query);
    final candidates = [
      for (final kind in kinds)
        if (!chosen.contains(kind.id) &&
            (normalizedQuery.isEmpty ||
                LouvorSearchTokens.normalize(
                  '${nameFor(kind)} ${typesByKind[kind.id]!.map((type) => MaterialTypePreferenceControl.labelFor(l10n, type)).join(' ')}',
                ).contains(normalizedQuery)))
          kind,
    ];
    // Online, cada toque fica `pendingPush` só pelos ms até o push: a linha
    // só aparece se a rodada não está em curso (ou já falhou), senão piscaria
    // a cada edição.
    final showSyncPending =
        (prefs.pendingPush && !syncState.isSyncing) ||
        syncState.lastErrorCause != null;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          sliver: SliverList.list(
            children: [
              SpotlightGuideTarget(
                id: 'fav-intro-help',
                child: Text(
                  l10n.favoriteMaterialKindsHelp(kMaxFavoriteMaterialKinds),
                  style: AppTypography.body.copyWith(
                    color: AppColors.textLight,
                  ),
                ),
              ),
              if (showSyncPending) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.cloud_off,
                      size: 16,
                      color: AppColors.textLight.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        syncState.lastErrorCause == null
                            ? l10n.favoriteMaterialKindsSyncPending
                            : '${l10n.favoriteMaterialKindsSyncPending} — '
                                  '${userMessageFor(l10n, syncState.lastErrorCause!)}',
                        style: _secondaryText,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              SpotlightGuideTarget(
                id: 'fav-current-section',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionLabel(
                      l10n.favoriteMaterialKindsYours(
                        chosen.length,
                        kMaxFavoriteMaterialKinds,
                      ),
                    ),
                    if (chosen.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          l10n.favoriteMaterialKindsEmpty,
                          style: _secondaryText,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverReorderableList(
            itemCount: chosen.length,
            // `onReorderItem` (não o `onReorder` obsoleto) já entrega
            // `newIndex` ajustado para a lista sem o item removido.
            onReorderItem: (oldIndex, newIndex) {
              final next = [...chosen];
              final moved = next.removeAt(oldIndex);
              next.insert(newIndex, moved);
              _save(next);
            },
            // O item arrastado vai para uma `OverlayEntry`, fora da árvore
            // do `Scaffold`; o `proxyDecorator` destaca o card elevado com
            // leve escala e aura/borda dourada durante o arraste.
            proxyDecorator: (child, index, animation) {
              return AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  final t = Curves.easeInOut.transform(animation.value);
                  return Transform.scale(
                    scale: 1.0 + 0.02 * t,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          bottom: 8,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.35 * t,
                                  ),
                                  blurRadius: 16 * t,
                                  offset: Offset(0, 8 * t),
                                ),
                                BoxShadow(
                                  color: AppColors.goldGlow.withValues(
                                    alpha: 0.55 * t,
                                  ),
                                  blurRadius: 14 * t,
                                  spreadRadius: 1 * t,
                                ),
                              ],
                            ),
                          ),
                        ),
                        child!,
                        Positioned.fill(
                          bottom: 8,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.goldLight.withValues(
                                    alpha: t,
                                  ),
                                  width: 2.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                child: child,
              );
            },
            itemBuilder: (context, index) {
              final id = chosen[index];
              return MaterialKindCard(
                key: ValueKey('fav-$id'),
                leading: ReorderableDragStartListener(
                  index: index,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: MetaData(
                      behavior: HitTestBehavior.opaque,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 48,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${index + 1}',
                              style: AppTypography.headline.copyWith(
                                color: AppColors.goldLight,
                              ),
                            ),
                            const Icon(
                              Icons.drag_handle,
                              size: 18,
                              color: AppColors.textLight,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                title: labels[id] ?? l10n.favoriteMaterialKindsUnknownKind,
                content: MaterialTypePreferenceControl(
                  kindId: id,
                  kindName: labels[id] ?? l10n.favoriteMaterialKindsUnknownKind,
                  preferredType: prefs.preferredTypeByKind[id],
                  onChanged: (type) => _setPreferredType(id, type),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_up),
                      tooltip: l10n.favoriteMaterialKindsMoveUp,
                      color: AppColors.textLight,
                      disabledColor: AppColors.textLight.withValues(
                        alpha: 0.35,
                      ),
                      onPressed: index == 0
                          ? null
                          : () {
                              final next = [...chosen];
                              next.insert(index - 1, next.removeAt(index));
                              _save(next);
                            },
                    ),
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down),
                      tooltip: l10n.favoriteMaterialKindsMoveDown,
                      color: AppColors.textLight,
                      disabledColor: AppColors.textLight.withValues(
                        alpha: 0.35,
                      ),
                      onPressed: index == chosen.length - 1
                          ? null
                          : () {
                              final next = [...chosen];
                              next.insert(index + 1, next.removeAt(index));
                              _save(next);
                            },
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: l10n.favoriteMaterialKindsRemoveTooltip,
                      color: AppColors.textLight,
                      onPressed: () => _save([...chosen]..removeAt(index)),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          sliver: SliverList.list(
            children: [
              _sectionLabel(l10n.favoriteMaterialKindsAdd),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  l10n.favoriteMaterialKindsExcluded,
                  style: _secondaryText,
                ),
              ),
              if (full)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    l10n.favoriteMaterialKindsLimitReached(
                      kMaxFavoriteMaterialKinds,
                    ),
                    style: AppTypography.label.copyWith(
                      color: AppColors.textLight.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              SpotlightGuideTarget(
                id: 'fav-search-field',
                child: _searchField(l10n),
              ),
              const SizedBox(height: 12),
              if (kindsAsync.isLoading)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.gold),
                  ),
                ),
              // O Riverpod 3 guarda o erro anterior durante o retry
              // automático (com backoff): `isLoading && hasError` é estado
              // real — nessa hora fica só o spinner, sem a linha de retry.
              if (kindsAsync.hasError && !kindsAsync.isLoading)
                MaterialKindCard(
                  leading: const Icon(Icons.refresh, color: AppColors.gold),
                  title: l10n.favoriteMaterialKindsLoadError,
                  subtitle: l10n.favoriteMaterialKindsRetry,
                  onTap: () {
                    ref.invalidate(coldigomCatalogHydrationProvider);
                    ref.invalidate(favoriteMaterialOptionsProvider);
                    ref.invalidate(coldigomMaterialKindsProvider);
                  },
                ),
              if (kindsAsync.hasValue && candidates.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    l10n.favoriteMaterialKindsNoMatch,
                    style: _secondaryText,
                  ),
                ),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          sliver: SliverList.builder(
            itemCount: candidates.length,
            itemBuilder: (context, index) {
              final kind = candidates[index];
              return MaterialKindCard(
                key: ValueKey('cand-${kind.id}'),
                title: nameFor(kind),
                subtitle: typesByKind[kind.id]!.isEmpty
                    ? null
                    : typesByKind[kind.id]!
                          .map(
                            (type) => MaterialTypePreferenceControl.labelFor(
                              l10n,
                              type,
                            ),
                          )
                          .join(' · '),
                trailing: IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  tooltip: l10n.favoriteMaterialKindsAddTooltip,
                  color: AppColors.textLight,
                  disabledColor: AppColors.textLight.withValues(alpha: 0.35),
                  onPressed: full ? null : () => _save([...chosen, kind.id]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Busca no mesmo molde da [SearchBar] da Pesquisar: caixa creme com tag,
  /// glow dourado no foco, ícone/texto vinho.
  Widget _searchField(AppLocalizations l10n) {
    return TextFieldTapRegion(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _searchFocus.requestFocus,
        child: GoldenTaggedContainer(
          label: l10n.searchLabel,
          glowEnabled: true,
          glowActive: _searchFocused,
          contentPadding: GoldenTaggedContainer.compactContentPaddingFor(
            context,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(Icons.search, color: AppColors.title, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocus,
                  style: AppTypography.input.copyWith(height: 1.1),
                  maxLines: 1,
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    hintText: l10n.favoriteMaterialKindsSearchHint,
                    hintStyle: AppTypography.inputHint(italic: true)
                        .copyWith(height: 1.1),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (value) => setState(() => _query = value),
                  onTapOutside: (_) => _searchFocus.unfocus(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle get _secondaryText => AppTypography.body.copyWith(
    color: AppColors.textLight.withValues(alpha: 0.7),
  );

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppTypography.headline.copyWith(color: AppColors.gold),
      ),
    );
  }
}
