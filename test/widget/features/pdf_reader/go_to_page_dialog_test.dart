import 'package:coldigui/features/pdf_reader/presentation/widgets/go_to_page_dialog.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Botão que abre [GoToPageDialog] e guarda o resultado em [onResult] — o
/// jeito mais simples de exercitar `Navigator.pop<int>` num teste de widget.
class _Harness extends StatelessWidget {
  const _Harness({
    required this.pageCount,
    required this.onResult,
    this.initialPage,
  });

  final int pageCount;
  final int? initialPage;
  final ValueChanged<int?> onResult;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: Scaffold(
        body: Builder(
          builder: (context) {
            return ElevatedButton(
              onPressed: () async {
                final result = await GoToPageDialog.show(
                  context,
                  pageCount: pageCount,
                  initialPage: initialPage,
                );
                onResult(result);
              },
              child: const Text('abrir'),
            );
          },
        ),
      ),
    );
  }
}

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  testWidgets('mostra o título l10n ao abrir', (tester) async {
    await tester.pumpWidget(_Harness(pageCount: 5, onResult: (_) {}));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text(l10n.readerGoToPageTitle), findsOneWidget);
  });

  testWidgets('exibe chips 1..N em Wrap sem campo de texto', (tester) async {
    await tester.pumpWidget(_Harness(pageCount: 7, onResult: (_) {}));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNothing);
    expect(find.byType(Wrap), findsOneWidget);
    for (var page = 1; page <= 7; page++) {
      expect(find.text('$page'), findsOneWidget);
    }
  });

  testWidgets('tocar no chip 2 devolve imediatamente a página 2', (
    tester,
  ) async {
    int? result;
    await tester.pumpWidget(
      _Harness(pageCount: 5, initialPage: 1, onResult: (value) => result = value),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();

    expect(result, 2);
  });

  testWidgets('initialPage destaca a página atual e mostra subtítulo', (
    tester,
  ) async {
    await tester.pumpWidget(
      _Harness(pageCount: 5, initialPage: 3, onResult: (_) {}),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text(l10n.readerGoToPageSubtitle(3, 5)), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.button == true &&
            widget.properties.selected == true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('fechar o diálogo devolve null', (tester) async {
    int? result = -1;
    await tester.pumpWidget(
      _Harness(pageCount: 5, onResult: (value) => result = value),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(l10n.readerGoToPageCancel));
    await tester.pumpAndSettle();

    expect(result, isNull);
  });
}
