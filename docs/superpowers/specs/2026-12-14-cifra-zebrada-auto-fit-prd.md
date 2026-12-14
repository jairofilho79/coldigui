# PRD — Cifra zebrada + letra auto-expandida até a largura da coluna + paginação por página/coluna

**Data:** 2026-12-14 (rev. 2 — decisões 7.1–7.4 fechadas pelo Jairo + modo de paginação incluído)
**Branch/worktree:** `feature/cifra-zebrada-auto-fit` em `coldigui.worktrees/cifra-zebrada-auto-fit` (a partir de `origin/main` @ `c2ebc4f5`)
**Escopo:** leitor de cifras (`/cifra`, ChordPro) do ColDigUI — Flutter (incl. web Flutter). A infra de paginação nasce genérica em `reader_shared`, mas nesta entrega só o leitor de cifras ganha o modo "por coluna" e o switch do Aa; Letras e Gestos seguem como hoje.
**Status:** PRD revisado para aprovação — nenhuma implementação ainda.

---

## 1. O que foi pedido (entendimento)

1. **Zebra:** cada linha de letra + acorde (a unidade visual "acorde em cima, letra embaixo") recebe faixa de fundo alternada, para facilitar seguir a linha durante a leitura/tocada.
2. **Auto-expandir a letra:** aumentar automaticamente o tamanho da letra até o limite em que a maior frase ainda cabe sem quebrar em 2 linhas — contando separadamente linha de acorde e linha de letra, isso seria 4 linhas visuais; a exigência é a frase inteira caber em 1 par acorde+letra.
3. **Respeitar as colunas:** o limite do item 2 é a largura útil da coluna escolhida pelo usuário (1–4 colunas efetivas), não a largura da tela.
4. **Switch no popover "Aa":** a auto-expansão tem liga/desliga dentro do menu "Aa" (aparência) do leitor de cifras, **ligada por padrão**.
5. **Modo de avanço configurável: por página ou por coluna.** Por página (atual): a página inteira muda. Por coluna: avança uma coluna — a coluna nova entra pela direita e a mais à esquerda sai. Toda troca (no modo que for) é animada com **slide horizontal**, o mesmo tipo de transição do swipe do leitor de PDF.

## 2. Estado atual do código (levantado em 2026-12-14)

| Peça | Estado |
|---|---|
| Zebra | **Infraestrutura já existe e está desligada por cor.** `_ChordLyricRow` (`chordpro_view.dart:599-602`) já pinta `palette.stripe` + `chordStripeKey(lyricIndex)` nas linhas ímpares, com testes em `chordpro_view_test.dart:179-192`. Mas `stripe: Colors.transparent` nos dois modos (`chord_reader_theme.dart:58,70`, comentário "transparente no design PDF"). A zebra de hoje é invisível. |
| Tamanho da letra | `ChordReaderFontSize`: faixa 12–28, passo 2, inicial 16, persistido (`chordReaderFontSize`). É um tamanho único global para toda a música. Não existe teto dinâmico. |
| Colunas | `ReaderLayoutSettings`: preferência 1–4 (padrão 2), efetiva limitada pelo viewport (`effectiveColumnsFor`). Modo paginado quando efetivo ≥2 ou 1 coluna paginada; senão scroll (`chord_reader_screen.dart`). |
| Largura útil da coluna | Paginado: `colW` calculado em `_buildPaginatedBody` (largura − padding − gaps, mín. 80) e já passado a `buildChordPaginatedBlocks`. Scroll 1-col: `constraints.maxWidth − 2×horizontalPad` (pad 16, ou centralizado em 660px acima de 700px de largura). |
| Modelo de largura de linha | Já existe medição real por célula em `_measureLyricLineHeight`: largura da célula = `max(chordW, lyricW) + rightSpacing`, com espaços finais literais e espaçamento de acorde suspenso — o mesmo modelo de `_ChordCellView`. Auto-fit deve reutilizar esse modelo, não inventar outro. |
| Popover "Aa" | `ReaderLayoutScaffold._buildAppearance()` é **compartilhada** entre Cifras, Letras e Gestos: mostra "a − / A +" e o tema claro/escuro. Não há hoje nenhum switch. |
| Popover de colunas | `_buildColumns()` no mesmo scaffold compartilhado: chips 1-col-scroll, 1-col-paginado, 2–4 colunas. É onde mora o novo toggle página/coluna. |
| Paginação atual | `paginateBlocksIntoColumns` produz `List<PaginatedPage>` (cada página = N colunas). `ChordReaderScreen` guarda `_currentPage/_totalPages`; troca de página é **instantânea** (`setState` + filho novo no `ReaderPaginatedCanvas`, que já tem swipe/toque-nas-bordas/teclado com as políticas do PDF — só falta a animação). |
| Animação do PDF | O leitor de PDF não usa `PageView`: usa o `pdfrx` com slot horizontal por página (`pdf_horizontal_page_layout.dart`) e salto de página animado por interpolação de matriz (`pdf_page_jump_policy.dart`). O efeito percebido é o slide horizontal página→página. No `ReaderPaginatedCanvas` esse slide precisa ser construído com widgets (não há `pdfrx` aqui). |
| Cache de paginação | `_paginationCacheKey` inclui `fontSize, colW, columns, textScaler, semitones, palette`. Se o tamanho efetivo entrar na chave, invalidação vem de graça. |

## 3. Requisitos funcionais

### 3.1 Faixa zebrada

- **RF-Z1.** Linhas de letra alternam faixa visível: pares ímpares pintados, pares parados transparentes. A faixa cobre o par inteiro (linha de acordes + linha de letra no mesmo `Container`, sem respiro entre elas) e toda a largura útil da coluna.
- **RF-Z2.** Cor definida por modo na paleta (hoje transparente): sugestão — claro `#F1F3F5` e escuro sobre `#191414` (ex.: `#26201E`). Perceptível sem parecer seleção de texto nem competir com a barra do acorde colado (`palette.bar`) ou com a cor do acorde.
- **RF-Z3.** Contagem da alternância = ordem das linhas líricas da música (`lyricIndex` atual, que inclui linhas só-de-acorde, RF-Z5). Linhas de comentário/seção ("Coro"), `Instrumentos:` mesclado e gaps de estrofe **não** recebem faixa nem contam. **Paridade contínua pela música inteira** — não reinicia por estrofe, seção, página ou coluna (decisão 7.3).
- **RF-Z4.** Se uma frase quebrar visualmente (Wrap entre células), **todos** os sub-rows herdam a mesma faixa — a zebra é por frase lógica, nunca alterna dentro da frase. (Decorre do `Container` por descriptor; só precisa de teste.)
- **RF-Z5.** Linha só-de-acordes conta na alternância e recebe faixa quando ímpar (decisão 7.4, comportamento atual).
- **RF-Z6.** Modo paginado multi-coluna: a alternância continua pela ordem da música ao virar de coluna/página/janela. No caminho legado `ChordProView(columns: 2)` (scroll 2 colunas, hoje só preview/testes), os descriptors esquerdo/direito são montados separados e o `lyricIndex` reinicia — corrigir passando offset de paridade, ou declarar fora de escopo explicitamente no PR.

### 3.2 Auto-expandir até a largura da coluna ("auto-fit")

Conceitos:

- `base` = tamanho escolhido manualmente no Aa (persistido hoje, 12–28, passo 2).
- `valorAutoFit` = tamanho absoluto em que a maior frase encaixa exatamente na largura útil da coluna. Como as larguras escalam ~linearmente com o tamanho, ele é (quase) independente do `base` — constantes como a barra de 1,6px e o respiro mínimo do acorde suspenso causam desvio pequeno, absorvido medindo-se de fato.
- `efetivo` = tamanho realmente renderizado.

- **RF-A1. Tamanho único por música.** Não é por linha: mede-se a frase mais larga da música inteira e dimensiona-se **a letra toda** por ela. Frases curtas ganham respiro junto.
- **RF-A2. Algoritmo.**
  1. Medir, num tamanho de referência (o `base` vigente), a largura natural de cada linha lírica usando exatamente o modelo de células atual: `Σ max(chordW, lyricW) + rightSpacing` por célula (espaços literais, suspensos com `_computeSuspendedSpacing`, acordes já transpostos com `resolveChord`/`TransposeLabelMemo`, `textScaler` do sistema aplicado).
  2. `valorAutoFit = ref × (larguraÚtilColuna / maiorLarguraDeLinha)`, onde `larguraÚtilColuna` = largura da coluna − padding horizontal da linha (2px de cada lado hoje; `availW = colW − 4` no paginado).
  3. **Auto ligado:** `efetivo = max(valorAutoFit, 12)` — pode ficar **abaixo** do `base` (decisão 7.1: com muitas colunas em tela pequena, a maior frase só cabe encolhendo; abaixo de 12, piso de legibilidade atual do app, mantém 12 e a frase quebra como hoje) e pode passar de 28 **sem teto** (decisão 7.2: em 1 coluna larga o tamanho sobe até encaixar; o custo é mais scroll no modo scroll e mais páginas no paginado — aceito pelo usuário).
  4. **Auto desligado:** `efetivo = base`, comportamento atual.
- **RF-A3. Colunas respeitadas.** A largura de entrada é a da coluna **efetiva**: paginado usa o `colW` já calculado; scroll 1-col usa `maxWidth − 2×horizontalPad`; scroll legado 2-col usa `(largura − gap)/2` (a menor das duas). Trocar 1→2→3→4 colunas, girar a tela ou redimensionar recalcula o `valorAutoFit`. Em 4 colunas numa tela pequena ele cairá abaixo do `base` (RF-A2.3) — comportamento esperado pela decisão 7.1, não bug.
- **RF-A4. Transposição entra na conta.** Mudar o tom pode mudar a largura dos rótulos (`F#`→`Eb`, `Dsus4`→`E`…); o fit é recalculado com os rótulos transpostos vigentes.
- **RF-A5. O que escala junto.** Cabeçalhos de seção, comentários e a linha `Instrumentos:` usam o `efetivo` (consistência visual; no paginado eles já são medidos com o tamanho recebido). O cabeçalho da música (`ChordHeader`: título/tom) **fica fora** e continua no `base`.
- **RF-A6. Onde calcular.** Uma vez por (música, colunas, largura, scaler, semitons, toggle), na camada da tela (`chord_reader_screen`), e o `efetivo` (e o `valorAutoFit`, para o teto dinâmico de RF-S5) são passados a `ChordProView`/`buildChordPaginatedBlocks` — nunca medir linha a linha dentro de cada row. No paginado, incluir o `efetivo` na `_paginationCacheKey`. Extrair a medição de largura de linha para função pura compartilhada entre o fit e `_measureLyricLineHeight`, para os dois nunca divergirem.
- **RF-A7. Casos de borda.** Sem linhas líricas (ou só acordes) → `efetivo = base` (auto não tem o que medir). Zoom de acessibilidade (`textScaler` alto) entra na medição — o fit é calculado já com o scaler.

### 3.3 Switch "Expandir até a largura da coluna" no "Aa" + teto manual dinâmico

- **RF-S1.** No popover "Aa" do **leitor de cifras**, abaixo do controle a−/A+: switch "Expandir letra até a largura da coluna" (PT) com equivalente EN no `.arb`. Ligado → RF-A2.3; desligado → tamanho manual puro.
- **RF-S2. Padrão ligado.** Persistido como bool novo (`chordReaderAutoFit`), default `true` quando ausente. Mesmo datasource do leitor de cifras, seguindo o padrão de `chordReaderFontSize`/`chordReaderMode`.
- **RF-S3. Só em Cifras.** O popover "Aa" é compartilhado (`ReaderLayoutScaffold`), então o switch entra por parâmetro opcional (config) que só o `ChordReaderScreen` fornece; Letras e Gestos não mostram o switch e não mudam.
- **RF-S4. O número exibido não mente.** Com auto ligado, o popover mostra o `efetivo` (ex.: "24 pt") com indicação do auto (ex.: subtítulo "auto · maior frase na coluna"); com auto desligado, mostra o `base`. Consequência assumida: com auto ligado, a−/A+ mudam o `base` persistido mas **não** o renderizado (o `valorAutoFit` independe dele) — exceto quando o fit bate no piso 12. Isso é coerente com a decisão 7.1 (o auto-fit manda nos dois sentidos) e deve ficar evidente na UI, não silencioso.
- **RF-S5. Teto manual dinâmico (decisão 7.2).** O máximo dos botões a−/A+ deixa de ser fixo em 28: `maxManual = max(28, valorAutoFit)` no contexto vigente (música × colunas × largura × tom). Com auto desligado numa tela larga de 1 coluna, o usuário pode subir manualmente até o fit (ex.: 44) — o "A +" desabilita só ao atingir `maxManual`. O `base` já persistido acima do `maxManual` de outro contexto **não** é truncado silenciosamente: renderiza como está com auto desligado, e "A +" fica desabilitado até o contexto mudar. `ChordReaderFontSize.canIncrease` passa a receber o teto dinâmico.

### 3.4 Modo de avanço paginado: por página × por coluna, com slide

- **RF-P1. Configuração.** Novo modo persistido `ReaderLayoutSettings.paginationMode ∈ {page, column}`, **padrão `page`** (comportamento atual, ninguém é surpreendido). Toggle visível no popover de colunas ("Por página" / "Por coluna"), apenas quando há paginação com ≥2 colunas efetivas; com 1 coluna efetiva ou no scroll, a opção some (página e coluna coincidem). Persistência no mesmo datasource das colunas.
- **RF-P2. Semântica.**
  - *Por página:* unidade de avanço = página inteira (N colunas). Comportamento atual.
  - *Por coluna:* unidade = janela deslizante de N colunas sobre a sequência achatada de colunas. Avançar = somar 1 à coluna inicial: a coluna mais à esquerda sai, a próxima coluna entra pela direita, as demais **deslizam** uma posição para a esquerda. Retroceder espelha. Janelas possíveis: `totalColunas − N + 1`.
  - O achatamento reutiliza as colunas já produzidas por `paginateBlocksIntoColumns` (mesma distribuição, mesmas alturas — inclusive a 1ª página, cuja altura útil é menor por causa do `ChordHeader`); o modo coluna só reagrupa a exibição. **Alternar o modo não invalida o cache de blocos** nem recalcula o auto-fit (a largura da coluna não muda).
- **RF-P3. Slide em toda troca.** Avançar/retroceder (swipe, toque nas bordas, setas/pedaleira, cápsula do dock, ir-para) anima com slide horizontal na direção do movimento (próximo → conteúdo desliza para a esquerda, novo entra pela direita; anterior → inverso), no espírito do swipe do PDF:
  - *Por página:* desliza a largura inteira da área paginada.
  - *Por coluna:* desliza **uma coluna** (largura da coluna + gap): durante a animação renderiza-se a janela estendida (N+1 colunas, com a que sai ou entra na borda) e transpõe-se o conjunto de 0 → ∓1 passo, confirmando a nova janela ao fim.
  - Duração ~250–300ms, curva ease-in-out; respeitar `MediaQuery.disableAnimations` (troca instantânea). Cabeçalho, dock e indicador ficam fixos — só a área das colunas desliza.
  - Saltos >1 unidade (ir-para, Home/End): um único slide na direção do sinal, sem varrer unidade por unidade.
  - Toques repetidos durante a animação (pedaleira é rápida): a nova unidade-alvo soma sobre a **alvo** atual e a animação é redirecionada para ela, sem fila de passos atrasados.
- **RF-P4. Navegação existente, unidade nova.** Swipe (políticas `PdfPageSwipePolicy` já usadas pelo `ReaderPaginatedCanvas`), toque nas bordas, teclado/pedaleira (`handleReaderPaginatedKeyEvent`) e a cápsula `atual/total` do dock passam a operar sobre a **unidade** vigente (página no modo página; janela no modo coluna): cada gesto anda exatamente 1 unidade. O canvas hoje recebe `currentPage/totalPages` — a generalização é o pai passar unidade/total de unidades; as políticas de gesto não mudam. O diálogo ir-para-página lista unidades no modo coluna.
- **RF-P5. Indicador.** Modo página: como hoje ("2/5" páginas; cabeçalho com indicador a partir da página 2). Modo coluna: a janela 1 é a página 1 (cabeçalho completo); das demais em diante o cabeçalho mostra o indicador da unidade ("3/12"). A zebra (RF-Z3) continua contínua através das janelas.
- **RF-P6. Preservação de posição ao trocar de modo.** Lembrar a primeira coluna visível: página p → coluna inicial `p × N`; janela s → página `s ~/ N`. Trocar o modo no meio do louvor não perde o lugar (granularidade de coluna).
- **RF-P7. Interação com 1 coluna paginada:** modos coincidem; o toggle não aparece (RF-P1) e o slide é de página inteira, como no PDF.
- **RF-P8. Onde mora.** A janela deslizante e o slide são componentes do `reader_shared` (canvas/paginator), desenhados para Letras/Gestos poderem ligar depois; nesta entrega só o `ChordReaderScreen` os ativa. O estado `_currentPage` da tela de cifras vira "unidade atual" internamente.

## 4. Arquivos prováveis

- `lib/features/chords/presentation/theme/chord_reader_theme.dart` — cores reais de `stripe` (claro/escuro).
- `lib/features/chords/presentation/widgets/chordpro_view.dart` — extrair medição pura de largura de linha; paridade no caminho `columns: 2`; zebra já está no `Container`.
- `lib/features/chords/presentation/pages/chord_reader_screen.dart` — calcular `valorAutoFit`/`efetivo` (scroll e paginado), teto dinâmico, chave de cache; unidade atual × modo (página/janela), preservação de posição; fornecer switch do Aa e toggle de modo ao scaffold.
- `lib/features/reader_shared/domain/entities/reader_layout_settings.dart` + `data/datasources/reader_layout_preferences_datasource.dart` + `presentation/providers/reader_layout_preferences_provider.dart` — `paginationMode` persistido.
- `lib/features/reader_shared/presentation/widgets/reader_layout_scaffold.dart` — slot opcional do switch no `_buildAppearance()` e do toggle página/coluna no `_buildColumns()` (null/oculto nos demais leitores).
- `lib/features/reader_shared/presentation/widgets/reader_paginated_canvas.dart` — slide animado (página inteira e passo de uma coluna) sobre a navegação existente.
- `lib/features/reader_shared/presentation/utils/reader_column_paginator.dart` — helper de achatar páginas em sequência de colunas e derivar janelas.
- `lib/features/chords/presentation/providers/chord_reader_mode_provider.dart` + `data/datasources/chord_reader_preferences_datasource.dart` + `lib/core/constants/storage_keys.dart` — provider/persistência do `chordReaderAutoFit` (default `true`).
- `lib/features/chords/domain/entities/chord_reader_font_size.dart` — `canIncrease` com teto dinâmico (piso 12 e passo 2 ficam).
- `lib/l10n/app_pt.arb` / `app_en.arb` (+ gerados) — rótulos do switch, do toggle página/coluna e do ir-para no modo coluna.
- Testes: `test/widget/features/chords/chordpro_view_test.dart`, novo teste unitário do fit, `chord_reader_screen_test.dart`, testes do paginator/janela no `test/` de `reader_shared`.

## 5. Testes e verificação

1. **Unitário (fit puro):** maior frase determina o tamanho; acima de 28 sem teto; **abaixo do base** quando a coluna é estreita (decisão 7.1), respeitando o piso 12; toggle off = base; sem linhas líricas = base; acorde mais largo que a sílaba conta na largura.
2. **Unitário (janela):** achatar páginas → sequência de colunas; nº de janelas = `totalColunas − N + 1`; modo página = janelas alinhadas de N em N; conversão página↔coluna preserva a primeira coluna visível (RF-P6).
3. **Widget (zebra):** chaves `chordStripeKey` só nos ímpares; cor ≠ transparente nos dois modos; frase quebrada mantém uma faixa só; comentários/intro sem faixa; paridade contínua ao virar janela.
4. **Widget (Aa):** switch só no leitor de cifras, nasce ligado, persiste (mock prefs); popover mostra o `efetivo` com auto ligado; "A +" desabilita em `max(28, valorAutoFit)` e habilita além de 28 quando o fit do contexto é maior.
5. **Widget (slide):** avançar no modo página e no modo coluna dispara transição na direção certa (próximo/retroceder); `disableAnimations` troca instantâneo; toques durante a animação redirecionam sem fila.
6. **Paginado:** trocar colunas 1→2→4, ligar/desligar o auto e alternar página/coluna repaginam/reagrupam corretamente (alternar modo não invalida o cache de blocos).
7. **Visual:** demo entrypoint temporário (padrão já usado no projeto, porta fresca, arquivo apagado antes do commit) com o louvor #245 da captura, em 390px e em largura de tablet 2 colunas, com prints medidos (PIL): faixa alternada visível, frase mais longa dentro da coluna sem quebra; capturas do slide no meio da animação nos dois modos. Goldens de widget usam fonte Ahem — servem para posição relativa, não para largura absoluta.
8. Gates do repo: `flutter analyze` + suites tocadas verdes; CI verde antes do merge; deploy web e verificação em produção conforme o fluxo padrão do ColDigUI.

## 6. Critérios de aceite

- [ ] Toda linha lírica exibe faixa alternada visível (claro e escuro), cobrindo acorde+letra e a largura da coluna, sem faixa em comentários/gaps; paridade contínua por toda a música.
- [ ] Com o switch ligado (padrão), em 1–4 colunas, nenhuma frase quebra por largura enquanto couber acima do piso 12 — a maior frase encosta no limite da coluna; o tamanho pode passar de 28 e pode ficar abaixo do escolhido no Aa em colunas apertadas.
- [ ] Desligar o switch restaura o tamanho manual exato; o teto manual é `max(28, valorAutoFit)` do contexto.
- [ ] Trocar colunas, girar/redimensionar a tela ou transpor recalcula o fit e repagina sem resíduo do cache.
- [ ] Modo página/coluna alternável no popover de colunas (só com ≥2 colunas paginadas), padrão página; avanço de 1 unidade por gesto em ambos; posição preservada ao alternar o modo.
- [ ] Toda troca paginada desliza horizontalmente na direção do movimento (página inteira ou uma coluna, conforme o modo); sem animação com `disableAnimations`.
- [ ] Letras e Gestos inalterados (sem switch, sem toggle, mesmo comportamento).

## 7. Decisões fechadas (2026-12-14, Jairo)

- **7.1 Encolher abaixo do Aa: sim.** Com auto ligado, colunas demais numa tela pequena fazem o `valorAutoFit` ficar abaixo do `base` — e é assim mesmo que renderiza (piso de legibilidade: 12). Não é cenário raro, é o comportamento esperado do modo coluna-em-tela-pequena.
- **7.2 Sem teto de 28 no auto-fit.** O `efetivo` pode passar de 28 (mais scroll/páginas são consequência aceita). O teto manual do Aa vira dinâmico: `max(28, valorAutoFit)`.
- **7.3 Zebra contínua.** A paridade não reinicia por estrofe/seção/página/coluna.
- **7.4 Linha só-de-acordes conta** na alternância da zebra.
- **7.5 Paginação por página × por coluna** entra nesta entrega (só no leitor de cifras), com slide horizontal em toda troca — padrão `page`, toggle no popover de colunas com ≥2 colunas efetivas.

## 8. Fora de escopo

- Tamanho diferente por linha (o fit é uniforme, ditado pela maior frase).
- Ligar o modo coluna e o switch do Aa em Letras/Gestos (infra fica pronta para isso).
- Qualquer mudança nos arquivos `.chord` (espaços são dado rítmico do PDF — esta feature é só de renderização).
