# PRD — Cores Específicas para Tags Pai de Louvores (`coldigui`)

> Documento de planejamento do **Coldigui** (*Coletânea Digital*) para diferenciação visual por cor das **5 tags pai** do catálogo Coldigom nas superfícies de catálogo, metadados, versões agrupadas e filtros, em conformidade com o sistema visual em [color_extensions.dart](../lib/core/theme/color_extensions.dart) e equivalente funcional ao `PRD-CORES-TAGS-LOUVORES.md` do *PLPCG Projeção*.

---

## 1. Visão Geral e Problema

### Contexto atual
- O catálogo sincronizado do Coldigom entrega as etiquetas de cada louvor em `ColdigomPraiseMetadata.tagNames` ([coldigom_praise_metadata.dart](../lib/features/coldigom/domain/entities/coldigom_praise_metadata.dart)), usando taxonomia hierárquica no formato `<Tag Pai>` ou `<Tag Pai> · <Subtag>` com o separador `catalogTagHierarchySeparator = ' · '` (`U+00B7`) definido em [catalog_tag_hierarchy.dart](../lib/features/catalog/domain/utils/catalog_tag_hierarchy.dart):
  - As tags das Coletâneas 4ª e 5ª edição chegam acompanhadas de subtag temática/seção (ex.: `Coletânea 2018 - 4ª Ed. · Dedicação`, `Coletânea 2018 - 4ª Ed. · Crianças e Adolescentes`, `Coletânea 2027 - 5ª Ed. · Corinhos`, `Coletânea 2027 - 5ª Ed. · Adoração e Exaltação do Senhor`).
  - As tags `PES`, `CIAs` e `Avulsos` aparecem tanto isoladas quanto com subtag (ex.: `PES`, `PES · tef26`, `PES · 9.2026`, `CIAs`, `CIAs · Louvor`, `Avulsos`, `Avulsos · GLTM`).
  - Existem ainda outras tags pai e etiquetas auxiliares que devem permanecer neutras (ex.: `Cultos Especiais · Casamento`, `Sugestões · Senhoras`, `Diversos`, `Diversos · weider`).
- Hoje, todas as superfícies do `coldigui` que exibem tags aplicam o mesmo tratamento visual neutro/dourado indistinto:
  - **Metadados do louvor** ([coldigom_meta_block.dart](../lib/features/catalog/presentation/widgets/coldigom_meta_block.dart), usado em [material_sheet.dart](../lib/features/catalog/presentation/widgets/material_sheet.dart) e [praise_screen.dart](../lib/features/catalog/presentation/pages/praise_screen.dart)): pílulas idênticas com `AppColors.gold` a `0.2` de opacidade e borda `AppColors.gold`.
  - **Etiquetas de versão agrupada / amendoim e barra de troca** ([chip_group_label.dart](../lib/features/carousel/presentation/widgets/chip_parts/chip_group_label.dart), [related_praises_bar.dart](../lib/features/catalog/presentation/widgets/related_praises_bar.dart) e `_CarouselVersionTagChip` em [carousel_swap_material_button.dart](../lib/features/carousel/presentation/widgets/carousel_swap_material_button.dart)): todas exibem o mesmo dourado genérico (`AppColors.gold`).
  - **Filtros de tags** ([filter_tags_section.dart](../lib/features/catalog/presentation/widgets/filter_tags_section.dart), busca universal em [catalog_filters_sheet.dart](../lib/features/catalog/presentation/widgets/catalog_filters_sheet.dart) e pílulas ativas em [filters_panel.dart](../lib/features/catalog/presentation/widgets/filters_panel.dart)): sem sinalização visual da coleção/tag pai.

### Problema
Durante a preparação ou condução do culto (e ao navegar entre versões relacionadas de um mesmo louvor agrupado em "amendoim"), todas as tags compartilham exatamente o mesmo estilo visual dourado/neutro. O músico ou operador precisa ler integralmente cada etiqueta para distinguir se uma versão ou resultado pertence à Coletânea 4ª Ed., Coletânea 5ª Ed., PES, CIAs ou Avulsos, aumentando o tempo de varredura visual.

### Objetivo
Aplicar cores específicas exclusivamente às **5 tags pai** definidas — preservando a identidade litúrgica *Coletânea Digital* por meio de uma pílula com **fundo bege (`AppColors.card` `#FFF8E1`)**, **texto vinho (`AppColors.title` `#6A2F2F`)**, **borda dourada fina (`AppColors.gold` `#D4AF37`)** e a **cor canônica da tag pai posicionada "atrás" dessa borda** — garantindo contraste WCAG AA/AAA nos **dois fundos** do aplicativo (vinho escuro e creme) e mantendo todas as demais tags no estilo neutro atual.

---

## 2. Escopo e Não-Escopo

### Dentro do escopo
- Mapeamento fixo das 5 tags pai e suas cores canônicas exatas definidas para o `coldigui`:
  - `Coletânea 2018 - 4ª Ed.` (`coletanea4`): `#9AB86E`
  - `PES` (`pes`): **`#0F1523`** *(azul-noite — adotado no `coldigui` para elevar a separação visual contra `Coletânea 2027 - 5ª Ed.` `#61839E` de ΔE 7,5 para ΔE 47,5)*
  - `Coletânea 2027 - 5ª Ed.` (`coletanea5`): `#61839E`
  - `CIAs` (`cias`): **`#CD0203`** *(vermelho vivo — alteração específica solicitada para o `coldigui`)*
  - `Avulsos` (`avulsos`): `#EBEBEB`
- Resolução hierárquica pela tag pai: tanto a tag pai isolada quanto `<Tag Pai> · <Subtag>` aplicam a mesma cor canônica à pílula inteira.
- Integração nas superfícies de UI do `coldigui` que já exibem tags de louvor:
  1. **Metadados do louvor**: [coldigom_meta_block.dart](../lib/features/catalog/presentation/widgets/coldigom_meta_block.dart) (exibido em [material_sheet.dart](../lib/features/catalog/presentation/widgets/material_sheet.dart) e [praise_screen.dart](../lib/features/catalog/presentation/pages/praise_screen.dart)).
  2. **Versões relacionadas / agrupamento em amendoim e barra ativa**: [chip_group_label.dart](../lib/features/carousel/presentation/widgets/chip_parts/chip_group_label.dart) (usado em [louvor_cluster_card.dart](../lib/features/catalog/presentation/widgets/louvor_cluster_card.dart)), [related_praises_bar.dart](../lib/features/catalog/presentation/widgets/related_praises_bar.dart) e [carousel_swap_material_button.dart](../lib/features/carousel/presentation/widgets/carousel_swap_material_button.dart) (`_CarouselVersionTagChip` e badge compacta).
  3. **Filtros de tags**:
     - Lista de coleções raiz e subtags em [filter_tags_section.dart](../lib/features/catalog/presentation/widgets/filter_tags_section.dart) (`FilterTagsOverviewSection` e `FilterTagDrillDownView`);
     - Resultados de tags na busca universal de [catalog_filters_sheet.dart](../lib/features/catalog/presentation/widgets/catalog_filters_sheet.dart);
     - Pílulas de filtros de tag ativos em [filters_panel.dart](../lib/features/catalog/presentation/widgets/filters_panel.dart) (`_ActiveFilterPill`), preservando integralmente o estilo cinza do modo **Ocultar** (`excluded == true`).
- Preservação do estilo neutro atual para todas as demais tags (`Cultos Especiais · ...`, `Sugestões · ...`, `Diversos`, `Diversos · ...` e eventuais tags futuras).
- Novo módulo puro de resolução/normalização (`praise_tag_tone.dart`), tokens de cor em [color_extensions.dart](../lib/core/theme/color_extensions.dart), widget compartilhado (`PraiseTagPill`) e cobertura por testes unitários e de widget.

### Fora do escopo (nesta versão)
- Passar a exibir pílulas de tags em cards soltos (`LouvorGroupCard` fora de cluster) que atualmente não exibem tags.
- Alterações nas telas de leitura/execução (`pdf_reader`, `chords`, `score_reader`, `gestures`, `lyrics`).
- Alterações no widget legado [catalog_filter_sections.dart](../lib/features/catalog/presentation/widgets/catalog_filter_sections.dart) (substituído pelo fluxo de [catalog_filters_sheet.dart](../lib/features/catalog/presentation/widgets/catalog_filters_sheet.dart)).
- Alterações em formulários de contribuição (`MetadataField.tags` em [contribution_kind.dart](../lib/features/contributions/domain/entities/contribution_kind.dart)).
- Alterações em schema Isar (`lib/core/database/`), worker Cloudflare (`workers/plpcg-catalog/`) ou payload da API remota do Coldigom.
- Personalização de cores pelo usuário ou coloração diferenciada por subtag.

---

## 3. Matriz de Cores das Tags Pai e Contraste (WCAG AA / AAA)

Diferentemente do *PLPCG Projeção* (onde a pílula é preenchida diretamente com a cor canônica), no **Coldigui** a leitura do rótulo ocorre sobre a superfície interna **bege (`AppColors.card` `#FFF8E1`)** com texto **vinho (`AppColors.title` `#6A2F2F`)**, mantendo a **borda dourada fina (`AppColors.gold` `#D4AF37`)** e posicionando a **cor canônica atrás da borda dourada**.

### Contraste tipográfico da base bege (comum às 5 tags pai)
- **Texto `AppColors.title` (`#6A2F2F`) sobre fundo bege `AppColors.card` (`#FFF8E1`)**: **9,59:1 (WCAG AAA)**
- **Texto `AppColors.title` (`#6A2F2F`) sobre bege de metadados (`#FFFDF5`)**: **10,01:1 (WCAG AAA)**
- Em estados compactos onde o texto da pílula usa `#140B08` ou `#4B2D2B`, o contraste sobre `#FFF8E1` sobe para **18,28:1** e **11,56:1 (AAA)**, respectivamente.

### Matriz das 5 tags pai (cor canônica na camada traseira)

| Tone ID | Tag Pai (Coldigom) | Exemplos reais no catálogo | Cor canônica (camada traseira) | Fundo interno & texto | Contraste do texto na pílula | Contraste da cor canônica vs superfícies do app | Observações de aplicação no `coldigui` |
|---|---|---|---|---|---|---|---|
| `coletanea4` | `Coletânea 2018 - 4ª Ed.` | `Coletânea 2018 - 4ª Ed. · Dedicação`, `Coletânea 2018 - 4ª Ed. · Crianças e Adolescentes` | `#9AB86E` | `#FFF8E1` / `#6A2F2F` | **9,59:1 (AAA)** | vs vinho `#4B2D2B`: **5,53:1** · vs creme `#FFF8E1`: **2,09:1** | Verde-oliva claro; ótimo recorte no scaffold vinho e destaque suave atrás do ouro no creme. |
| `pes` | `PES` | `PES`, `PES · tef26`, `PES · 9.2026` | **`#0F1523`** | `#FFF8E1` / `#6A2F2F` | **9,59:1 (AAA)** | vs creme `#FFF8E1`: **17,16:1 (AAA)** · vs `#FFFFFF`: **18,23:1 (AAA)** · vs vinho `#4B2D2B`: **1,48:1** (`#6A3B39`: **1,99:1**) | Azul-noite profundo (ΔE **47,5** vs `Coletânea 2027` `#61839E`). Sobre superfícies vinho escuro (`#4B2D2B`/`#6A3B39`), a placa traseira `#0F1523` recebe um **micro-contorno claro sutil** (`#FFF8E1` a `0.25` de opacidade, `1 px`) para manter o recorte nítido; em micro-badge compacto sólido sem fundo bege, usar texto `#FFFFFF` (**18,23:1 AAA**). |
| `coletanea5` | `Coletânea 2027 - 5ª Ed.` | `Coletânea 2027 - 5ª Ed. · Corinhos`, `Coletânea 2027 - 5ª Ed. · Adoração e Exaltação do Senhor` | `#61839E` | `#FFF8E1` / `#6A2F2F` | **9,59:1 (AAA)** | vs vinho `#4B2D2B`: **3,07:1** · vs creme `#FFF8E1`: **3,77:1** | Azul-acinzentado; leitura nítida atrás da borda dourada tanto no creme quanto no vinho. |
| `cias` | `CIAs` | `CIAs`, `CIAs · Louvor`, `CIAs · Morte Ressurreição e Salvação` | **`#CD0203`** | `#FFF8E1` / `#6A2F2F` | **9,59:1 (AAA)** | vs creme `#FFF8E1`: **5,48:1 (AA)** · vs `#FFFFFF`: **5,82:1 (AA)** · vs vinho `#4B2D2B`: **2,11:1** | **Vermelho vivo** (específico do `coldigui`); sobre o fundo vinho (`#4B2D2B`/`#6A3B39`), a borda dourada `#D4AF37` + camada bege impedem que o vermelho se misture ao fundo escuro. Em micro-badge sólido compacto, usar texto `#FFFFFF` (**5,82:1 AA**). |
| `avulsos` | `Avulsos` | `Avulsos`, `Avulsos · GLTM`, `Avulsos · Silmar Correia` | `#EBEBEB` | `#FFF8E1` / `#6A2F2F` | **9,59:1 (AAA)** | vs vinho `#4B2D2B`: **10,30:1 (AAA)** · vs creme `#FFF8E1`: **1,12:1** | Cinza muito claro; como o contraste contra `#FFF8E1`/`#FFFDF5` é **1,12:1**, a camada traseira `#EBEBEB` **exige um micro-contorno externo neutro sutil** (`#6A2F2F` a `0.22` de opacidade ou `#BDBDBD`) quando renderizada sobre superfícies creme (`ColdigomMetaBlock`, `RelatedPraisesBar`, `CatalogFiltersSheet`). |
| `neutral` | Qualquer outra tag | `Cultos Especiais · Casamento`, `Sugestões · Senhoras`, `Diversos`, `Diversos · weider` | Sem camada colorida | Estilo neutro atual do respectivo contexto | **≥ 7,5:1 (AAA)** | N/A | Preserva exatamente o visual neutro atual da *Coletânea Digital* sem poluição visual. |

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
- **Múltiplas tags no mesmo louvor (`ColdigomMetaBlock`)**: cada tag em `meta.tagNames` é avaliada e renderizada de forma independente. Por exemplo, `['CIAs · Louvor', 'Coletânea 2018 - 4ª Ed. · Crianças e Adolescentes']` exibe uma pílula com camada traseira `#CD0203` e outra com camada traseira `#9AB86E` lado a lado.
- **Rótulos concatenados de versão (`clusterMemberLabel`)**: em [cluster_member_label.dart](../lib/features/catalog/domain/usecases/cluster_member_label.dart), quando um membro de cluster possui múltiplas tags distintas das demais versões, a função pode concatená-las com `' · '` (`distinct.join(' · ')`). Como o primeiro segmento corresponde à primeira tag (ordenada alfabeticamente) ou à tag pai principal do membro, o resolver aplica a regra padrão sobre o segmento inicial — e, quando `RelatedPraisesBar` ou `ChipGroupLabel` exibirem apenas o diferencial, o tom continua refletindo fielmente a tag pai do primeiro segmento, ou o componente pode receber a tag original de origem como `toneSource` opcional para evitar ambiguidades.
- **Modo Ocultar (`excluded == true`) nos filtros**: em [filters_panel.dart](../lib/features/catalog/presentation/widgets/filters_panel.dart) e [filter_tags_section.dart](../lib/features/catalog/presentation/widgets/filter_tags_section.dart), o estado de exclusão (*Ocultar*, fundo `#525252`, ícone `Icons.visibility_off_outlined`) tem prioridade visual sobre a cor da tag pai para não confundir exclusão com inclusão.

---

## 5. Experiência do Usuário (UX) e Diretrizes Visuais (*Coletânea Digital*)

### Anatomia definitiva — Opção 2: Cartão Empilhado (Placa Traseira Deslocada)
Aprovada após revisão em mockup comparativo (`Option 2`), cada pílula de tag pai colorida combina três camadas visuais em harmonia com `AppColors`:
1. **Camada traseira deslocada (cor canônica da tag pai)**: segunda pílula sólida (`borderRadius: 999`) posicionada atrás da pílula principal com deslocamento de **`2.5 px` à direita e `3.0 px` para baixo** no modo padrão (`2.0 px × 2.0 px` no modo compacto de cards/barra), evocando uma ficha colorida atrás da etiqueta dourada.
2. **Borda intermediária dourada fina**: `AppColors.gold` (`#D4AF37`), espessura `1.25 px` no modo padrão (`1.0 px` no modo compacto), conectando a pílula ao vocabulário litúrgico dos cards e botões do app.
3. **Miolo bege legível**: fundo `AppColors.card` (`#FFF8E1`), texto `AppColors.title` (`#6A2F2F`, contraste **9,59:1 AAA**) em `AppTypography.label` (`fontWeight: w600`/`w700`) e micro-sombra sutil (`0 1px 1.5px rgba(0, 0, 0, 0.14)`).

### Regras de recorte, espaçamento e superfície
- **Respiro externo da placa traseira**: reservar `3 px` à direita e abaixo da pílula frontal no modo padrão (`2 px` no compacto) para que a placa deslocada não colida com chips vizinhos em `Wrap` nem seja cortada por `clipBehavior`.
- **Micro-contorno automático por superfície**:
  - **`Avulsos` (`#EBEBEB`) sobre fundo creme (`#FFF8E1` / `#FFFDF5`)**: a placa traseira recebe borda externa sutil de `1 px` em `AppColors.title.withValues(alpha: 0.24)` para não se fundir ao fundo claro (contraste base `1,12:1`).
  - **`PES` (`#0F1523`) sobre fundo vinho escuro (`#4B2D2B` / `#6A3B39`)**: a placa traseira recebe borda externa sutil de `1 px` em `AppColors.card.withValues(alpha: 0.25)` para destacar o azul-noite sobre o vinho escuro (contraste base `1,48:1`–`1,99:1`).

### Regras de responsividade, truncamento e acessibilidade
- **Anti-corte**: textos longos usam `maxLines: 1`, `overflow: TextOverflow.ellipsis` e `Tooltip(message: fullTag)` para leitura integral em toque longo ou hover. Em `ChipGroupLabel`, preserva-se o cálculo dinâmico `ChipGroupLabel.maxTextWidthFor(rowWidth)` (`clamp(0.4 × W, 64, 128)`).
- **Acessibilidade (WCAG 1.4.1)**: a informação nunca depende exclusivamente de cor — o rótulo textual integral (ou abreviado com tooltip no caso de barra compacta) permanece sempre visível, preservando semântica (`Semantics`) e áreas de toque mínimas nos filtros.

---

## 6. Arquitetura Técnica Proposta (Flutter / Riverpod)

Solução integralmente na camada de apresentação e domínio de catálogo no Flutter, **sem alterações** em Isar, `workers/plpcg-catalog/` ou API remota do Coldigom:

- **`lib/features/catalog/domain/utils/praise_tag_tone.dart`** *(novo módulo Dart puro)*:
  - Define `enum PraiseTagTone { coletanea4, pes, coletanea5, cias, avulsos, neutral }`.
  - Exporta `String extractPraiseParentTag(String tag)` e `PraiseTagTone resolvePraiseTagTone(String tag)`.
  - Reutiliza `catalogTagHierarchySeparator` de [catalog_tag_hierarchy.dart](../lib/features/catalog/domain/utils/catalog_tag_hierarchy.dart).
- **`lib/core/theme/color_extensions.dart`**:
  - Adiciona a classe/mapa de tokens `PraiseTagColors` (ou constantes em `AppColors`) com as 5 cores canônicas (`0xFF9AB86E`, `0xFF0F1523`, `0xFF61839E`, `0xFFCD0203`, `0xFFEBEBEB`) e os micro-contornos auxiliares de contraste (`avulsos` em superfície creme e `pes` em superfície vinho escuro).
- **`lib/features/catalog/presentation/widgets/praise_tag_pill.dart`** *(novo widget reutilizável)*:
  - Parâmetros previstos: `label`, `toneSource` (opcional, padrão `label`), `compact` (para `ChipGroupLabel` / barra), `onCreamBackground` (booleano indicando fundo creme `#FFF8E1`/`#FFFDF5` vs vinho escuro `#4B2D2B`/`#6A3B39`, selecionando automaticamente os micro-contornos de `avulsos` e `pes`), `selected`, `excluded`, `onTap`, `onRemove`, `tooltip`.
  - Implementa a geometria definitiva da **Opção 2 (Cartão Empilhado)** usando `Stack` com `Positioned.fill` + `Transform.translate(offset: Offset(dx, dy))` (`2.5 × 3.0 px` padrão; `2.0 × 2.0 px` compacto) para a placa traseira sólida atrás da pílula frontal bege/dourada, reservando o respiro externo correspondente (`EdgeInsets.only(right: dx, bottom: dy)`).
- **Pontos de integração nas telas existentes**:
  - [coldigom_meta_block.dart](../lib/features/catalog/presentation/widgets/coldigom_meta_block.dart): substitui o `Container` inline em `tagNames` por `PraiseTagPill` (modo padrão sobre fundo creme `#FFFDF5`).
  - [chip_group_label.dart](../lib/features/carousel/presentation/widgets/chip_parts/chip_group_label.dart): aplica `PraiseTagPill` (modo compacto sobre fundo vinho `#6A3B39`), respeitando `textWidthLimit`.
  - [related_praises_bar.dart](../lib/features/catalog/presentation/widgets/related_praises_bar.dart): aplica o tom da tag pai nos chips de versão relacionada (mantendo destaque claro de `isSelected` e respeitando o gesto horizontal).
  - [carousel_swap_material_button.dart](../lib/features/carousel/presentation/widgets/carousel_swap_material_button.dart): aplica o tom em `_CarouselVersionTagChip` (barra larga) e, na badge compacta sobreposta (`!showLabel`), colore a badge com a cor canônica e texto de alto contraste (`#FFFFFF` para `pes`/`cias`, `#140B08` para `coletanea4`/`coletanea5`/`avulsos`).
  - [filter_tags_section.dart](../lib/features/catalog/presentation/widgets/filter_tags_section.dart): adiciona indicador visual / pílula da tag pai nas linhas de `FilterTagsOverviewSection` e nos chips de `FilterTagDrillDownView` (quando `excluded == false`).
  - [catalog_filters_sheet.dart](../lib/features/catalog/presentation/widgets/catalog_filters_sheet.dart): aplica indicador/pílula nos resultados de tags da busca universal (respeitando `excluded`).
  - [filters_panel.dart](../lib/features/catalog/presentation/widgets/filters_panel.dart): aplica a camada traseira colorida nas pílulas ativas de tag (`excluded == false`), mantendo `#525252` intacto quando `excluded == true`.

---

## 7. Requisitos Funcionais (RF) e Não Funcionais (RNF)

- **RF01**: Colorir exclusivamente as etiquetas pertencentes às 5 tags pai especificadas utilizando os códigos hex exatos: `Coletânea 4ª Ed.` (`#9AB86E`), `PES` (`#0F1523`), `Coletânea 5ª Ed.` (`#61839E`), `CIAs` (`#CD0203`) e `Avulsos` (`#EBEBEB`).
- **RF02**: Aplicar o tom da tag pai à placa traseira inteira da pílula tanto para tags pai isoladas quanto para tags hierárquicas `<Tag Pai> · <Subtag>`.
- **RF03**: Manter todas as demais tags (`Cultos Especiais`, `Sugestões`, `Diversos`, tags desconhecidas) no estilo neutro padrão.
- **RF04**: Normalizar comparações (Unicode NFC/NFD, caixa, acentos, pontuação decorativa e espaços) sem falsos positivos por substring ou por `"Coletânea"` sem número de edição.
- **RF05**: Aplicar a identidade visual padronizada da **Opção 2 — Cartão Empilhado** (fundo bege `#FFF8E1`, texto vinho `#6A2F2F`, borda dourada `#D4AF37`, placa traseira deslocada na cor canônica) em `ColdigomMetaBlock`, `ChipGroupLabel`, `RelatedPraisesBar`, `CarouselSwapMaterialButton`, `FilterTagsSection`, `CatalogFiltersSheet` e `FiltersPanel`.
- **RF06**: Preservar a prioridade visual do estado de exclusão (*Ocultar* / `excluded == true`) nos filtros ativos e no modal de filtros.
- **RF07**: Manter inalterados os leitores de materiais, cards soltos fora de cluster, schema Isar, worker Cloudflare e API do Coldigom.
- **RNF01 (Acessibilidade / WCAG AA+)**: Garantir contraste tipográfico ≥ 4,5:1 em todas as pílulas (atingindo **9,59:1 AAA** no miolo `#FFF8E1` / `#6A2F2F`) e incluir micro-contorno neutro em `Avulsos` (`#EBEBEB`) sobre superfícies creme e micro-contorno claro em `PES` (`#0F1523`) sobre superfícies vinho escuro.
- **RNF02 (Identidade Visual)**: Seguir integralmente a paleta *Coletânea Digital* ([color_extensions.dart](../lib/core/theme/color_extensions.dart)).
- **RNF03 (Desempenho)**: Resolução pura `O(1)` em memória síncrona (sem allocations pesadas em `build` de listas longas).
- **RNF04 (Offline-first e Zero Regressão de Dados)**: Funcionar igualmente com catálogo offline cacheado no Isar e resultados remotos.
- **RNF05 (Responsividade e Anti-Corte)**: Zero overflow horizontal em mobile estreito (`< 360px`), tablet e desktop, preservando truncamento por elipse e tooltips.

---

## 8. Critérios de Aceite e Estratégia de Verificação

### Testes automatizados
1. **Testes unitários (`test/unit/features/catalog/domain/utils/praise_tag_tone_test.dart`)**:
   - Casos positivos para as 5 tags pai isoladas e com subtag (`·`): `Coletânea 2018 - 4ª Ed. · Dedicação`, `Coletânea 2027 - 5ª Ed. · Corinhos`, `PES`, `PES · tef26`, `PES · 9.2026`, `CIAs`, `CIAs · Louvor`, `Avulsos`, `Avulsos · GLTM`.
   - Variações de caixa, acentuação e Unicode NFD/NFC (`"coletanea 4 edicao"`, `"Coleta\u{0302}nea 5ª Edição"`, `"cias · clamor"`).
   - Casos negativos/neutros obrigatórios: `"Cultos Especiais · Casamento"`, `"Sugestões · Senhoras"`, `"Diversos"`, `"Diversos · weider"`, `"Coletânea"`, `"Coletânea 3ª Ed."`, `"Pesquisa"`, `"Notícias"`, `"Avulso"`, `""`.
2. **Testes de widget**:
   - Novo `test/widget/features/catalog/praise_tag_pill_test.dart` validando a geometria deslocada da Opção 2 (placa traseira + pílula frontal bege/dourada), as 5 cores canônicas (incluindo `PES = #0F1523` e `CIAs = #CD0203`), variante neutra, micro-contorno de `Avulsos` no creme e de `PES` no vinho, e truncamento de tag longa sem overflow.
   - Atualização/ampliação de [coldigom_meta_block_test.dart](../test/widget/features/catalog/coldigom_meta_block_test.dart), [filters_panel_test.dart](../test/widget/features/catalog/filters_panel_test.dart), [catalog_filters_sheet_test.dart](../test/widget/features/catalog/catalog_filters_sheet_test.dart) e testes dos chips de carrossel/amendoim.

### Validação visual e de regressão
- Conferir em app Web/Mobile:
  - `MaterialSheet` e `PraiseScreen` (fundo creme `#FFFDF5`) com múltiplas tags coloridas e neutras no mesmo louvor;
  - Cards agrupados em amendoim (`LouvorClusterCard` sobre `#6A3B39`) e barra do carrossel (`CarouselNavigatorBar`);
  - `CatalogFiltersSheet` (visão geral das coleções, drill-down de subtags, busca universal e alternância *Incluir* ↔ *Ocultar*) e pílulas ativas em `FiltersPanel` sobre `#4B2D2B`;
  - Verificar zero regressão nos leitores (`PdfReader`, `ChordsReader`, `ScoreReader`, `GestureReader`, `LyricsReader`) e `flutter analyze` / suíte de testes sem falhas.
