import '../../../support/fakes/fake_active_editor.dart';
import '../../../support/fakes/fake_playlists_notifier.dart';
import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/features/carousel/domain/entities/carousel_item.dart';
import 'package:coldigui/features/carousel/presentation/widgets/active_list_panel.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_louvor_chip.dart';
import 'package:coldigui/features/carousel/presentation/widgets/carousel_selection_sheet.dart';
import 'package:coldigui/features/catalog/domain/entities/louvor.dart';
import 'package:coldigui/features/live/presentation/providers/live_projection_provider.dart';
import 'package:coldigui/features/playlists/domain/entities/saved_playlist.dart';
import 'package:coldigui/features/playlists/presentation/providers/active_playlist_editor.dart';
import 'package:coldigui/features/playlists/presentation/providers/active_playlist_provider.dart';
import 'package:coldigui/features/playlists/presentation/providers/playlists_provider.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spotlight_guide/spotlight_guide.dart';

import '../../../helpers/coldigom_catalog_test_helpers.dart';

Louvor _louvor(String pdfId, String numero, String nome, String classificacao) {
  return Louvor.fromManifest(
    nome: nome,
    numero: numero,
    categoria: 'Partitura',
    classificacao: classificacao,
    pdf: '$pdfId.pdf',
    pdfId: pdfId,
    groupId: 'g-$pdfId',
  );
}

class _OpenSheetButton extends ConsumerWidget {
  const _OpenSheetButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ElevatedButton(
      onPressed: () => showCarouselSelectionSheet(context),
      child: const Text('open'),
    );
  }
}

class _LiveProjecting extends LiveProjectionNotifier {
  @override
  LiveProjection? build() => LiveProjection(
    ownerName: 'Fulano',
    playlistId: 'p',
    name: 'Culto Ao Vivo',
    entries: const [PlaylistEntry(id: 'a', kind: MaterialKind.pdf)],
  );
}

void main() {
  late SharedPreferences prefs;

  final manifest = {
    'a': _louvor('a', '001', 'Louvor A', 'ColAdultos'),
    'b': _louvor('b', '002', 'Louvor B', 'ColCIAs'),
  };

  const entries = [
    PlaylistEntry(id: 'a', kind: MaterialKind.pdf),
    PlaylistEntry(id: 'b', kind: MaterialKind.pdf),
  ];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget buildSubject({
    required FakeActiveEditor editor,
    Widget body = const _OpenSheetButton(),
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        coldigomLouvoresOverride(manifest.values.toList()),
        activePlaylistEditorProvider.overrideWith(() => editor),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        home: Scaffold(body: body),
      ),
    );
  }

  testWidgets('remover dispara removeByKey com a chave da ocorrência', (
    tester,
  ) async {
    final editor = FakeActiveEditor(entries);

    await tester.pumpWidget(buildSubject(editor: editor));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(
      find
          .descendant(
            of: find.byType(ActiveListPanel),
            matching: find.byIcon(Icons.close),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(editor.removedKeys, ['a']);
  });

  testWidgets('o mesmo louvor repetido remove só a ocorrência tocada', (
    tester,
  ) async {
    final editor = FakeActiveEditor(const [
      PlaylistEntry(id: 'a', kind: MaterialKind.pdf),
      PlaylistEntry(id: 'a', kind: MaterialKind.pdf),
      PlaylistEntry(id: 'b', kind: MaterialKind.pdf),
    ]);

    await tester.pumpWidget(buildSubject(editor: editor));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(CarouselLouvorChip), findsNWidgets(3));

    // A segunda ocorrência tem a chave `a#1`; a primeira continua `a`.
    await tester.tap(
      find
          .descendant(
            of: find.byType(ActiveListPanel),
            matching: find.byIcon(Icons.close),
          )
          .at(1),
    );
    await tester.pumpAndSettle();

    expect(editor.removedKeys, ['a#1']);
    expect(find.byType(CarouselLouvorChip), findsNWidgets(2));
  });

  testWidgets('reorder dispara reorder por chaves', (tester) async {
    final editor = FakeActiveEditor(entries);

    await tester.pumpWidget(buildSubject(editor: editor));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final dragHandle = find.descendant(
      of: find.ancestor(
        of: find.textContaining('Louvor A'),
        matching: find.byType(ReorderableDragStartListener),
      ),
      matching: find.byIcon(Icons.drag_indicator),
    );
    await tester.drag(dragHandle, const Offset(0, 120));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(editor.lastReorder, ['b', 'a']);
  });

  testWidgets('toque no chip foca a chave e dispara onItemTap', (tester) async {
    final editor = FakeActiveEditor(entries);
    CarouselItem? tapped;

    await tester.pumpWidget(
      buildSubject(
        editor: editor,
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showCarouselSelectionSheet(
              context,
              onItemTap: (item) async => tapped = item,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Louvor B'));
    await tester.pumpAndSettle();

    expect(tapped?.materialId, 'b');
    expect(tapped?.key, 'b');
    expect(find.byType(ActiveListPanel), findsNothing);
    expect(prefs.getString('carousel_focused_pdf_id'), 'b');
  });

  testWidgets('exibe chips temáticos com metadados', (tester) async {
    await tester.pumpWidget(buildSubject(editor: FakeActiveEditor(entries)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(CarouselLouvorChip), findsNWidgets(2));
    expect(find.textContaining('Coletânea Adultos'), findsOneWidget);
    expect(find.textContaining('Coletânea CIAs'), findsOneWidget);
    expect(find.byIcon(Icons.drag_indicator), findsNWidgets(2));
  });

  testWidgets('a chave da ocorrência é a ValueKey do item reordenável', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(editor: FakeActiveEditor(entries)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final keys = tester
        .widgetList<ReorderableDragStartListener>(
          find.byType(ReorderableDragStartListener),
        )
        .map((w) => w.key)
        .toList();
    expect(keys, [const ValueKey('a'), const ValueKey('b')]);
  });

  testWidgets('contém os alvos de tutorial e toque no botão info dispara o tutorial', (tester) async {
    await tester.pumpWidget(buildSubject(editor: FakeActiveEditor(entries)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.info_outline), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is SpotlightGuideTarget && w.id == 'active-list-info',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is SpotlightGuideTarget && w.id == 'active-list-clear',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is SpotlightGuideTarget && w.id == 'active-list-reorder',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is SpotlightGuideTarget && w.id == 'active-list-jump',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is SpotlightGuideTarget && w.id == 'active-list-remove',
      ),
      findsOneWidget,
    );

    // Toque no botão de info inicia o tutorial
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();

    expect(find.text('Reordenar Repertório'), findsOneWidget);
  });

  testWidgets(
    'lista não salva pré-preenche input com nome padrão e salva ao perder foco',
    (tester) async {
      final draftPlaylist = SavedPlaylist(
        playlistId: 'p-draft',
        nome: 'lista 08/12/2026 23:00:00',
        createdAt: DateTime(2026, 12, 8),
        entries: entries,
        salva: false,
      );
      final playlists = FakePlaylistsNotifier();
      final editor = FakeActiveEditor(entries);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            coldigomLouvoresOverride(manifest.values.toList()),
            activePlaylistEditorProvider.overrideWith(() => editor),
            playlistsProvider.overrideWith(() => playlists),
            activePlaylistProvider.overrideWithValue(draftPlaylist),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('pt'),
            home: Scaffold(body: _OpenSheetButton()),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final fieldFinder = find.byType(TextField);
      expect(fieldFinder, findsOneWidget);
      expect(
        tester.widget<TextField>(fieldFinder).controller?.text,
        'lista 08/12/2026 23:00:00',
      );

      await tester.enterText(fieldFinder, 'Culto Domingo');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      expect(playlists.savedActiveNames, ['Culto Domingo']);
      expect(playlists.renamed, isEmpty);
    },
  );

  testWidgets('lista salva renomeia automaticamente ao perder o foco', (
    tester,
  ) async {
    final savedPlaylist = SavedPlaylist(
      playlistId: 'p-saved',
      nome: 'Ensaio Jovem',
      createdAt: DateTime(2026, 12, 8),
      entries: entries,
      salva: true,
    );
    final playlists = FakePlaylistsNotifier();
    final editor = FakeActiveEditor(entries);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          coldigomLouvoresOverride(manifest.values.toList()),
          activePlaylistEditorProvider.overrideWith(() => editor),
          playlistsProvider.overrideWith(() => playlists),
          activePlaylistProvider.overrideWithValue(savedPlaylist),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('pt'),
          home: Scaffold(body: _OpenSheetButton()),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final fieldFinder = find.byType(TextField);
    expect(
      tester.widget<TextField>(fieldFinder).controller?.text,
      'Ensaio Jovem',
    );

    await tester.enterText(fieldFinder, 'Culto Noite');
    await tester.pump();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    expect(playlists.renamed, [('p-saved', 'Culto Noite')]);
    expect(playlists.savedActiveNames, isEmpty);
  });

  testWidgets('botão Ver listas fecha o sheet e navega para /listas', (
    tester,
  ) async {
    final editor = FakeActiveEditor(entries);
    final router = GoRouter(
      initialLocation: RoutePaths.home,
      routes: [
        GoRoute(
          path: RoutePaths.home,
          builder: (_, _) => const Scaffold(body: _OpenSheetButton()),
        ),
        GoRoute(
          path: RoutePaths.playlists,
          builder: (_, _) => const Scaffold(body: Text('tela-listas')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          coldigomLouvoresOverride(manifest.values.toList()),
          activePlaylistEditorProvider.overrideWith(() => editor),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ver listas'));
    await tester.pumpAndSettle();

    expect(find.byType(ActiveListPanel), findsNothing);
    expect(find.text('tela-listas'), findsOneWidget);
  });

  testWidgets('seguindo ao vivo: sheet oculta Compartilhar e Limpar seleção', (
    tester,
  ) async {
    final editor = FakeActiveEditor(entries);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          coldigomLouvoresOverride(manifest.values.toList()),
          activePlaylistEditorProvider.overrideWith(() => editor),
          liveProjectionProvider.overrideWith(_LiveProjecting.new),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('pt'),
          home: Scaffold(body: _OpenSheetButton()),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Culto Ao Vivo'), findsOneWidget);
    expect(find.byIcon(Icons.sensors), findsOneWidget);
    expect(find.byIcon(Icons.adaptive.share), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
  });
}
