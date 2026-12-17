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
Aplicar cores específicas exclusivamente às **5 tags pai** definidas — adotando a geometria **Variante C — Feixe de Luz Sob o Chip (`LightBeam`, Teste 2 Polido)** com **+0 px de largura e +0 px de altura** em relação ao chip neutro:
- Preserva a identidade litúrgica *Coletânea Digital* com **miolo marfim (`AppColors.card` `#FFF8E1`)** e **texto vinho (`AppColors.title` `#6A2F2F` / `#562020`)**, substituindo a borda dourada nas 5 tags coloridas por uma **borda fina (`1.5 px`) na própria cor da coleção** (`praiseTagBorderColor`, sem `BoxShadow` escura na base) para que o feixe de luz nasça direto da borda inferior sem fenda visual.
- Projeta um **feixe de luz elíptico contínuo** logo abaixo da borda inferior do chip (na mesma linguagem visual de [light_beam.dart](../lib/core/widgets/light_beam.dart)) combinado a um **brilho elíptico interno largo (`90%`)** na base do marfim, adaptando-se opticamente à superfície: **emissão luminosa** sobre fundos vinho escuros e **reflexo de vitral saturado (`C2 · Vitral Equilibrado`)** sobre fundos creme.
- Adota **Ametista Real (`#7C3AED`)** como cor canônica de `Avulsos` (substituindo `#EBEBEB`), eliminando conflitos de contraste em superfícies claras.

---

## 2. Escopo e Não-Escopo

### Dentro do escopo
- Mapeamento fixo das 5 tags pai e suas cores canônicas exatas definidas para o `coldigui`:
  - `Coletânea 2018 - 4ª Ed.` (`coletanea4`): `#9AB86E`
  - `PES` (`pes`): **`#0F1523`** *(azul-noite — ΔE 47,5 contra `Coletânea 2027 - 5ª Ed.` `#61839E`)*
  - `Coletânea 2027 - 5ª Ed.` (`coletanea5`): `#61839E`
  - `CIAs` (`cias`): **`#CD0203`** *(vermelho vivo)*
  - `Avulsos` (`avulsos`): **`#7C3AED`** *(roxo Ametista Real — garante contraste AA sobre creme/marfim e separação clara contra `PES`, `CIAs`, `Coletânea 5ª Ed.` e fundo vinho `#6A3B39`)*
- Resolução hierárquica pela tag pai: tanto a tag pai isolada quanto `<Tag Pai> · <Subtag>` aplicam a mesma cor canônica na borda externa (`1.5 px`), no brilho elíptico interno e no feixe inferior.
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

No **Coldigui**, o rótulo é sempre lido sobre o miolo **marfim (`AppColors.card` `#FFF8E1`)** com texto **vinho (`AppColors.title` `#6A2F2F` / `#562020`)** e **borda externa fina (`1.5 px`) na cor da coleção** (`praiseTagBorderColor`). A cor canônica atua na borda externa, na elipse interna suave na base do miolo e no **feixe de luz elíptico contínuo sob a borda inferior**.

### Contraste tipográfico da base marfim (comum às 5 tags pai)
- **Texto `AppColors.title` (`#6A2F2F`) sobre fundo marfim `AppColors.card` (`#FFF8E1`)**: **9,59:1 (WCAG AAA)**
- **Texto `PraiseTagColors.textParent` (`#562020`) sobre `AppColors.card` (`#FFF8E1`)**: **11,3:1 (WCAG AAA)**
- Em estados compactos onde o texto usa `#140B08`, o contraste sobre `#FFF8E1` sobe para **18,28:1 (AAA)**.

### Matriz das 5 tags pai e adaptação óptica do feixe

| Tone ID | Tag Pai (Coldigom) | Exemplos reais no catálogo | Cor canônica (`base`) | Tons do feixe (`bright` / `light` / `deep`) | Contraste em badge sólida | Comportamento no fundo escuro (`#6A3B39` / `#4B2D2B`) | Comportamento no fundo creme (`#FFFDF5` / `#FFF8E1`) |
|---|---|---|---|---|---|---|---|
| `coletanea4` | `Coletânea 2018 - 4ª Ed.` | `Coletânea 2018 - 4ª Ed. · Dedicação` | `#9AB86E` | `#B6D08E` / `#E6F5CC` / `#6C8645` | **9,6:1 (AAA)** vs `#140B08` | Borda `#9AB86E` + emissão luminosa oliva (`bright` + núcleo branco contínuo) + elipse interna `8 px`. | Vitral Equilibrado (`C2`): borda e núcleo do feixe usam `deep` (`#6C8645`) afinando para `#9AB86E`, mantendo contorno nítido sobre creme (`#FFFDF5`). |
| `pes` | `PES` | `PES`, `PES · tef26`, `PES · 9.2026` | **`#0F1523`** | `#3B4F78` / `#8BA2CC` / `#060911` | **18,23:1 (AAA)** vs `#FFFFFF` | Como `#0F1523` é escuro demais sobre vinho (`1,48:1`), a borda usa `bright` (`#3B4F78`) e a emissão combina `light` (`#8BA2CC`) + `bright` para brilhar em azul-aço visível de longe. | Vitral Equilibrado (`C2`): borda `#0F1523` (**17,16:1 AAA** contra `#FFF8E1`) e reflexo azul-noite nítido sem contorno auxiliar. |
| `coletanea5` | `Coletânea 2027 - 5ª Ed.` | `Coletânea 2027 - 5ª Ed. · Corinhos` | `#61839E` | `#8CB0CC` / `#D3E6F5` / `#3D5970` | **4,54:1 (AA)** vs `#FFFFFF` / **4,3:1** vs `#140B08` | Borda `#61839E` + emissão luminosa azul-acinzentada (`bright` `#8CB0CC`) sob a borda inferior. | Vitral Equilibrado (`C2`): borda e núcleo `#61839E` sobre creme (`3,77:1` de superfície) com elipse interna suave `8 px`. |
| `cias` | `CIAs` | `CIAs`, `CIAs · Louvor` | **`#CD0203`** | `#F03E3E` / `#FFB2B2` / `#8C0102` | **5,82:1 (AA)** vs `#FFFFFF` | Borda `#CD0203` + emissão luminosa vermelho-rubi contínua abraçando a aresta inferior. | Vitral Equilibrado (`C2`): borda `#CD0203` e reflexo vermelho vivo (`5,48:1 AA` contra creme) nascendo direto da borda inferior. |
| `avulsos` | `Avulsos` | `Avulsos`, `Avulsos · GLTM` | **`#7C3AED`** | `#A78BFA` / `#DDD6FE` / `#5B21B6` | **5,7:1 (AA)** vs `#FFFFFF` | Borda `#7C3AED` + emissão luminosa violeta Ametista Real (`bright` `#A78BFA`), separando-se bem de `PES`, `CIAs` e do vinho `#6A3B39`. | Vitral Equilibrado (`C2`): borda `#7C3AED` com contraste nativo contra creme `#FFF8E1` (**~5,3:1 AA**) e `#FFFDF5` (**~5,6:1 AA**), eliminando o antigo contorno auxiliar. |
| `neutral` | Qualquer outra tag | `Cultos Especiais · Casamento`, `Diversos` | Sem feixe colorido | N/A | **≥ 7,5:1 (AAA)** | Estilo neutro dourado atual (sem feixe nem brilho extra). | Estilo neutro atual sem poluição visual. |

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

### Anatomia definitiva — Variante C (Teste 2 Polido): Feixe de Luz Sob o Chip (`LightBeam`)
Aprovada após validação comparativa em renderização real Flutter, a geometria preserva **+0 px de largura e +0 px de altura** no layout do chip (exatamente a mesma caixa do chip neutro) e combina 3 camadas contínuas sem fenda escura entre a borda e o brilho:

1. **Feixe de luz elíptico contínuo sob a borda inferior (`PraiseTagLightBeamPainter` + `_PraiseTagBorderCoreBeamPainter`):**
   - Renderizado em `Stack(clipBehavior: Clip.none)` com `IgnorePointer`, sem `BoxShadow` escura na pílula (eliminando qualquer fenda entre borda e brilho) e sem aumentar a caixa de layout:
     - **Sobre superfície escura (`onCreamBackground == false`):** halo traseiro (`left/right: -6 px`, `bottom: -7.5 px`, `height: 11.5 px`, `blur 1.3`, `beamCenter@0.86 → beamMid@0.60 → transparente`) combinado ao núcleo luminoso fino abraçando a aresta inferior da borda (`bottom: -2 px`, `height: 5 px`, `blur 0.6`, `Colors.white@0.72 → beamCenter@0.85 → transparente`).
     - **Sobre superfície creme (`onCreamBackground == true`, calibragem `C2 · Vitral Equilibrado`):** halo vitral traseiro (`left/right: -4 px`, `bottom: -6.5 px`, `height: 10.5 px`, `blur 1.4`, `base@0.48 → bright@0.24 → transparente`) combinado ao núcleo saturado abraçando a borda inferior (`bottom: -3.5 px`, `height: 5.5 px`, `vitralCore@0.72 → base@0.38 → transparente`).
2. **Borda fina na cor da coleção + miolo marfim legível**:
   - Fundo `AppColors.card` (`#FFF8E1`), borda externa `1.5 px` (`1.8 px` quando `selected == true`) na cor retornada por `praiseTagBorderColor` (`palette.bright` para `pes` no escuro; `palette.deep` para `coletanea4` no creme; `palette.base` nas demais) e texto `PraiseTagColors.textParent` (`#562020`, contraste **11,3:1 AAA**) com micro-relevo `textShadow`.
3. **Brilho elíptico interno largo na base do miolo (`_PraiseTagInnerGlowPainter`, dentro de `ClipRRect`)**:
   - Elipse horizontal cobrindo `90%` da largura interna e `8.0 px` de altura encostada na borda inferior (`edgeColor@0.24` no escuro / `edgeColor@0.20` no creme → transparente), evitando manchas circulares localizadas e conectando o interior do marfim ao feixe externo.

### Regras de espaçamento, recorte e superfície
- **Zero aumento de caixa (`+0 px × +0 px`)**: o feixe inferior é posicionado via `Positioned` dentro de `Stack(clipBehavior: Clip.none)` com `IgnorePointer`, nunca alterando a largura nem a altura medida do chip em `Row`/`Wrap` (essencial para `ChipGroupLabel` nos gomos do amendoim e `CarouselLouvorChip` no mobile).
- **Respiro vertical em `Wrap` de múltiplas linhas**: em superfícies com várias linhas de tags (`ColdigomMetaBlock`, `RelatedPraisesBar`, `FiltersPanel`, `FilterTagDrillDownView` e `CatalogFiltersSheet`), usar `runSpacing: 10` (e respiro equivalente abaixo da tag em `FilterTagsOverviewSection`) para que o feixe de `8–9 px` sob uma linha não encoste na linha inferior nem seja cortado por `ClipRect`.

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
  - Define `PraiseTagBeamPalette` (`base`, `bright`, `light`, `deep`) e `PraiseTagColors` com as 5 cores canônicas (`0xFF9AB86E`, `0xFF0F1523`, `0xFF61839E`, `0xFFCD0203`, `0xFF7C3AED`) e seus tons derivados para emissão luminosa e reflexo de vitral.
- **`lib/features/catalog/presentation/widgets/praise_tag_pill.dart`**:
  - Parâmetros: `label`, `toneSource` (opcional, padrão `label`), `child` (modo wrapper), `leading`, `trailing`, `compact`, `onCreamBackground` (seleciona emissão luminosa sobre vinho vs. reflexo de vitral `C2` sobre creme), `selected`, `excluded`, `onTap`, `onRemove`, `tooltip`, `maxTextWidth`, `borderRadius`.
  - Exporta `praiseTagBorderColor(tone, onCreamBackground: ...)` e `praiseTagOnCanonicalColor(tone)` (`Colors.white` para `pes`, `cias` e `avulsos`; `#140B08` para `coletanea4` e `coletanea5`).
  - Implementa `PraiseTagLightBeamPainter`, `_PraiseTagBorderCoreBeamPainter` e `_PraiseTagInnerGlowPainter`, com chaves estáveis de teste (`beamKey(tone)`, `coreBeamKey(tone)`, `innerAccentKey(tone)`, `foregroundKey`).
  - Nunca usa `LayoutBuilder` interno (compatível com `Wrap` e `Row` de largura intrínseca).
- **Pontos de integração nas telas existentes**:
  - [coldigom_meta_block.dart](../lib/features/catalog/presentation/widgets/coldigom_meta_block.dart): `PraiseTagPill(label: tag)` com `Wrap(spacing: 6, runSpacing: 10)` sobre creme `#FFFDF5`.
  - [chip_group_label.dart](../lib/features/carousel/presentation/widgets/chip_parts/chip_group_label.dart): `PraiseTagPill` (modo compacto sobre vinho `#6A3B39`) envolvendo chip de borda `1.5 px` via `praiseTagBorderColor`, raio `8` e miolo `AppColors.card`.
  - [related_praises_bar.dart](../lib/features/catalog/presentation/widgets/related_praises_bar.dart): `Wrap(..., runSpacing: 10)`, borda via `praiseTagBorderColor` e raio `20`.
  - [carousel_swap_material_button.dart](../lib/features/carousel/presentation/widgets/carousel_swap_material_button.dart): `_CarouselVersionTagChip` com borda `1.5 px` via `praiseTagBorderColor` e raio `8`; badge compacta sobreposta (`!showLabel`) usando `praiseTagCanonicalColor` + `praiseTagOnCanonicalColor` (incluindo texto branco sobre `avulsos` `#7C3AED`).
  - [filter_tags_section.dart](../lib/features/catalog/presentation/widgets/filter_tags_section.dart): borda colorida via `praiseTagBorderColor` na pílula de `FilterTagsOverviewSection` com respiro vertical antes da contagem, e `Wrap(..., runSpacing: 10)` + borda via `praiseTagBorderColor` e raio `20` em `FilterTagDrillDownView`.
  - [catalog_filters_sheet.dart](../lib/features/catalog/presentation/widgets/catalog_filters_sheet.dart): `Wrap(..., runSpacing: 10)` nos resultados de tags da busca universal e borda via `praiseTagBorderColor`/raio `20` em `_SearchResultChip`.
  - [filters_panel.dart](../lib/features/catalog/presentation/widgets/filters_panel.dart): `Wrap(..., runSpacing: 10)` e borda via `praiseTagBorderColor`/raio `18` em `_ActiveFilterPill` (`excluded == false`), mantendo `#525252` intacto quando `excluded == true`.

---

## 7. Requisitos Funcionais (RF) e Não Funcionais (RNF)

- **RF01**: Colorir exclusivamente as etiquetas pertencentes às 5 tags pai especificadas utilizando os códigos hex exatos: `Coletânea 4ª Ed.` (`#9AB86E`), `PES` (`#0F1523`), `Coletânea 5ª Ed.` (`#61839E`), `CIAs` (`#CD0203`) e `Avulsos` (`#7C3AED`).
- **RF02**: Aplicar o tom da tag pai ao feixe inferior e ao filete interno da pílula tanto para tags pai isoladas quanto para tags hierárquicas `<Tag Pai> · <Subtag>`.
- **RF03**: Manter todas as demais tags (`Cultos Especiais`, `Sugestões`, `Diversos`, tags desconhecidas) no estilo neutro padrão.
- **RF04**: Normalizar comparações (Unicode NFC/NFD, caixa, acentos, pontuação decorativa e espaços) sem falsos positivos por substring ou por `"Coletânea"` sem número de edição.
- **RF05**: Aplicar a identidade visual padronizada da **Variante C — Feixe de Luz Sob o Chip (`LightBeam`, Teste 2 Polido)** (borda `1.5 px` na cor da coleção via `praiseTagBorderColor`, miolo marfim `#FFF8E1`, texto vinho `#562020`/`#6A2F2F`, elipse interna suave `90%` e feixe elíptico contínuo sem fenda sob a borda inferior com calibragem `C2 · Vitral Equilibrado` no creme e emissão luminosa no vinho) em `ColdigomMetaBlock`, `ChipGroupLabel`, `RelatedPraisesBar`, `CarouselSwapMaterialButton`, `FilterTagsSection`, `CatalogFiltersSheet` e `FiltersPanel`.
- **RF06**: Preservar a prioridade visual do estado de exclusão (*Ocultar* / `excluded == true`) nos filtros ativos e no modal de filtros.
- **RF07**: Manter inalterados os leitores de materiais, cards soltos fora de cluster, schema Isar, worker Cloudflare e API do Coldigom.
- **RNF01 (Acessibilidade / WCAG AA+)**: Garantir contraste tipográfico ≥ 4,5:1 em todas as pílulas (atingindo **9,59:1–11,3:1 AAA** no miolo `#FFF8E1`) e contraste ≥ 4,5:1 em badges sólidas com `Avulsos` `#7C3AED` (`5,7:1 AA` com texto branco).
- **RNF02 (Identidade Visual & Zero Inflação Espacial)**: Seguir integralmente a paleta *Coletânea Digital* ([color_extensions.dart](../lib/core/theme/color_extensions.dart)) e manter **+0 px de largura e +0 px de altura** no layout box de cada chip em relação ao estilo neutro.
- **RNF03 (Desempenho)**: Resolução pura `O(1)` em memória síncrona e pintura em `CustomPainter` isolada por `RepaintBoundary`.
- **RNF04 (Offline-first e Zero Regressão de Dados)**: Funcionar igualmente com catálogo offline cacheado no Isar e resultados remotos.
- **RNF05 (Responsividade e Anti-Corte)**: Zero overflow horizontal em mobile estreito (`< 360px`), tablet e desktop, preservando truncamento por elipse, tooltips e `runSpacing: 10` em listas `Wrap`.

---

## 8. Critérios de Aceite e Estratégia de Verificação

### Testes automatizados
1. **Testes unitários (`test/unit/features/catalog/praise_tag_tone_test.dart`)**:
   - Casos positivos para as 5 tags pai isoladas e com subtag (`·`), variações de caixa, acentuação, Unicode NFD/NFC e casos negativos/neutros obrigatórios.
2. **Testes de widget**:
   - [praise_tag_pill_test.dart](../test/widget/features/catalog/praise_tag_pill_test.dart): validar as 5 cores canônicas (incluindo `PES = #0F1523`, `CIAs = #CD0203` e `Avulsos = #7C3AED`), `praiseTagBorderColor`, `praiseTagOnCanonicalColor`, presença do halo (`beamKey`), núcleo contínuo (`coreBeamKey`) e elipse interna (`innerAccentKey`) tanto para `onCreamBackground: true` (vitral `C2`) quanto `false` (emissão escura), borda colorida `1.5 px` sem `boxShadow` escura, miolo marfim `AppColors.card`, **paridade exata de dimensões (`+0 px` largura/altura)** no wrapper, variante neutra, estado `excluded: true`, e truncamento de tag longa sem overflow.
   - Atualização/execução de [coldigom_meta_block_test.dart](../test/widget/features/catalog/coldigom_meta_block_test.dart), [filters_panel_test.dart](../test/widget/features/catalog/filters_panel_test.dart), [catalog_filters_sheet_test.dart](../test/widget/features/catalog/catalog_filters_sheet_test.dart) e suíte do carrossel (`test/widget/features/carousel/`).

### Validação visual e de regressão
- Conferir em app Web/Mobile:
  - Cartões agrupados em amendoim (`LouvorClusterCard` / `ChipGroupLabel` sobre `#6A3B39`) e barra do carrossel (`CarouselNavigatorBar`) com feixe luminoso sob o chip sem aumentar dimensões;
  - `MaterialSheet` / `ColdigomMetaBlock` e `CatalogFiltersSheet` sobre fundo creme `#FFFDF5` com calibragem `C2 · Vitral Equilibrado`, espaçamento vertical `runSpacing: 10` e `Avulsos` Ametista `#7C3AED`;
  - `flutter analyze` e suíte de testes sem falhas.
