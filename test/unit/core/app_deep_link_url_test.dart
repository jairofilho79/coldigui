import 'package:coldigui/core/utils/app_deep_link_url.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildCustomSchemeDeepLink', () {
    test('preserva path e query da página web', () {
      final link = buildCustomSchemeDeepLink(
        Uri.parse(
          'https://v2.plpcg.com/listas/publicas?usuario=maria&pagina=2',
        ),
      );

      expect(
        link.toString(),
        'plpcg:///listas/publicas?usuario=maria&pagina=2',
      );
    });

    test('lê rota da estratégia web com hash legada', () {
      final link = buildCustomSchemeDeepLink(
        Uri.parse('https://v2.plpcg.com/#/louvor/0a1?fonte=compartilhar'),
      );

      expect(link.toString(), 'plpcg:///louvor/0a1?fonte=compartilhar');
    });
  });

  group('parseAppDeepLinkLocation', () {
    test('aceita uma rota interna do scheme customizado', () {
      final location = parseAppDeepLinkLocation(
        Uri.parse('plpcg:///listas/publicas?usuario=maria'),
      );

      expect(location, '/listas/publicas?usuario=maria');
    });

    test('aceita Universal Link conhecido e preserva query', () {
      final location = parseAppDeepLinkLocation(
        Uri.parse('https://plpcg.com/leitor?id=abc&pagina=2'),
      );

      expect(location, '/leitor?id=abc&pagina=2');
    });

    test('rejeita host externo e caminho que não pertence ao app', () {
      expect(
        parseAppDeepLinkLocation(Uri.parse('https://example.com/listas')),
        isNull,
      );
      expect(parseAppDeepLinkLocation(Uri.parse('plpcg:///privacy')), isNull);
    });
  });
}
