import 'package:coldigui/core/providers/shared_prefs_provider.dart';
import 'package:coldigui/features/reader_shared/presentation/widgets/reader_paginated_canvas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpCanvas(
  WidgetTester tester, {
  required int page,
  bool disableAnimations = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final navigated = <int>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: SizedBox(
            width: 400,
            height: 300,
            child: ReaderPaginatedCanvas(
              currentPage: page,
              totalPages: 3,
              onNavigateToPage: navigated.add,
              animateTransitions: true,
              transitionKey: ValueKey<String>('unit-$page'),
              transitionSlideDistance: 100,
              child: Text('pagina $page', key: ValueKey<String>('child-$page')),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('avançar desliza para a esquerda e confirma a nova unidade', (
    tester,
  ) async {
    await _pumpCanvas(tester, page: 1);
    final startCenter = tester.getCenter(find.byKey(const ValueKey('child-1')));

    await _pumpCanvas(tester, page: 2);
    await tester.pump(const Duration(milliseconds: 100));

    final outgoing = tester.getCenter(find.byKey(const ValueKey('child-1')));
    final incoming = tester.getCenter(find.byKey(const ValueKey('child-2')));
    expect(outgoing.dx, lessThan(startCenter.dx));
    expect(incoming.dx, greaterThan(outgoing.dx));

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('child-1')), findsNothing);
    expect(
      tester.getCenter(find.byKey(const ValueKey('child-2'))).dx,
      closeTo(startCenter.dx, 0.5),
    );
  });

  testWidgets('retroceder desliza para a direita', (tester) async {
    await _pumpCanvas(tester, page: 2);
    await _pumpCanvas(tester, page: 1);
    await tester.pump(const Duration(milliseconds: 100));

    final incoming = tester.getCenter(find.byKey(const ValueKey('child-1')));
    final outgoing = tester.getCenter(find.byKey(const ValueKey('child-2')));
    expect(incoming.dx, lessThan(outgoing.dx));

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('child-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('child-2')), findsNothing);
  });

  testWidgets('disableAnimations troca instantâneo, sem slide', (tester) async {
    await _pumpCanvas(tester, page: 1, disableAnimations: true);
    await _pumpCanvas(tester, page: 2, disableAnimations: true);
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const ValueKey('child-1')), findsNothing);
    expect(find.byKey(const ValueKey('child-2')), findsOneWidget);
  });
}
