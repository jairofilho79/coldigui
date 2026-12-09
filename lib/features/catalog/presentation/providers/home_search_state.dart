import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/catalog_list_entry.dart';
import '../../domain/entities/catalog_query.dart';
import '../../domain/entities/louvor_group.dart';

/// O que a linha de estado da Home diz sobre a lista (spec offline
/// Coldigom §6.1).
enum SearchFreshness {
  /// Página remota em voo — «Em cache · a verificar…».
  checking,

  /// Remoto confirmou a lista local — «Atualizado».
  updated,

  /// Remoto trouxe louvores que o local não tinha — «Atualizado · N novos».
  updatedWithNew,

  /// Sem rede: o remoto nem foi chamado — «Em cache · sem ligação».
  offline,

  /// Remoto falhou; a lista local fica — «Em cache · não foi possível verificar».
  failed,
}

/// Tudo o que a Home precisa saber sobre a busca corrente, num valor só (C.2).
///
/// Valor **derivado** por `homeSearchStateProvider` — da `query` debounced,
/// da busca local síncrona no índice do catálogo, da página remota
/// `AsyncValue` e da conectividade —, nunca mutado na mão: não há geração a
/// comparar nem escrita cruzada entre providers. A lista é 100 % local; o
/// remoto só **valida** (O15): o que ele traz a mais entra em [newGroups]
/// (com o chip «novo» quando o catálogo não o conhecia). Em [groups] esses
/// extras ficam no fim; em [entries], o que a tela desenha, um extra membro
/// de um grupo já na tela vai para o amendoim dele.
final class HomeSearchState {
  HomeSearchState({
    required this.query,
    required this.localGroups,
    required this.remote,
    this.newGroups = const [],
    this.offline = false,
    this.knownIds = const {},
    List<CatalogListEntry>? entries,
  }) : newGroupIds = {
         for (final g in newGroups)
           if (!knownIds.contains(g.groupId)) g.groupId,
       },
       entries =
           entries ??
           [
             for (final g in [...localGroups, ...newGroups]) SingleEntry(g),
           ];

  /// Query já debounced (300 ms) — o texto cru vive em `homeSearchQueryProvider`.
  final String query;

  /// Resultados locais: índice do catálogo, já filtrado
  /// (`matchesCatalogFilters`).
  final List<LouvorGroup> localGroups;

  /// Página 1 remota (`/api/plpcg/praises`): `loading` | `data` | `error`.
  /// Ignorada quando [offline].
  final AsyncValue<CatalogSearchPage> remote;

  /// Grupos que só o remoto tinha, na ordem remota — anexados no fim.
  final List<LouvorGroup> newGroups;

  /// `true` quando o remoto não foi chamado por falta de rede.
  final bool offline;

  /// Ids que o catálogo local já conhece (`knownPraiseIdsProvider`),
  /// não os do local desta busca: um grupo pode estar em [newGroups] (a
  /// busca textual local não o achou) e ainda assim já ser conhecido do
  /// catálogo — ele entra em [groups] mas não é «novo» (§6.3, ruling do
  /// controller).
  final Set<String> knownIds;

  /// `true` quando não há o que buscar — nenhuma fonte toca a rede.
  bool get isEmptyQuery => query.trim().isEmpty;

  /// `true` quando há ao menos um resultado local ou remoto, sem alocar cópia.
  bool get hasResults => localGroups.isNotEmpty || newGroups.isNotEmpty;

  /// Lista plana da busca: local primeiro, extras do remoto no fim (sem
  /// reordenar) — é por ela que a Home sabe se há resultado (vazia → estado
  /// vazio). A tela desenha [entries], não esta lista; a linha de estado
  /// conta os «novos» ([newCount]). «Extra» é só o que a busca textual
  /// local não trouxe, «novo» (chip) é mais estrito: ver [newGroupIds].
  List<LouvorGroup> get groups => [...localGroups, ...newGroups];

  /// [groups] como a tela os desenha: os grupos do coldigom juntados em
  /// amendoins (`clusterCatalogList`, spec louvores-agrupados §4.3). Um
  /// «novo» que é membro de um grupo já na tela entra no amendoim, não no
  /// fim. Sem valor no construtor, um chip solto por grupo — o provider
  /// sempre passa o valor juntado.
  final List<CatalogListEntry> entries;

  /// Ids dos cards que levam o chip «novo»: extras do remoto que o catálogo
  /// (não só esta busca) ainda não conhecia.
  ///
  /// Calculado uma vez no construtor — lido por `newCount`, `freshness` e os
  /// widgets, um getter alocando um `Set` novo a cada leitura não compensa.
  final Set<String> newGroupIds;

  int get newCount => newGroupIds.length;

  /// `true` enquanto a página remota está em voo (e há rede).
  bool get remoteLoading => !offline && remote.isLoading;

  /// `true` só quando a busca remota **terminou** em erro.
  ///
  /// Um refresh depois de uma falha mantém o erro anterior dentro do
  /// `AsyncLoading`; enquanto ele estiver em voo a linha volta a «a
  /// verificar…» — que é o que o usuário acabou de pedir ao tocar em
  /// «tentar de novo».
  bool get remoteFailed => !offline && !remote.isLoading && remote.hasError;

  SearchFreshness get freshness {
    if (offline) return SearchFreshness.offline;
    if (remote.isLoading) return SearchFreshness.checking;
    if (remote.hasError) return SearchFreshness.failed;
    return newGroupIds.isEmpty
        ? SearchFreshness.updated
        : SearchFreshness.updatedWithNew;
  }
}
