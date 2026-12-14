import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/core/theme/app_typography.dart';
import 'package:coldigui/features/auth/domain/entities/auth_user.dart';
import 'package:coldigui/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:coldigui/features/coldigom/data/models/praise_dto.dart';
import 'package:coldigui/features/material_kind_prefs/data/datasources/material_kind_prefs_local_datasource.dart';
import 'package:coldigui/features/material_kind_prefs/presentation/pages/favorite_material_kinds_screen.dart';
import 'package:coldigui/features/material_kind_prefs/presentation/providers/coldigom_material_kinds_provider.dart';
import 'package:coldigui/features/material_kind_prefs/presentation/providers/material_kind_prefs_sync_provider.dart';
import 'package:coldigui/features/material_kind_prefs/presentation/providers/material_types_for_kind_provider.dart';
import 'package:coldigui/features/material_kind_prefs/presentation/widgets/material_kind_card.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/pump_app.dart';

class _LoggedIn extends AuthNotifier {
  @override
  Future<AuthUser?> build() async =>
      const AuthUser(googleSub: 'sub-1', sessionToken: 'tok');
}

class _LoggedOut extends AuthNotifier {
  @override
  Future<AuthUser?> build() async => null;
}

/// Sync inerte: a tela só precisa que `sync()` exista.
class _NoopSync extends MaterialKindPrefsSyncNotifier {
  @override
  MaterialKindPrefsSyncState build() => const MaterialKindPrefsSyncState();

  @override
  Future<MaterialKindPrefsSyncResult> sync() async =>
      MaterialKindPrefsSyncResult.skippedAuth;
}

/// Logado, com um «refresh» de token sob demanda: `materialKindPrefsProvider`
/// observa o auth, então a emissão nova o recarrega (reload) — no Riverpod 3
/// isso vira `AsyncLoading` com o valor anterior, e `asData` fica `null`.
class _RefreshingAuth extends AuthNotifier {
  @override
  Future<AuthUser?> build() async =>
      const AuthUser(googleSub: 'sub-1', sessionToken: 'tok');

  void refreshToken() {
    state = const AsyncData(
      AuthUser(googleSub: 'sub-1', sessionToken: 'tok-2'),
    );
  }
}

const _kinds = [
  ColdigomMaterialKindDto(id: 'k-partitura', name: 'Partitura'),
  ColdigomMaterialKindDto(id: 'k-soprano', name: 'Voz soprano'),
  ColdigomMaterialKindDto(id: 'k-tenor', name: 'Voz tenor'),
  ColdigomMaterialKindDto(id: 'k-baixo', name: 'Voz baixo'),
  ColdigomMaterialKindDto(id: 'k-coro', name: 'Coro'),
  ColdigomMaterialKindDto(id: 'k-trompete', name: 'Trompete'),
  ColdigomMaterialKindDto(id: 'k-violao', name: 'Violão'),
  ColdigomMaterialKindDto(id: 'type:lyrics', name: 'lyrics'),
];

Future<List<ColdigomMaterialKindDto>> _defaultKinds() async => _kinds;

Future<List<String>> _defaultMaterialTypes(String kindId) async =>
    kindId == 'type:lyrics' ? const ['lyrics'] : const ['pdf'];

void main() {
  late AppLocalizations pt;
  late SharedPreferences prefs;

  setUpAll(() async {
    pt = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  // `kinds` é parâmetro à parte (não em `extra`): o Riverpod 3.3 lança
  // assertion ao ver o mesmo provider (`coldigomMaterialKindsProvider`)
  // presente duas vezes na lista de overrides do container.
  Future<void> pump(
    WidgetTester tester, {
    AuthNotifier Function() auth = _LoggedIn.new,
    Future<List<ColdigomMaterialKindDto>> Function() kinds = _defaultKinds,
    Future<List<String>> Function(String kindId) types = _defaultMaterialTypes,
    Size size = const Size(800, 1600),
    double textScale = 1,
    List<Override> extra = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: const FavoriteMaterialKindsScreen(),
      ),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authStateProvider.overrideWith(auth),
        materialKindPrefsSyncProvider.overrideWith(_NoopSync.new),
        coldigomMaterialKindsProvider.overrideWith((ref) => kinds()),
        materialTypesForKindProvider.overrideWith(
          (ref, kindId) => types(kindId),
        ),
        ...extra,
      ],
    );
    await tester.pumpAndSettle();
  }

  /// O `IconButton` de `+` na linha do kind [name]. `find.byTooltip` acharia
  /// o `Tooltip` interno, não o botão — por isso o predicado.
  Finder addButtonFor(String name) => find.descendant(
    of: find.ancestor(
      of: find.text(name),
      matching: find.byType(MaterialKindCard),
    ),
    matching: find.byWidgetPredicate(
      (w) => w is IconButton && w.tooltip == pt.favoriteMaterialKindsAddTooltip,
    ),
  );

  Finder removeButtons() => find.byWidgetPredicate(
    (w) =>
        w is IconButton && w.tooltip == pt.favoriteMaterialKindsRemoveTooltip,
  );

  testWidgets('deslogado mostra aviso e botão de login, sem lista', (
    tester,
  ) async {
    await pump(tester, auth: _LoggedOut.new);
    expect(find.text(pt.favoriteMaterialKindsSignInPrompt), findsOneWidget);
    expect(find.text('Partitura'), findsNothing);
  });

  testWidgets('adiciona até 5; o 6º + fica desabilitado e o limite aparece', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text(pt.favoriteMaterialKindsEmpty), findsOneWidget);

    for (final name in [
      'Partitura',
      'Voz soprano',
      'Voz tenor',
      'Voz baixo',
      'Coro',
    ]) {
      await tester.tap(addButtonFor(name));
      await tester.pumpAndSettle();
    }

    expect(find.text(pt.favoriteMaterialKindsYours(5, 5)), findsOneWidget);
    expect(find.text(pt.favoriteMaterialKindsLimitReached(5)), findsOneWidget);
    final sixth = tester.widget<IconButton>(addButtonFor('Trompete'));
    expect(sixth.onPressed, isNull);

    final stored = MaterialKindPrefsLocalDatasource(prefs).read('sub-1');
    expect(stored!.kindIds, [
      'k-partitura',
      'k-soprano',
      'k-tenor',
      'k-baixo',
      'k-coro',
    ]);
    expect(stored.pendingPush, isTrue);
  });

  testWidgets('a lista não some por um frame quando o provider recarrega', (
    tester,
  ) async {
    await pump(tester, auth: _RefreshingAuth.new);
    await tester.tap(addButtonFor('Coro'));
    await tester.pumpAndSettle();
    expect(find.text(pt.favoriteMaterialKindsYours(1, 5)), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(FavoriteMaterialKindsScreen)),
    );
    (container.read(authStateProvider.notifier) as _RefreshingAuth)
        .refreshToken();
    // Frame a frame (não `pumpAndSettle`): a regressão era visível num só —
    // a lista colapsava para «Nenhum favorito ainda / 0 de 5» até o reload
    // terminar.
    for (var i = 0; i < 4; i++) {
      await tester.pump();
      expect(find.text(pt.favoriteMaterialKindsEmpty), findsNothing);
      expect(find.text(pt.favoriteMaterialKindsYours(0, 5)), findsNothing);
      expect(find.text(pt.favoriteMaterialKindsYours(1, 5)), findsOneWidget);
    }
    await tester.pumpAndSettle();
    expect(removeButtons(), findsOneWidget);
  });

  testWidgets('remover pelo × tira da lista e salva', (tester) async {
    await pump(tester);
    await tester.tap(addButtonFor('Coro'));
    await tester.pumpAndSettle();
    await tester.tap(removeButtons());
    await tester.pumpAndSettle();

    expect(find.text(pt.favoriteMaterialKindsEmpty), findsOneWidget);
    expect(
      MaterialKindPrefsLocalDatasource(prefs).read('sub-1')!.kindIds,
      isEmpty,
    );
  });

  testWidgets('arrastar reordena e salva a ordem nova', (tester) async {
    await pump(tester);
    await tester.tap(addButtonFor('Partitura'));
    await tester.pumpAndSettle();
    await tester.tap(addButtonFor('Coro'));
    await tester.pumpAndSettle();

    // Handle do segundo item (Coro) arrastado até a posição do primeiro —
    // pela distância real entre as alças, não por um delta fixo: o
    // `SliverReorderableList` só troca quando o começo do proxy cai na
    // metade de cima do item alvo (ou passa dele inteiro).
    final handles = find.byIcon(Icons.drag_handle);
    expect(handles, findsNWidgets(2));
    final from = tester.getCenter(handles.at(1));
    final to = tester.getCenter(handles.at(0));
    final drag = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 600));
    await drag.moveBy(to - from);
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();

    expect(MaterialKindPrefsLocalDatasource(prefs).read('sub-1')!.kindIds, [
      'k-coro',
      'k-partitura',
    ]);
  });

  testWidgets('campo de busca tem fonte ≥16px (sem zoom do iOS ao focar)', (
    tester,
  ) async {
    await pump(tester);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(
      field.style?.fontSize,
      greaterThanOrEqualTo(AppTypography.iosNoZoomFontSize),
    );
  });

  testWidgets('busca filtra sem acento e some do restante o que já é favorito', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(addButtonFor('Violão'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'violao');
    await tester.pumpAndSettle();
    // "Violão" já é favorito: aparece só na lista de cima, não na de adicionar.
    expect(addButtonFor('Violão'), findsNothing);
    expect(find.text(pt.favoriteMaterialKindsNoMatch), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'voz');
    await tester.pumpAndSettle();
    expect(addButtonFor('Voz soprano'), findsOneWidget);
    expect(addButtonFor('Partitura'), findsNothing);
  });

  testWidgets(
    'kind com vários formatos mostra escolhas inline e persiste após reabrir',
    (tester) async {
      await pump(
        tester,
        types: (kindId) async =>
            kindId == 'k-partitura' ? const ['pdf', 'chord'] : const [],
      );
      await tester.tap(addButtonFor('Partitura'));
      await tester.pumpAndSettle();

      expect(find.byType(ChoiceChip), findsNWidgets(2));
      expect(find.byType(BottomSheet), findsNothing);
      await tester.tap(find.byKey(const ValueKey('type-k-partitura-chord')));
      await tester.pumpAndSettle();

      final stored = MaterialKindPrefsLocalDatasource(prefs).read('sub-1');
      expect(stored!.preferredTypeByKind, {'k-partitura': 'chord'});
      expect(stored.kindIds, ['k-partitura']);

      await pump(
        tester,
        types: (kindId) async =>
            kindId == 'k-partitura' ? const ['pdf', 'chord'] : const ['pdf'],
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(const ValueKey('type-k-partitura-chord')),
            )
            .selected,
        isTrue,
      );
    },
  );

  testWidgets('Letra é adicionável sem material kind e usa chave persistente', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(addButtonFor(pt.lyricsTab));
    await tester.pumpAndSettle();
    expect(MaterialKindPrefsLocalDatasource(prefs).read('sub-1')!.kindIds, [
      'type:lyrics',
    ]);
    expect(find.text(pt.favoriteMaterialKindsSingleFormat), findsOneWidget);
  });

  testWidgets('setas reordenam favoritos e preservam o formato escolhido', (
    tester,
  ) async {
    await pump(tester, types: (_) async => const ['pdf', 'chord']);
    await tester.tap(addButtonFor('Partitura'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('type-k-partitura-chord')));
    await tester.pumpAndSettle();
    await tester.tap(addButtonFor('Coro'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(pt.favoriteMaterialKindsMoveDown).first);
    await tester.pumpAndSettle();
    final stored = MaterialKindPrefsLocalDatasource(prefs).read('sub-1')!;
    expect(stored.kindIds, ['k-coro', 'k-partitura']);
    expect(stored.preferredTypeByKind, {'k-partitura': 'chord'});
  });

  testWidgets('busca encontra formato e tela cabe em 320px', (tester) async {
    await pump(
      tester,
      size: const Size(320, 1000),
      types: (kindId) async => kindId == 'k-partitura'
          ? const ['pdf', 'chord', 'gestures']
          : const ['pdf'],
    );
    await tester.enterText(find.byType(TextField), 'editavel');
    await tester.pumpAndSettle();
    expect(addButtonFor('Partitura'), findsOneWidget);
    expect(addButtonFor('Coro'), findsNothing);
    await tester.tap(addButtonFor('Partitura'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'erro ao carregar kinds mostra retry, favoritos salvos ficam pelo id',
    (tester) async {
      await prefs.setString(
        MaterialKindPrefsLocalDatasource.keyFor('sub-1'),
        '{"kindIds":["k-x"],"updatedAt":"2026-09-01T00:00:00.000Z","pendingPush":false}',
      );
      await pump(tester, kinds: () async => throw StateError('rede'));
      expect(find.text(pt.favoriteMaterialKindsLoadError), findsOneWidget);
      expect(find.text(pt.favoriteMaterialKindsRetry), findsOneWidget);
      expect(find.text(pt.favoriteMaterialKindsUnknownKind), findsOneWidget);
    },
  );

  testWidgets('320px com texto 200% preserva ações e formatos sem overflow', (
    tester,
  ) async {
    await prefs.setString(
      MaterialKindPrefsLocalDatasource.keyFor('sub-1'),
      '{"kindIds":["k-partitura"],"preferredTypeByKind":{"k-partitura":"chord"},'
      '"updatedAt":"2026-11-04T00:00:00.000Z","pendingPush":false}',
    );
    await pump(
      tester,
      size: const Size(320, 1500),
      textScale: 2,
      types: (_) async => ['pdf', 'chord'],
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Partitura'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(2));
    expect(removeButtons(), findsOneWidget);
  });

  group('PRD 03 — Ergonomia e reordenação na tela Materiais favoritos', () {
    testWidgets('alça de arrasto tem área mínima de toque >= 44 x 48 px', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(addButtonFor('Partitura'));
      await tester.pumpAndSettle();

      final handleFinder = find.byType(ReorderableDragStartListener).first;
      final size = tester.getSize(handleFinder);
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets(
      'drag para baixo (1º -> último) e para cima (último -> 1º) persistem ordem exata',
      (tester) async {
        await pump(tester);
        for (final name in ['Partitura', 'Coro', 'Trompete']) {
          await tester.tap(addButtonFor(name));
          await tester.pumpAndSettle();
        }

        Future<void> smoothDrag(Offset from, Offset to) async {
          final drag = await tester.startGesture(from);
          const steps = 10;
          final step = (to - from) / steps.toDouble();
          for (var i = 0; i < steps; i++) {
            await drag.moveBy(step);
            await tester.pump(const Duration(milliseconds: 30));
          }
          await drag.up();
          await tester.pumpAndSettle();
        }

        // Arrasta 1º (Partitura) para baixo até depois do 3º (Trompete).
        final handles = find.byType(ReorderableDragStartListener);
        final cards = find.byType(MaterialKindCard);
        expect(handles, findsNWidgets(3));
        final fromDown = tester.getCenter(handles.at(0));
        final toDown = Offset(
          fromDown.dx,
          tester.getBottomLeft(cards.at(2)).dy +
              tester.getSize(cards.at(0)).height * 0.5,
        );
        await smoothDrag(fromDown, toDown);

        expect(MaterialKindPrefsLocalDatasource(prefs).read('sub-1')!.kindIds, [
          'k-coro',
          'k-trompete',
          'k-partitura',
        ]);

        // Arrasta último (Partitura) de volta para a 1ª posição.
        final fromUp = tester.getCenter(handles.at(2));
        final toUp = Offset(fromUp.dx, tester.getTopLeft(cards.at(0)).dy);
        await smoothDrag(fromUp, toUp);

        expect(MaterialKindPrefsLocalDatasource(prefs).read('sub-1')!.kindIds, [
          'k-partitura',
          'k-coro',
          'k-trompete',
        ]);
      },
    );

    testWidgets(
      'durante arraste ativo proxyDecorator aplica escala > 1.0 sem exceções',
      (tester) async {
        await pump(tester);
        for (final name in ['Partitura', 'Coro']) {
          await tester.tap(addButtonFor(name));
          await tester.pumpAndSettle();
        }

        final handles = find.byType(ReorderableDragStartListener);
        final from = tester.getCenter(handles.at(1));
        final drag = await tester.startGesture(from);
        await tester.pump(const Duration(milliseconds: 100));
        // Move acima de kTouchSlop (18px) para iniciar o arraste imediato,
        // depois dois pumps para inicializar e avançar o Ticker do proxy.
        await drag.moveBy(const Offset(0, -28));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final transforms = tester.widgetList<Transform>(find.byType(Transform));
        final hasScaledProxy = transforms.any(
          (t) => t.transform.getMaxScaleOnAxis() > 1.005,
        );
        expect(hasScaledProxy, isTrue);
        expect(tester.takeException(), isNull);

        await drag.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'setas ↑ e ↓ reordenam corretamente e respeitam limites das extremidades',
      (tester) async {
        await pump(tester);
        for (final name in ['Partitura', 'Coro', 'Trompete']) {
          await tester.tap(addButtonFor(name));
          await tester.pumpAndSettle();
        }

        final upButtons = find.byWidgetPredicate(
          (w) =>
              w is IconButton && w.tooltip == pt.favoriteMaterialKindsMoveUp,
        );
        final downButtons = find.byWidgetPredicate(
          (w) =>
              w is IconButton && w.tooltip == pt.favoriteMaterialKindsMoveDown,
        );

        expect(tester.widget<IconButton>(upButtons.at(0)).onPressed, isNull);
        expect(tester.widget<IconButton>(downButtons.at(2)).onPressed, isNull);

        // Desce Partitura (0 -> 1)
        await tester.tap(downButtons.at(0));
        await tester.pumpAndSettle();
        expect(MaterialKindPrefsLocalDatasource(prefs).read('sub-1')!.kindIds, [
          'k-coro',
          'k-partitura',
          'k-trompete',
        ]);

        // Sobe Trompete (2 -> 1)
        await tester.tap(upButtons.at(2));
        await tester.pumpAndSettle();
        expect(MaterialKindPrefsLocalDatasource(prefs).read('sub-1')!.kindIds, [
          'k-coro',
          'k-trompete',
          'k-partitura',
        ]);
      },
    );
  });
}
