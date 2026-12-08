import 'package:coldigui/core/routing/route_paths.dart';
import 'package:coldigui/features/app_shell/presentation/widgets/plpcg_sidebar.dart';
import 'package:coldigui/features/auth/domain/entities/auth_user.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: Scaffold(body: child),
    );
  }

  testWidgets('modo expandido exibe blocos principais, acervo e rodapé', (
    tester,
  ) async {
    String? selectedRoute;
    var contributed = false;
    var shortcutsOpened = false;
    var tutorialStarted = false;
    var toggled = false;

    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: kSidebarExpandedWidth,
          height: 800,
          child: PlpcgSidebar(
            expanded: true,
            currentPath: RoutePaths.home,
            showEvents: true,
            user: null,
            onSelectRoute: (r) => selectedRoute = r,
            onOpenContribute: () => contributed = true,
            onOpenShortcuts: () => shortcutsOpened = true,
            onStartTutorial: () => tutorialStarted = true,
            onToggleExpanded: () => toggled = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pesquisar'), findsOneWidget);
    expect(find.text('Listas'), findsOneWidget);
    expect(find.text('Eventos'), findsOneWidget);
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Ajude a melhorar o PLPCG'), findsOneWidget);
    expect(find.text('Ajuda'), findsOneWidget);
    expect(find.text('Atalhos de Teclado'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);

    await tester.tap(find.text('Biblioteca'));
    expect(selectedRoute, RoutePaths.library);

    await tester.tap(find.text('Ajude a melhorar o PLPCG'));
    expect(contributed, isTrue);

    await tester.tap(find.text('Atalhos de Teclado'));
    expect(shortcutsOpened, isTrue);

    await tester.tap(find.text('Ajuda'));
    expect(tutorialStarted, isTrue);

    await tester.tap(find.byIcon(Icons.menu_open));
    expect(toggled, isTrue);
  });

  testWidgets('modo compacto oculta rótulos e expõe botão de expandir', (
    tester,
  ) async {
    var toggled = false;

    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: kSidebarCompactWidth,
          height: 800,
          child: PlpcgSidebar(
            expanded: false,
            currentPath: RoutePaths.playlists,
            showEvents: false,
            user: null,
            onSelectRoute: (_) {},
            onOpenContribute: () {},
            onOpenShortcuts: () {},
            onStartTutorial: () {},
            onToggleExpanded: () => toggled = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pesquisar'), findsNothing);
    expect(find.text('Listas'), findsNothing);
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.byIcon(Icons.playlist_play), findsOneWidget);
    expect(find.byIcon(Icons.event), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    expect(toggled, isTrue);
  });

  testWidgets('exibe itens autenticados e nome do usuário quando logado', (
    tester,
  ) async {
    const user = AuthUser(
      googleSub: 'sub-1',
      sessionToken: 'sess_1',
      email: 'coral@plpcg.org',
      name: 'Maria Coro',
    );

    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: kSidebarExpandedWidth,
          height: 800,
          child: PlpcgSidebar(
            expanded: true,
            currentPath: RoutePaths.profile,
            showEvents: false,
            user: user,
            onSelectRoute: (_) {},
            onOpenContribute: () {},
            onOpenShortcuts: () {},
            onStartTutorial: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Materiais favoritos'), findsOneWidget);
    expect(find.text('Minhas contribuições'), findsOneWidget);
    expect(find.text('Maria'), findsOneWidget);
  });

  testWidgets('modo drawer fecha pelo botão de fechar', (tester) async {
    var closed = false;

    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: kSidebarDrawerWidth,
          height: 800,
          child: PlpcgSidebar(
            expanded: true,
            isDrawer: true,
            currentPath: RoutePaths.home,
            showEvents: false,
            user: null,
            onSelectRoute: (_) {},
            onOpenContribute: () {},
            onOpenShortcuts: () {},
            onStartTutorial: () {},
            onCloseDrawer: () => closed = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close));
    expect(closed, isTrue);
  });
}
