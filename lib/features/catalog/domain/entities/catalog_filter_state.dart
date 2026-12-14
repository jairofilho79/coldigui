import '../utils/legacy_category_tags.dart';

/// Filtros do catálogo — um conjunto só para a página inicial e a
/// /biblioteca (spec fim-fonte §2.2, C5).
///
/// OU dentro de cada conjunto, E entre conjuntos; conjunto vazio não
/// restringe (`matchesCatalogFilters`). [tags] guarda **nomes** de tag;
/// [materialKindIds], ids de `material_kind`. Os getters `*UrlValue` dão o
/// CSV ordenado de cada conjunto (`null` quando vazio) para a URL (§2.5).
///
/// Não há filtro de categoria: a seção da Coletânea é a subtag
/// `Coletânea · <seção>` (spec seções-coletânea §4). Links e prefs antigos
/// com categoria são convertidos em tags na leitura ([legacyCategoryToTags]).
class CatalogFilterState {
  const CatalogFilterState({
    this.tonalities = const {},
    this.rhythms = const {},
    this.tags = const {},
    this.materialKindIds = const {},
    this.excludedTonalities = const {},
    this.excludedRhythms = const {},
    this.excludedTags = const {},
    this.excludedMaterialKindIds = const {},
  });

  /// Sem filtro nenhum.
  static const empty = CatalogFilterState();

  /// Estado a partir dos params da URL (CSV de cada filtro).
  ///
  /// [category] é o param legado `?category=`: cada valor vira a subtag de
  /// `Coletânea` e soma-se a [tags]; valores sem seção (Avulsos…) são
  /// descartados (spec seções-coletânea §4.2).
  ///
  /// Exclusividade: valores presentes em `Incluir` não permanecem como
  /// string idêntica em `Ocultar` (mantendo combinações hierárquicas como
  /// `Incluir: Coletânea` + `Ocultar: Coletânea · Crianças`).
  factory CatalogFilterState.fromUrl({
    String? tonality,
    String? rhythm,
    String? category,
    String? tags,
    String? materialKinds,
    String? exTonality,
    String? exRhythm,
    String? exTags,
    String? exMaterialKinds,
  }) {
    final incTonalities = parseCsv(tonality);
    final incRhythms = parseCsv(rhythm);
    final incTags = {...parseCsv(tags), ...legacyCategoryToTags(parseCsv(category))};
    final incMaterials = parseCsv(materialKinds);

    return CatalogFilterState(
      tonalities: incTonalities,
      rhythms: incRhythms,
      tags: incTags,
      materialKindIds: incMaterials,
      excludedTonalities: parseCsv(exTonality).difference(incTonalities),
      excludedRhythms: parseCsv(exRhythm).difference(incRhythms),
      excludedTags: parseCsv(exTags).difference(incTags),
      excludedMaterialKindIds:
          parseCsv(exMaterialKinds).difference(incMaterials),
    );
  }

  final Set<String> tonalities;
  final Set<String> rhythms;

  /// Nomes de tag; `PES` também apanha `PES · 9.2026`.
  final Set<String> tags;

  /// Ids de `material_kind`.
  final Set<String> materialKindIds;

  final Set<String> excludedTonalities;
  final Set<String> excludedRhythms;
  final Set<String> excludedTags;
  final Set<String> excludedMaterialKindIds;

  bool get isEmpty =>
      tonalities.isEmpty &&
      rhythms.isEmpty &&
      tags.isEmpty &&
      materialKindIds.isEmpty &&
      excludedTonalities.isEmpty &&
      excludedRhythms.isEmpty &&
      excludedTags.isEmpty &&
      excludedMaterialKindIds.isEmpty;

  int get tonalityActiveCount => tonalities.length + excludedTonalities.length;
  int get rhythmActiveCount => rhythms.length + excludedRhythms.length;
  int get tagActiveCount => tags.length + excludedTags.length;
  int get materialKindActiveCount =>
      materialKindIds.length + excludedMaterialKindIds.length;

  /// Quantos valores estão escolhidos, somando todos os filtros (Incluir +
  /// Ocultar) — a contagem do cabeçalho do painel (`filtersActiveCount`).
  int get activeCount =>
      tonalityActiveCount +
      rhythmActiveCount +
      tagActiveCount +
      materialKindActiveCount;

  CatalogFilterState copyWith({
    Set<String>? tonalities,
    Set<String>? rhythms,
    Set<String>? tags,
    Set<String>? materialKindIds,
    Set<String>? excludedTonalities,
    Set<String>? excludedRhythms,
    Set<String>? excludedTags,
    Set<String>? excludedMaterialKindIds,
  }) {
    return CatalogFilterState(
      tonalities: tonalities ?? this.tonalities,
      rhythms: rhythms ?? this.rhythms,
      tags: tags ?? this.tags,
      materialKindIds: materialKindIds ?? this.materialKindIds,
      excludedTonalities: excludedTonalities ?? this.excludedTonalities,
      excludedRhythms: excludedRhythms ?? this.excludedRhythms,
      excludedTags: excludedTags ?? this.excludedTags,
      excludedMaterialKindIds:
          excludedMaterialKindIds ?? this.excludedMaterialKindIds,
    );
  }

  String? get tonalityUrlValue => _csvOrNull(tonalities);
  String? get rhythmUrlValue => _csvOrNull(rhythms);
  String? get tagsUrlValue => _csvOrNull(tags);
  String? get materialKindsUrlValue => _csvOrNull(materialKindIds);
  String? get exTonalityUrlValue => _csvOrNull(excludedTonalities);
  String? get exRhythmUrlValue => _csvOrNull(excludedRhythms);
  String? get exTagsUrlValue => _csvOrNull(excludedTags);
  String? get exMaterialKindsUrlValue => _csvOrNull(excludedMaterialKindIds);

  /// Versão do JSON gravado em `StorageKeys.catalogFilters`. A v4 adiciona
  /// filtros de exclusão (`excluded*`); v2 e v3 continuam a ser lidas
  /// ([_readableVersions]) de forma retrocompatível.
  static const persistedVersion = 4;

  static const _readableVersions = {2, 3, persistedVersion};

  Map<String, Object> toPersistedJson() => {
    'v': persistedVersion,
    'tonalities': _sorted(tonalities),
    'rhythms': _sorted(rhythms),
    'tags': _sorted(tags),
    'materialKinds': _sorted(materialKindIds),
    'excludedTonalities': _sorted(excludedTonalities),
    'excludedRhythms': _sorted(excludedRhythms),
    'excludedTags': _sorted(excludedTags),
    'excludedMaterialKinds': _sorted(excludedMaterialKindIds),
  };

  /// `null` quando [json] não é uma versão legível — inclusive o antigo
  /// `{materials, arranjos}`, que é descartado (spec fim-fonte §2.2). A chave
  /// `categories` (v2) vira subtags de `Coletânea` somadas a [tags] (spec
  /// seções-coletânea §4.2).
  static CatalogFilterState? fromPersistedJson(Object? json) {
    if (json is! Map || !_readableVersions.contains(json['v'])) return null;
    Set<String> read(String key) {
      final raw = json[key];
      if (raw is! List) return <String>{};
      return {
        for (final value in raw)
          if (value is String && value.trim().isNotEmpty) value.trim(),
      };
    }

    final incTonalities = read('tonalities');
    final incRhythms = read('rhythms');
    final incTags = {...read('tags'), ...legacyCategoryToTags(read('categories'))};
    final incMaterials = read('materialKinds');

    return CatalogFilterState(
      tonalities: incTonalities,
      rhythms: incRhythms,
      tags: incTags,
      materialKindIds: incMaterials,
      excludedTonalities: read('excludedTonalities').difference(incTonalities),
      excludedRhythms: read('excludedRhythms').difference(incRhythms),
      excludedTags: read('excludedTags').difference(incTags),
      excludedMaterialKindIds:
          read('excludedMaterialKinds').difference(incMaterials),
    );
  }

  /// CSV da URL → conjunto (trim, sem vazios).
  static Set<String> parseCsv(String? raw) {
    if (raw == null || raw.trim().isEmpty) return {};
    return raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
  }

  static String? _csvOrNull(Set<String> values) =>
      values.isEmpty ? null : _sorted(values).join(',');

  static List<String> _sorted(Set<String> values) => values.toList()..sort();

  static bool _sameSet(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CatalogFilterState &&
          _sameSet(tonalities, other.tonalities) &&
          _sameSet(rhythms, other.rhythms) &&
          _sameSet(tags, other.tags) &&
          _sameSet(materialKindIds, other.materialKindIds) &&
          _sameSet(excludedTonalities, other.excludedTonalities) &&
          _sameSet(excludedRhythms, other.excludedRhythms) &&
          _sameSet(excludedTags, other.excludedTags) &&
          _sameSet(excludedMaterialKindIds, other.excludedMaterialKindIds);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(tonalities),
    Object.hashAllUnordered(rhythms),
    Object.hashAllUnordered(tags),
    Object.hashAllUnordered(materialKindIds),
    Object.hashAllUnordered(excludedTonalities),
    Object.hashAllUnordered(excludedRhythms),
    Object.hashAllUnordered(excludedTags),
    Object.hashAllUnordered(excludedMaterialKindIds),
  );

  @override
  String toString() =>
      'CatalogFilterState(tom: $tonalities, ritmo: $rhythms, '
      'tags: $tags, tipos: $materialKindIds, '
      'exTom: $excludedTonalities, exRitmo: $excludedRhythms, '
      'exTags: $excludedTags, exTipos: $excludedMaterialKindIds)';
}
