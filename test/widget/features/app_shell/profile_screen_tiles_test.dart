import 'package:coldigui/features/app_shell/presentation/pages/profile_screen.dart';
import 'package:coldigui/features/auth/domain/entities/auth_user.dart';
import 'package:coldigui/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:coldigui/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _LoggedOutAuth extends AuthNotifier {
  @override
  Future<AuthUser?> build() async => null;
}

/// Hub Perfil sem o antigo atalho Biblioteca (agora integrado à Pesquisa):
/// Contribuir, Offline, Sobre — sem Listas.
void main() {
  testWidgets('tiles na ordem Contribuir, Offline, Sobre — sem Biblioteca nem Listas', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authStateProvider.overrideWith(_LoggedOutAuth.new)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          home: const Scaffold(body: ProfileScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Biblioteca'), findsNothing);
    expect(find.byIcon(Icons.library_books), findsNothing);
    expect(find.text('Listas'), findsNothing);

    final contribuir = tester.getTopLeft(find.text('Ajude a melhorar o PLPCG'));
    final offline = tester.getTopLeft(find.text('Offline'));
    final sobre = tester.getTopLeft(find.text('Sobre'));

    expect(contribuir.dy, lessThan(offline.dy));
    expect(offline.dy, lessThan(sobre.dy));
    expect(find.text('Atalhos de Teclado'), findsNothing);
    expect(find.byIcon(Icons.keyboard_outlined), findsOneWidget);
    expect(find.text('Listas'), findsNothing);

    // Toque no ícone discreto de atalhos dentro de Perfil abre o diálogo
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(
      find.text('Comandos rápidos de produtividade para Desktop e Web'),
      findsOneWidget,
    );
  });
}
