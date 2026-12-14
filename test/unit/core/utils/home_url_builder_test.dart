import 'package:coldigui/core/utils/home_url_builder.dart';
import 'package:coldigui/core/routing/route_paths.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('buildHomeLocation sem params retorna path base', () {
    expect(buildHomeLocation(), RoutePaths.home);
  });

  test('buildHomeLocation combina pesquisa e os filtros do catálogo', () {
    final location = buildHomeLocation(
      pesquisa: 'aleluia',
      tonality: 'Dm',
      rhythm: 'Fox',
      tags: 'PES',
      materialKinds: 'k1',
    );

    expect(location, contains('pesquisa=aleluia'));
    expect(location, contains('tonality=Dm'));
    expect(location, contains('rhythm=Fox'));
    expect(location, contains('tags=PES'));
    expect(location, contains('materialKinds=k1'));
  });

  test('buildHomeLocation codifica valores especiais', () {
    final location = buildHomeLocation(
      pesquisa: 'são joão',
      tags: 'PES · 9.2026',
    );
    expect(location, contains(Uri.encodeComponent('são joão')));
    expect(location, contains(Uri.encodeComponent('PES · 9.2026')));
  });

  test('link antigo: materiais/arranjo são ignorados', () {
    final uri = Uri.parse(
      '/?pesquisa=x&materiais=Partitura&arranjo=ColAdultos&tags=PES',
    );

    final location = buildHomeLocationFromUri(uri);

    expect(location, buildHomeLocation(pesquisa: 'x', tags: 'PES'));
    expect(location, isNot(contains('materiais')));
    expect(location, isNot(contains('arranjo')));
  });

  test('category (legado) não é escrito e a normalização o ignora', () {
    final uri = Uri.parse('/?category=Clamor&tags=PES');

    final location = buildHomeLocationFromUri(uri);

    expect(location, buildHomeLocation(tags: 'PES'));
    expect(location, isNot(contains('category')));
  });

  test('buildHomeLocation e buildHomeLocationFromUri preservam params ex* de exclusão', () {
    final location = buildHomeLocation(
      tags: 'Coletânea',
      exTonality: 'Dm,G',
      exRhythm: 'Fox',
      exTags: 'Coletânea · Crianças',
      exMaterialKinds: 'k1',
    );

    expect(location, contains('tags=Colet%C3%A2nea'));
    expect(location, contains('exTonality=Dm%2CG'));
    expect(location, contains('exRhythm=Fox'));
    expect(location, contains('exTags=Colet%C3%A2nea%20%C2%B7%20Crian%C3%A7as'));
    expect(location, contains('exMaterialKinds=k1'));

    expect(buildHomeLocationFromUri(Uri.parse(location)), location);
  });

  test('buildHomeLocation suporta biblioteca=1, ordenação e paginação omitindo defaults', () {
    expect(
      buildHomeLocation(
        biblioteca: true,
        ordenar: 'numero',
        itensPorPagina: '10',
        pagina: '1',
      ),
      '/?biblioteca=1',
    );
    final loc = buildHomeLocation(
      biblioteca: true,
      tags: 'Coletânea',
      ordenar: 'nome',
      itensPorPagina: '25',
      pagina: '3',
    );
    expect(loc, contains('biblioteca=1'));
    expect(loc, contains('tags=Colet%C3%A2nea'));
    expect(loc, contains('ordenar=nome'));
    expect(loc, contains('itensPorPagina=25'));
    expect(loc, contains('pagina=3'));
    expect(buildHomeLocationFromUri(Uri.parse(loc)), loc);
  });

  test('buildLibraryRedirectLocation converte /biblioteca?... para /?biblioteca=1&...', () {
    expect(
      buildLibraryRedirectLocation(Uri.parse('/biblioteca')),
      '/?biblioteca=1',
    );
    final redirected = buildLibraryRedirectLocation(
      Uri.parse(
        '/biblioteca?tags=Colet%C3%A2nea&pagina=2&exTags=Avulsos&category=Clamor',
      ),
    );
    final parsed = Uri.parse(redirected);
    expect(parsed.path, RoutePaths.home);
    expect(parsed.queryParameters['biblioteca'], '1');
    expect(parsed.queryParameters['tags'], 'Coletânea');
    expect(parsed.queryParameters['pagina'], '2');
    expect(parsed.queryParameters['exTags'], 'Avulsos');
    expect(parsed.queryParameters['category'], 'Clamor');
  });
}
