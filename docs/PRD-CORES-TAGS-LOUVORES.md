# PRD — Cores Específicas para Tags Pai de Louvores (`coldigui`)

> Documento de planejamento do **Coldigui** (*Coletânea Digital*) para diferenciação visual por cor das **5 tags pai** do catálogo Coldigom nas superfícies de catálogo, metadados, versões agrupadas e filtros, em conformidade com o sistema visual em [color_extensions.dart](../lib/core/theme/color_extensions.dart) e equivalente funcional ao `PRD-CORES-TAGS-LOUVORES.md` do *PLPCG Projeção*.

---

## 1. Visão Geral e Problema

### Contexto atual
- O catálogo sincronizado do Coldigom entrega as etiquetas de cada louvor em `ColdigomPraiseMetadata.tagNames` ([coldigom_praise_metadata.dart](../lib/features/coldigom/domain/entities/coldigom_praise_metadata.dart)), usando taxonomia hierárquica no formato `<Tag Pai>` ou `<Tag Pai> · <Subtag>` com o separador `catalogTagHierarchySeparator = ' · '` (`U+00B7`) definido em [catalog_tag_hierarchy.dart](../lib/features/catalog/domain/utils/catalog_tag_hierarchy.dart):
  - As tags das Coletâneas 4ª e 5ª edição chegam acompanhadas de subtag temática/seção (ex.: `Coletânea 2018 - 4ª Ed. · Dedicação`, `Coletânea 2018 - 4ª Ed. · Crianças e Adolescentes`, `Coletânea 2027 - 5ª Ed. · Corinhos`, `Coletânea 2027 - 5ª Ed. · Adoração e Exaltação do Senhor`).
  - As tags `PES`, `CIAs` e `Avulsos` aparecem tanto isoladas quanto com subtag (ex.: `PES`, `PES · tef26`, `PES · 9.2026`, `CIAs`, `CIAs · Louvor`, `Avulsos`, `Avulsos · GLTM`).
  - Existem ainda outras tags pai e etiquetas auxiliares que devem permanecer neutras (ex.: `Cultos Especiais · Casamento`, `Sugestões · Senhoras`, `Diversos`, `Diversos · weider`).
- Todas as superfícies do `coldigui` que exibem tags precisam distinguir rapidamente as 5 coleções principais sem sacrificar espaço horizontal nem altura nos chips compactos:
  - **Metadados do louvor** ([coldigom_meta_block.dart](../lib/features/catalog/presentation/widgets/coldigom_meta_block.dart), usado em [material_sheet.dart](../lib/features/catalog/presentation/widgets/material_sheet.dart) e [praise_screen.dart](../lib/features/catalog/presentation/pages/praise_screen.dart)).
  - **Etiquetas de versão agrupada / amendoim e barra de troca** ([chip_group_label.dart](../lib/features/carousel/presentation/widgets/chip_parts/chip_group_label.dart), [related_praises_bar.dart](../lib/features/catalog/presentation/widgets/related_praises_bar.dart) e `_CarouselVersionTagChip` em [carousel_swap_material_button.dart](../lib/features/carousel/presentation/widgets/carousel_swap_material_button.dart)).
  - **Filtros de tags** ([filter_tags_section.dart](../lib/features/catalog/presentation/widgets/filter_tags_section.dart), busca universal em [catalog_filters_sheet.dart](../lib/features/catalog/presentation/widgets/catalog_filters_sheet.dart) e pílulas de filtros ativos em [filters_panel.dart](../lib/features/catalog/presentation/widgets/filters_panel.dart)).

### Problema
1. Sem diferenciação por cor, todas as tags compartilham o mesmo dourado genérico, exigindo leitura integral da etiqueta durante a condução do culto.
2. Envolver a pílula com uma **borda colorida externa espessa** (modelo L2 anterior) briga visualmente com o fundo vinho dos cartões (`#6A3B39`), engole tons escuros como `PES` (`#0F1523`) e consome pixels preciosos em chips compactos no celular, além de criar problemas de contraste quando `Avulsos` usa cinza claro (`#EBEBEB`) sobre creme.

### Objetivo
Aplicar cores específicas exclusivamente às **5 tags pai** definidas — adotando a geometria **Modelo 1 — LightBeam Unificado na Parte Reta Inferior** com **+0 px de largura e +0 px de altura** em relação ao chip neutro:
- Preserva a identidade litúrgica *Coletânea Digital* com **miolo marfim (`AppColors.card` `#FFF8E1`)** e **texto vinho (`AppColors.title` `#6A2F2F` / `#562020`)**, substituindo a borda dourada nas 5 tags coloridas por uma **borda fina e delicada (`1.0 px` com `75%` de opacidade)** na cor da coleção (`praiseTagBorderColor` + `praiseTagBorderAlpha`, sem `BoxShadow` escura na base) para que o feixe de luz nasça direto da borda inferior sem fenda visual.
- Projeta um **feixe luminoso padronizado (halo + filamento incandescente branco)** idêntico tanto sobre fundos vinho escuros quanto sobre fundos creme, confinado estritamente à **parte reta inferior do chip** (`rInset` — sem vazar pelas curvas laterais), combinado a um **reflexo elíptico interno (`7.0 px`)** na base reta do miolo marfim.
- Adota **Ametista Real (`#7C3AED`)** como cor canônica de `Avulsos` (substituindo `#EBEBEB`) e azul-cobalto/marinho vivo (`#1E40AF` / `#60A5FA`) no feixe e borda de `PES` para evitar aparência de sombra cinzenta sobre fundo claro.

---

## 2. Escopo e Não-Escopo

### Dentro do escopo
- Mapeamento fixo das 5 tags pai e suas cores canônicas exatas definidas para o `coldigui`:
  - `Coletânea 2018 - 4ª Ed.` (`coletanea4`): `#9AB86E`
  - `PES` (`pes`): **`#0F1523`** *(azul-noite — ΔE 47,5 contra `Coletânea 2027 - 5ª Ed.` `#61839E`)*
  - `Coletânea 2027 - 5ª Ed.` (`coletanea5`): `#61839E`
  - `CIAs` (`cias`): **`#CD0203`** *(vermelho vivo)*
  - `Avulsos` (`avulsos`): **`#7C3AED`** *(roxo Ametista Real — garante contraste AA sobre creme/marfim e separação clara contra `PES`, `CIAs`, `Coletânea 5ª Ed.` e fundo vinho `#6A3B39`)*
- Resolução hierárquica pela tag pai: tanto a tag pai isolada quanto `<Tag Pai> · <Subtag>` aplicam a mesma cor canônica na borda externa (`1.0 px @ 75%`), no reflexo elíptico interno e no feixe reto inferior.
- Integração nas superfícies de UI do `coldigui` que já exibem tags de louvor:
  1. **Metadados do louvor**: [coldigom_meta_block.dart](../lib/features/catalog/presentation/widgets/coldigom_meta_block.dart) (exibido em [material_sheet.dart](../lib/features/catalog/presentation/widgets/material_sheet.dart) e [praise_screen.dart](../lib/features/catalog/presentation/pages/praise_screen.dart)).
  2. **Versões relacionadas / agrupamento em amendoim e barra ativa**: [chip_group_label.dart](../lib/features/carousel/presentation/widgets/chip_parts/chip_group_label.dart) (usado em [louvor_cluster_card.dart](../lib/features/catalog/presentation/widgets/louvor_cluster_card.dart)), [related_praises_bar.dart](../lib/features/catalog/presentation/widgets/related_praises_bar.dart) e [carousel_swap_material_button.dart](../lib/features/carousel/presentation/widgets/carousel_swap_material_button.dart) (`_CarouselVersionTagChip` e badge compacta).
  3. **Filtros de tags**:
     - Lista de coleções raiz e subtags em [filter_tags_section.dart](../lib/features/catalog/presentation/widgets/filter_tags_section.dart) (`FilterTagsOverviewSection` e `FilterTagDrillDownView`);
     - Resultados de tags na busca universal de [catalog_filters_sheet.dart](../lib/features/catalog/presentation/widgets/catalog_filters_sheet.dart);
     - Pílulas de filtros de tag ativos em [filters_panel.dart](../lib/features/catalog/presentation/widgets/filters_panel.dart) (`_ActiveFilterPill`), preservando integralmente o estilo cinza do modo **Ocultar** (`excluded == true`).
- Preservação do estilo neutro atual para todas as demais tags (`Cultos Especiais · ...`, `Sugestões · ...`, `Diversos`, `Diversos · ...` e eventuais tags futuras).
- Módulo puro de resolução/normalização (`praise_tag_tone.dart`), tokens `PraiseTagBeamPalette` e `PraiseTagColors` em [color_extensions.dart](../lib/core/theme/color_extensions.dart), widget compartilhado (`PraiseTagPill` + `PraiseTagLightBeamPainter`) e cobertura por testes unitários e de widget.

### Fora do escopo (nesta versão)
- Passar a exibir pílulas de tags em cards soltos (`LouvorGroupCard` fora de cluster) que atualmente não exibem tags.
- Alterações nas telas de leitura/execução (`pdf_reader`, `chords`, `score_reader`, `gestures`, `lyrics`).
- Alterações no widget legado [catalog_filter_sections.dart](../lib/features/catalog/presentation/widgets/catalog_filter_sections.dart) (substituído pelo fluxo de [catalog_filters_sheet.dart](../lib/features/catalog/presentation/widgets/catalog_filters_sheet.dart)).
- Alterações em formulários de contribuição (`MetadataField.tags` em [contribution_kind.dart](../lib/features/contributions/domain/entities/contribution_kind.dart)).
- Alterações em schema Isar (`lib/core/database/`), worker Cloudflare (`workers/plpcg-catalog/`) ou payload da API remota do Coldigom.
- Personalização de cores pelo usuário ou coloração diferenciada por subtag.

---

## 3. Matriz de Cores das Tags Pai e Contraste (WCAG AA / AAA)

No **Coldigui**, o rótulo é sempre lido sobre o miolo **marfim (`AppColors.card` `#FFF8E1`)** com texto **vinho (`AppColors.title` `#6A2F2F` / `#562020`)** e **borda externa delicada (`1.0 px @ 75%`) na cor da coleção** (`praiseTagBorderColor` + `praiseTagBorderAlpha`). A cor canônica atua na borda externa, na elipse interna suave na base reta do miolo e no **feixe luminoso contínuo confinado à parte reta inferior**.

### Contraste tipográfico da base marfim (comum às 5 tags pai)
- **Texto `AppColors.title` (`#6A2F2F`) sobre fundo marfim `AppColors.card` (`#FFF8E1`)**: **9,59:1 (WCAG AAA)**
- **Texto `PraiseTagColors.textParent` (`#562020`) sobre `AppColors.card` (`#FFF8E1`)**: **11,3:1 (WCAG AAA)**
- Em estados compactos onde o texto usa `#140B08`, o contraste sobre `#FFF8E1` sobe para **18,28:1 (AAA)**.

### Matriz das 5 tags pai e renderização padronizada do Modelo 1

| Tone ID | Tag Pai (Coldigom) | Exemplos reais no catálogo | Cor canônica (`base`) | Tons do feixe (`bright` / `light` / `deep`) | Contraste em badge sólida | Comportamento padronizado (vinho `#6A3B39` e creme `#FFFDF5` / `#FFF8E1`) |
|---|---|---|---|---|---|---|
| `coletanea4` | `Coletânea 2018 - 4ª Ed.` | `Coletânea 2018 - 4ª Ed. · Dedicação` | `#9AB86E` | `#B6D08E` / `#E6F5CC` / `#6C8645` | **9,6:1 (AAA)** vs `#140B08` | Borda `deep` (`#6C8645`, `1.0 px @ 75%`) para nitidez + halo `bright`/`base` e filamento branco central na parte reta inferior + elipse interna `7 px`. |
| `pes` | `PES` | `PES`, `PES · tef26`, `PES · 9.2026` | **`#0F1523`** | `#1E40AF` / `#60A5FA` / `#172554` | **18,23:1 (AAA)** vs `#FFFFFF` | Borda `bright` (`#1E40AF`, `1.0 px @ 75%`) + feixe azul-marinho/cobalto (`light #60A5FA` + `bright #1E40AF`) com núcleo branco vivo e elipse interna `light`, sem parecer sombra cinzenta. |
| `coletanea5` | `Coletânea 2027 - 5ª Ed.` | `Coletânea 2027 - 5ª Ed. · Corinhos` | `#61839E` | `#8CB0CC` / `#D3E6F5` / `#3D5970` | **4,54:1 (AA)** vs `#FFFFFF` / **4,3:1** vs `#140B08` | Borda `#61839E` (`1.0 px @ 75%`) + halo `bright` (`#8CB0CC`)/`base` e filamento branco na parte reta inferior. |
| `cias` | `CIAs` | `CIAs`, `CIAs · Louvor` | **`#CD0203`** | `#F03E3E` / `#FFB2B2` / `#8C0102` | **5,82:1 (AA)** vs `#FFFFFF` | Borda `#CD0203` (`1.0 px @ 75%`) + feixe vermelho-rubi contínuo (`#F03E3E` + filamento branco) na parte reta inferior. |
| `avulsos` | `Avulsos` | `Avulsos`, `Avulsos · GLTM` | **`#7C3AED`** | `#A78BFA` / `#DDD6FE` / `#5B21B6` | **5,7:1 (AA)** vs `#FFFFFF` | Borda `#7C3AED` (`1.0 px @ 75%`) + feixe violeta Ametista Real (`#A78BFA` + filamento branco) igualmente nítido no vinho e no creme (`~5,3:1`–`5,6:1 AA`). |
| `neutral` | Qualquer outra tag | `Cultos Especiais · Casamento`, `Diversos` | Sem feixe colorido | N/A | **≥ 7,5:1 (AAA)** | Estilo neutro dourado atual (sem feixe nem brilho extra). |

---

## 4. Regras de Identificação e Normalização da Tag Pai

### Algoritmo determinístico em 3 passos
1. **Extração da tag pai (`extractPraiseParentTag`)**:
   - Aplicar `trim()` e normalizar sequências Unicode combinantes (NFD → NFC lógico para tratamento uniforme de acentos).
   - Se a string contiver o separador `catalogTagHierarchySeparator` (`' · '`, ou `·` `U+00B7` com espaços opcionais ao redor), capturar apenas o segmento anterior ao primeiro `·` e aplicar `trim()`.
   - **Nunca** quebrar em `-`, pois `Coletânea 2018 - 4ª Ed.` e `Coletânea 2027 - 5ª Ed.` contêm hífen no próprio nome da tag pai.
2. **Normalização para comparação**:
   - Converter para minúsculas (`toLowerCase()`).
   - Remover marcas diacríticas combinantes (`[\u0300-\u036f]`) e mapear caracteres acentuados pré-compostos (`àáâãäå` → `a`, `èéêë` → `e`, `ìíîï` → `i`, `òóôõö` → `o`, `ùúûü` → `u`, `ç` → `c`, `ñ` → `n` — alinhado ao padrão de [louvor_search_tokens.dart](../lib/core/utils/louvor_search_tokens.dart)).
   - Remover pontuação decorativa (`.` e `-`) e colapsar múltiplos espaços internos em um único espaço.
3. **Correspondência restrita às 5 tags pai (`resolvePraiseTagTone`)**:
   - `coletanea4`: corresponde ao padrão canônico normalizado de `Coletânea 2018 - 4ª Ed.` e variações diretas (`coletanea 4a ed`, `coletanea 4a edicao`, `coletanea 4 ed`, `coletanea 4 edicao`, `coletanea 2018 4a ed`, `coletanea 2018 4a edicao`, `coletanea 2018 4 ed`, `coletanea 2018 4 edicao`, aceitando `ª`/`a` e presença ou ausência de ano, ponto ou hífen). **Nunca** deve casar `"Coletânea"` genérico sem indicação da edição.
   - `coletanea5`: análogo para 5ª edição (`Coletânea 2027 - 5ª Ed.` e variações diretas com `5ª`/`5` + `ed`/`edicao`, com ou sem `2027`). **Nunca** deve casar `"Coletânea"` genérico sem indicação da edição.
   - `pes`: igualdade exata do segmento pai normalizado com `"pes"` (nunca substring — `"Pesquisa"` ou `"Esperança"` permanecem `neutral`).
   - `cias`: igualdade exata do segmento pai normalizado com `"cias"` (nunca substring — `"Notícias"` ou `"Crianças"` permanecem `neutral`).
   - `avulsos`: igualdade exata do segmento pai normalizado com `"avulsos"` (estrito ao plural canônico do catálogo).
   - Qualquer outro valor retorna `PraiseTagTone.neutral`.

### Regras específicas do `coldigui`
- **Múltiplas tags no mesmo louvor (`ColdigomMetaBlock`)**: cada tag em `meta.tagNames` é avaliada e renderizada de forma independente. Por exemplo, `['CIAs · Louvor', 'Coletânea 2018 - 4ª Ed. · Crianças e Adolescentes']` exibe uma pílula com feixe `#CD0203` e outra com feixe `#9AB86E` lado a lado.
- **Rótulos concatenados de versão (`clusterMemberLabel`)**: em [cluster_member_label.dart](../lib/features/catalog/domain/usecases/cluster_member_label.dart), quando um membro de cluster possui múltiplas tags distintas das demais versões, a função pode concatená-las com `' · '` (`distinct.join(' · ')`). Como o primeiro segmento corresponde à primeira tag ou à tag pai principal do membro, o resolver aplica a regra padrão sobre o segmento inicial — e `RelatedPraisesBar` / `ChipGroupLabel` aceitam `toneSource` opcional para evitar ambiguidades.
- **Modo Ocultar (`excluded == true`) nos filtros**: em [filters_panel.dart](../lib/features/catalog/presentation/widgets/filters_panel.dart) e [filter_tags_section.dart](../lib/features/catalog/presentation/widgets/filter_tags_section.dart), o estado de exclusão (*Ocultar*, fundo `#525252`, ícone `Icons.visibility_off_outlined`) tem prioridade visual sobre a cor da tag pai para não confundir exclusão com inclusão.

---

## 5. Experiência do Usuário (UX) e Diretrizes Visuais (*Coletânea Digital*)

### Anatomia definitiva — Modelo 1: LightBeam Unificado na Parte Reta Inferior
Aprovada após testes comparativos lado a lado entre fundo escuro e fundo creme em renderização real Flutter, a geometria preserva **+0 px de largura e +0 px de altura** no layout do chip, entrega exatamente a **mesma presença luminosa** no vinho e no creme e combina 3 camadas contínuas confinadas à **parte reta inferior (`rInset`)**:

1. **Feixe luminoso padronizado confinado à base reta (`PraiseTagLightBeamPainter` + `_PraiseTagBorderCoreBeamPainter`):**
   - Posicionado estritamente entre `left: rInset` e `right: rInset`, onde `rInset = r >= 999 ? (compact ? 10.0 : 12.0) : min(r, 8.0)`, impedindo qualquer vazamento para as pontas arredondadas, sem `BoxShadow` escura na pílula:
     - **Halo traseiro (`beamKey`):** `bottom: -6.5 px`, `height: 9.5 px`, centro `(cx, h * 0.36)`, achatamento `(h * 0.78) / w`, `blur 1.0`, gradiente `[beamCenter@0.95, beamMid@0.72, beamMid@0.30, beamMid@0.0]` em `[0.0, 0.50, 0.80, 1.0]`, onde `beamCenter = pes ? palette.light : palette.bright` e `beamMid = pes ? palette.bright : palette.base`.
     - **Filamento incandescente (`coreBeamKey`):** `bottom: -3.2 px`, `height: 5.2 px`, centro `(cx, h * 0.42)`, achatamento `(h * 0.62) / w`, `blur 0.35`, gradiente `[Colors.white@0.90, beamCenter@0.98, beamMid@0.58, beamMid@0.0]` em `[0.0, 0.36, 0.74, 1.0]`.
2. **Borda fina delicada na cor da coleção + miolo marfim legível**:
   - Fundo `AppColors.card` (`#FFF8E1`), borda externa delicada **`1.0 px` com `75%` de opacidade** (`praiseTagBorderAlpha = 0.75`; `1.5–2.0 px` @ `95%` quando `selected == true`) na cor de `praiseTagBorderColor` (`palette.bright` `#1E40AF` para `pes`; `palette.deep` `#6C8645` para `coletanea4`; `palette.base` nas demais) e texto `PraiseTagColors.textParent` (`#562020`, contraste **11,3:1 AAA**) com micro-relevo `textShadow`.
3. **Reflexo elíptico interno na base reta do miolo (`_PraiseTagInnerGlowPainter`, dentro de `ClipRRect`)**:
   - Elipse horizontal confinada a `left: rInset, right: rInset, bottom: 0, height: 7.0 px` (`squash = (h * 1.15) / w`, `alpha = 0.24` com paradas `[0.0, 0.55, 1.0]`, cor `pes ? palette.light : edgeColor`), conectando suavemente o miolo marfim ao filamento inferior.

### Regras de espaçamento, recorte e superfície
- **Zero aumento de caixa (`+0 px × +0 px`)**: o feixe inferior é posicionado via `Positioned` dentro de `Stack(clipBehavior: Clip.none)` com `IgnorePointer`, nunca alterando a largura nem a altura medida do chip em `Row`/`Wrap` (essencial para `ChipGroupLabel` nos gomos do amendoim e `CarouselLouvorChip` no mobile).
- **Respiro vertical em `Wrap` de múltiplas linhas**: em superfícies com várias linhas de tags (`ColdigomMetaBlock`, `RelatedPraisesBar`, `FiltersPanel`, `FilterTagDrillDownView` e `CatalogFiltersSheet`), usar `runSpacing: 12` (e `SizedBox(height: 8)` abaixo da tag em `FilterTagsOverviewSection`) para que o feixe de `6.5 px` sob uma linha tenha respiro uniforme sem tocar a linha inferior.

### Regras de responsividade, truncamento e acessibilidade
- **Anti-corte**: textos longos usam `maxLines: 1`, `overflow: TextOverflow.ellipsis` e `Tooltip(message: fullTag)` para leitura integral em toque longo ou hover. Em `ChipGroupLabel`, preserva-se o cálculo dinâmico `ChipGroupLabel.maxTextWidthFor(rowWidth)` (`clamp(0.4 × W, 64, 128)`).
- **Acessibilidade (WCAG 1.4.1)**: a informação nunca depende exclusivamente de cor — o rótulo textual integral (ou abreviado com tooltip no caso de barra compacta) permanece sempre visível, preservando semântica (`Semantics`) e áreas de toque mínimas nos filtros.

---

## 6. Arquitetura Técnica (Flutter / Riverpod)

Solução integralmente na camada de apresentação e domínio de catálogo no Flutter, **sem alterações** em Isar, `workers/plpcg-catalog/` ou API remota do Coldigom:

- **`lib/features/catalog/domain/utils/praise_tag_tone.dart`** *(módulo Dart puro)*:
  - Define `enum PraiseTagTone { coletanea4, pes, coletanea5, cias, avulsos, neutral }`.
  - Exporta `String extractPraiseParentTag(String tag)` e `PraiseTagTone resolvePraiseTagTone(String tag)`.
  - Reutiliza `catalogTagHierarchySeparator` de [catalog_tag_hierarchy.dart](../lib/features/catalog/domain/utils/catalog_tag_hierarchy.dart).
- **`lib/core/theme/color_extensions.dart`**:
  - Define `PraiseTagBeamPalette` (`base`, `bright`, `light`, `deep`) e `PraiseTagColors` com as 5 cores canônicas (`0xFF9AB86E`, `0xFF0F1523`, `0xFF61839E`, `0xFFCD0203`, `0xFF7C3AED`) e seus tons luminosos derivados (incluindo `pes` em azul-cobalto/marinho `#1E40AF` / `#60A5FA` / `#172554`).
- **`lib/features/catalog/presentation/widgets/praise_tag_pill.dart`**:
  - Parâmetros: `label`, `toneSource` (opcional, padrão `label`), `child` (modo wrapper), `leading`, `trailing`, `compact`, `onCreamBackground` (mantido na API para compatibilidade, renderizando o Modelo 1 unificado sobre vinho e creme), `selected`, `excluded`, `onTap`, `onRemove`, `tooltip`, `maxTextWidth`, `borderRadius`.
  - Exporta `praiseTagBorderAlpha` (`0.75`), `praiseTagBorderColor(tone, ...)` e `praiseTagOnCanonicalColor(tone)` (`Colors.white` para `pes`, `cias` e `avulsos`; `#140B08` para `coletanea4` e `coletanea5`).
  - Implementa `PraiseTagLightBeamPainter`, `_PraiseTagBorderCoreBeamPainter` e `_PraiseTagInnerGlowPainter` confinados via `rInset`, com chaves estáveis de teste (`beamKey(tone)`, `coreBeamKey(tone)`, `innerAccentKey(tone)`, `foregroundKey`).
  - Nunca usa `LayoutBuilder` interno (compatível com `Wrap` e `Row` de largura intrínseca).
- **Pontos de integração nas telas existentes**:
  - [coldigom_meta_block.dart](../lib/features/catalog/presentation/widgets/coldigom_meta_block.dart): `PraiseTagPill(label: tag)` com `Wrap(spacing: 6, runSpacing: 12)` sobre creme `#FFFDF5`.
  - [chip_group_label.dart](../lib/features/carousel/presentation/widgets/chip_parts/chip_group_label.dart): `PraiseTagPill` (modo compacto sobre vinho `#6A3B39`) envolvendo chip de borda `1.0 px @ 75%` via `praiseTagBorderColor`, raio `8` e miolo `AppColors.card`.
  - [related_praises_bar.dart](../lib/features/catalog/presentation/widgets/related_praises_bar.dart): `Wrap(..., runSpacing: 12)`, borda `1.0 px @ 75%` via `praiseTagBorderColor` e raio `20`.
  - [carousel_swap_material_button.dart](../lib/features/carousel/presentation/widgets/carousel_swap_material_button.dart): `_CarouselVersionTagChip` com borda `1.0 px @ 75%` via `praiseTagBorderColor` e raio `8`; badge compacta sobreposta (`!showLabel`) usando `praiseTagCanonicalColor` + `praiseTagOnCanonicalColor` (incluindo texto branco sobre `avulsos` `#7C3AED`).
  - [filter_tags_section.dart](../lib/features/catalog/presentation/widgets/filter_tags_section.dart): borda colorida `1.0 px @ 75%` via `praiseTagBorderColor` na pílula de `FilterTagsOverviewSection` com `SizedBox(height: 8)` antes da contagem, e `Wrap(..., runSpacing: 12)` + borda via `praiseTagBorderColor` e raio `20` em `FilterTagDrillDownView`.
  - [catalog_filters_sheet.dart](../lib/features/catalog/presentation/widgets/catalog_filters_sheet.dart): `Wrap(..., runSpacing: 12)` nos resultados de tags da busca universal e borda via `praiseTagBorderColor`/raio `20` em `_CountFilterChip`.
  - [filters_panel.dart](../lib/features/catalog/presentation/widgets/filters_panel.dart): `Wrap(..., runSpacing: 12)` e borda `1.0 px @ 75%` via `praiseTagBorderColor`/raio `18` em `_ActiveFilterPill` (`excluded == false`), mantendo `#525252` intacto quando `excluded == true`.

---

## 7. Requisitos Funcionais (RF) e Não Funcionais (RNF)

- **RF01**: Colorir exclusivamente as etiquetas pertencentes às 5 tags pai especificadas utilizando os códigos hex exatos: `Coletânea 4ª Ed.` (`#9AB86E`), `PES` (`#0F1523`), `Coletânea 5ª Ed.` (`#61839E`), `CIAs` (`#CD0203`) e `Avulsos` (`#7C3AED`).
- **RF02**: Aplicar o tom da tag pai ao feixe inferior e ao filete interno da pílula tanto para tags pai isoladas quanto para tags hierárquicas `<Tag Pai> · <Subtag>`.
- **RF03**: Manter todas as demais tags (`Cultos Especiais`, `Sugestões`, `Diversos`, tags desconhecidas) no estilo neutro padrão.
- **RF04**: Normalizar comparações (Unicode NFC/NFD, caixa, acentos, pontuação decorativa e espaços) sem falsos positivos por substring ou por `"Coletânea"` sem número de edição.
- **RF05**: Aplicar a identidade visual padronizada do **Modelo 1 — LightBeam Unificado na Parte Reta Inferior** (borda delicada `1.0 px @ 75%` na cor da coleção via `praiseTagBorderColor`, miolo marfim `#FFF8E1`, texto vinho `#562020`/`#6A2F2F`, elipse interna `7.0 px` e halo + filamento branco confinados à base reta via `rInset`, idênticos sobre vinho e creme, com `PES` em `#1E40AF`/`#60A5FA`) em `ColdigomMetaBlock`, `ChipGroupLabel`, `RelatedPraisesBar`, `CarouselSwapMaterialButton`, `FilterTagsSection`, `CatalogFiltersSheet` e `FiltersPanel`.
- **RF06**: Preservar a prioridade visual do estado de exclusão (*Ocultar* / `excluded == true`) nos filtros ativos e no modal de filtros.
- **RF07**: Manter inalterados os leitores de materiais, cards soltos fora de cluster, schema Isar, worker Cloudflare e API do Coldigom.
- **RNF01 (Acessibilidade / WCAG AA+)**: Garantir contraste tipográfico ≥ 4,5:1 em todas as pílulas (atingindo **9,59:1–11,3:1 AAA** no miolo `#FFF8E1`) e contraste ≥ 4,5:1 em badges sólidas com `Avulsos` `#7C3AED` (`5,7:1 AA` com texto branco).
- **RNF02 (Identidade Visual & Zero Inflação Espacial)**: Seguir integralmente a paleta *Coletânea Digital* ([color_extensions.dart](../lib/core/theme/color_extensions.dart)) e manter **+0 px de largura e +0 px de altura** no layout box de cada chip em relação ao estilo neutro.
- **RNF03 (Desempenho)**: Resolução pura `O(1)` em memória síncrona e pintura em `CustomPainter` isolada por `RepaintBoundary`.
- **RNF04 (Offline-first e Zero Regressão de Dados)**: Funcionar igualmente com catálogo offline cacheado no Isar e resultados remotos.
- **RNF05 (Responsividade e Anti-Corte)**: Zero overflow horizontal em mobile estreito (`< 360px`), tablet e desktop, preservando truncamento por elipse, tooltips e `runSpacing: 12` em listas `Wrap`.

---

## 8. Critérios de Aceite e Estratégia de Verificação

### Testes automatizados
1. **Testes unitários (`test/unit/features/catalog/praise_tag_tone_test.dart`)**:
   - Casos positivos para as 5 tags pai isoladas e com subtag (`·`), variações de caixa, acentuação, Unicode NFD/NFC e casos negativos/neutros obrigatórios.
2. **Testes de widget**:
   - [praise_tag_pill_test.dart](../test/widget/features/catalog/praise_tag_pill_test.dart): validar as 5 cores canônicas (incluindo `PES = #0F1523` / borda `#1E40AF`, `CIAs = #CD0203` e `Avulsos = #7C3AED`), `praiseTagBorderColor`, `praiseTagOnCanonicalColor`, presença do halo (`beamKey`), filamento contínuo (`coreBeamKey`) e elipse interna (`innerAccentKey`) confinados a `rInset`, borda delicada `1.0 px @ 75%` sem `boxShadow` escura, miolo marfim `AppColors.card`, **paridade exata de dimensões (`+0 px` largura/altura)** no wrapper, variante neutra, estado `excluded: true`, e truncamento de tag longa sem overflow.
   - Atualização/execução de [coldigom_meta_block_test.dart](../test/widget/features/catalog/coldigom_meta_block_test.dart), [filters_panel_test.dart](../test/widget/features/catalog/filters_panel_test.dart), [catalog_filters_sheet_test.dart](../test/widget/features/catalog/catalog_filters_sheet_test.dart) e suíte do carrossel (`test/widget/features/carousel/`).

### Validação visual e de regressão
- Conferir em app Web/Mobile:
  - Cartões agrupados em amendoim (`LouvorClusterCard` / `ChipGroupLabel` sobre `#6A3B39`) e barra do carrossel (`CarouselNavigatorBar`) com feixe luminoso na parte reta sob o chip sem aumentar dimensões;
  - `MaterialSheet` / `ColdigomMetaBlock` e `CatalogFiltersSheet` sobre fundo creme `#FFFDF5` com exatamente o mesmo LightBeam padronizado do Modelo 1, espaçamento vertical `runSpacing: 12` e `Avulsos` Ametista `#7C3AED`;
  - `flutter analyze` e suíte de testes sem falhas.
