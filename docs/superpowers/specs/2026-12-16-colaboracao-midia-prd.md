# PRD — Refatoração do sistema de colaboração (áudio, prints anotados e vídeos)

**Data:** 2026-12-16
**Branch/worktree:** `feature/prd-colaboracao-midia` em `coldigui.worktrees/prd-colaboracao-midia`
**Escopo:** ponta-a-ponta — App Flutter `coldigui` (Android, iOS e Web/PWA), API `coldigom-api` (Cloudflare Workers, D1, R2, Queues, Workers AI) e Painel Admin `coldigom/web` (`ContributionsQueuePage`).
**Status:** PRD para revisão e aprovação — nenhuma implementação iniciada.

---

## 1. Contexto, objetivo e decisões fechadas (2026-12-16)

### Problema
Músicos, regentes e equipes de louvor usam o PLPCG / ColDigUI durante cultos e ensaios, momento em que encontram erros de cifras, letras, partituras ou bugs de interface. Hoje o fluxo de colaboração exige:
- Preencher texto obrigatório (`body`), mesmo quando mostrar em vídeo, tirar um print ou falar por 15 segundos resolveria muito mais rápido.
- Sair do app para tirar print ou gravar mídia e depois caçar o arquivo em um seletor genérico (`file_picker`).
- Enviar apenas formatos limitados no backend (`pdf`, `mp3`, `jpg`, `png`, `txt`, `chordpro`), bloqueando gravações de voz nativas/web (`m4a`, `ogg`, `webm`) e vídeos (`mp4`, `mov`, `webm`), além de travar envios do tipo `bug` exclusivamente a imagens.
- Do lado do curador/admin, lidar com anexos em uma caixa simples (`<img>` ou `<iframe>`), sem player de áudio inline, sem streaming `Range` para vídeo e sem transcrição automática das mensagens de voz.

### Objetivo
Transformar o envio de contribuições em uma experiência de atrito mínimo ("estilo WhatsApp") mantendo a arquitetura de segurança (quarentena no R2, sniff + checagem estrutural + Safe Browsing + VirusTotal) e acelerando a triagem do curador com players dedicados e transcrição automática por IA.

### Decisões fechadas (2026-12-16, Jairo)

| ID | Decisão | Resumo |
|---|---|---|
| **D1** | **Escopo ponta-a-ponta** | O PRD cobre App (`coldigui`), API/Pipeline (`coldigom/api`) e Painel Admin (`coldigom/web`). |
| **D2** | **Print automático da tela atual** | Ao abrir "Reportar / Colaborar" a partir de qualquer tela, o app captura a tela anterior automaticamente como anexo opcional e removível em 1 toque. |
| **D3** | **Anotação simples no print** | Editor leve com pincel livre, seta e círculo/destaque sobre o print antes de enviar. |
| **D4** | **Colar print no Web/Desktop** | Suporte a `Ctrl+V` / `Cmd+V` na tela de contribuição no Web/Desktop para anexar imagens da área de transferência. |
| **D5** | **Vídeos da galeria/arquivos** | Envio de vídeos já gravados (`mp4`, `mov`, `webm`) com teto de 32 MiB/arquivo na v1; gravação de vídeo da tela *in-app* fica fora de escopo nesta versão. |
| **D6** | **Gravador de voz in-app** | Estilo WhatsApp (gravar, cronômetro/nível de áudio, ouvir preview, regravar, apagar) em Android, iOS e Web. |
| **D7** | **Texto opcional com mídia/link** | Permitir enviar contribuição sem digitar `body` sempre que houver ao menos 1 áudio, print/imagem, vídeo ou link. |
| **D8** | **Transcrição automática no Admin** | Rodar Cloudflare Workers AI (Whisper) via binding `env.AI` nos áudios limpos, exibir a transcrição na fila do Admin e injetá-la na triagem (`triage.ts`) e no planejador (`planner.ts`). |

---

## 2. Estado atual do código (levantado em 2026-12-16)

| Peça | Estado atual observado |
|---|---|
| `ContributeScreen` (`lib/features/contributions/presentation/pages/contribute_screen.dart`) | Formulário em página rolável com campo de texto livre, checkbox de dados do dispositivo (`DeviceSnapshot`), acesso aos editores extraídos de Letra/Cifra/Gestos quando há alvo, `AttachmentsSection`, `LinksSection` e exigência de login Google (`SignInToContribute`). |
| `ContributionDraft` (`lib/features/contributions/domain/entities/contribution_draft.dart`) & `schema.ts` (`../coldigom/api/src/contributions/schema.ts`) | `body` é obrigatório nos dois lados: `ContributionDraft.isValid` retorna `false` se `body.trim().isEmpty` e `parsePayload` devolve `400 { error: 'body_required' }`. |
| `ContributionDraftLocalDatasource` & `ContributionDraft.toStorageJson()` | Persiste o rascunho em `SharedPreferences`/localStorage, mas descarta silenciosamente anexos `> 1 MB` (`bytes.lengthInBytes <= 1024 * 1024` em base64), perdendo áudios maiores, fotos originais e vídeos. |
| `AttachmentsSection` (`contribution_attachments_section.dart`) & `pick_files.dart` | Botão único `file_picker` (`FileType.custom`) e exibição apenas por `Chip` com o nome do arquivo (sem miniatura, sem player de áudio, sem seletor de galeria visual, sem `Ctrl+V`). |
| `attachment_rules.dart` & `sniff.ts` / `contributions.ts` | Backend (`sniff.ts`) aceita apenas `pdf`, `mp3`, `jpg`, `png`, `txt`, `chordpro`; `contributions.ts` rejeita não-imagens quando `kind === 'bug'`; `attachment_rules.dart` já lista `mscz`, `mxl` e `musicxml` no cliente que ainda não existem em `sniff.ts`. |
| `scan.ts` (`../coldigom/api/src/contributions/scan.ts`) | `structuralAndDedupe` faz `new Uint8Array(await obj.arrayBuffer())`, carregando o arquivo inteiro (até 32 MiB) na RAM do Worker (limite de 128 MB com `max_concurrency = 2`); VirusTotal API v3 padrão tem teto de 32 MB; teto total da requisição é 96 MiB (`MAX_REQUEST_BYTES`). |
| `contributionsAdmin.ts` (`../coldigom/api/src/routes/contributionsAdmin.ts`) | `GET /api/admin/contributions/:id/files/:fileId` serve stream direto de `c.env.ASSETS.get(file.r2_key)` com `CSP: sandbox` e `X-Content-Type-Options: nosniff`, mas **sem suporte a HTTP `Range` (`206 Partial Content`)**. |
| Workers AI (`wrangler.toml`, `triage.ts`, `planner.ts`) | `[ai] binding = "AI"` já está configurado no `wrangler.toml`; `triage.ts` (`@cf/cloudflare/clef-omni`) e `planner.ts` (`@cf/zai-org/glm-5.3-flash`) consomem hoje apenas `title`, `body`, `fields` e `links`. |
| `ContributionsQueuePage.tsx` (`../coldigom/web/src/pages/ContributionsQueuePage.tsx`) | O visualizador (`viewingFile`) só distingue `image/*` (`<img>`) do restante (`<iframe>`), sem player `<audio>` inline, sem `<video>` e sem exibição de transcrição. |
| Banco D1 (`../coldigom/api/migrations/`) | Última migração registrada: `039_contribution_bark_receipt.sql` (próxima migração disponível: `040`). |

---

## 3. Requisitos funcionais — App Flutter (`coldigui`)

### 3.1 Composer multimídia e texto opcional

- **RF-C1. Texto opcional com mídia ou link:** `ContributionDraft.isValid` passa a aceitar `body` vazio sempre que `attachments.isNotEmpty || links.isNotEmpty`. Regras específicas de subtipos estruturados (`wrongMetadata`, `duplicate`) e editores extraídos continuam válidas quando aplicáveis.
- **RF-C2. Título derivado automaticamente sem texto:** quando `body` estiver vazio, `_deriveTitle` / título derivado gera um título descritivo com base nos anexos e no alvo (ex.: *"Mensagem de áudio (0:34)"*, *"Print da tela"*, *"Vídeo (0:18)"*, combinado com nome/número do louvor quando houver `target`).
- **RF-C3. Barra de ações multimídia dedicada:** substituir o botão único genérico de anexo por ações visuais claras e diretas:
  - **Gravar áudio** (in-app)
  - **Print / Foto** (galeria/fotos + atalho para rabiscar o print capturado)
  - **Vídeo** (galeria/arquivos)
  - **Arquivo / Link** (`pdf`, `chordpro`, `txt`, `mp3`, partituras, links Drive/YouTube)
  - Quando houver louvor alvo, manter os chips de acesso rápido aos editores de Letra, Cifra e Gestos.
- **RF-C4. Lista visual rica de anexos:** substituir os `Chip`s simples por cartões de preview específicos por papel do anexo:
  - **Print/Imagem:** miniatura clicável, badge indicando se foi anotado, ações **Rabiscar** e **Remover**.
  - **Áudio:** mini-player inline com play/pause, barra de progresso, duração (`0:34`) e botão **Remover**.
  - **Vídeo:** cartão com ícone/miniatura de vídeo, nome, tamanho legível e duração (quando disponível) + botão **Remover**.
  - **Documento:** cartão compacto com ícone do formato, nome e tamanho + botão **Remover**.
- **RF-C5. Persistência de rascunho compatível com mídia:**
  - Texto, links e metadados continuam em `ContributionDraftLocalDatasource`.
  - No nativo (Android/iOS), anexos binários maiores (áudios, prints, vídeos) são armazenados em diretório temporário do app (`path_provider`) referenciados por caminho no rascunho, removidos ao concluir o envio ou ao limpar o rascunho.
  - No Web, evitar estourar a cota síncrona de `localStorage` com base64 acima de 1 MB (manter anexos grandes em memória / IndexedDB da sessão quando disponível, com aviso discreto se um rascunho restaurado após recarregar a aba não puder reter arquivos grandes).

### 3.2 Print automático, anotação rápida e `Ctrl+V` no Web

- **RF-P1. Captura automática ao abrir Colaborar/Reportar:** envolver a casca principal da navegação com um `RepaintBoundary` dedicado. Ao acionar `openContribute(...)` a partir de qualquer tela (leitores PDF/Cifra/Letra/Gestos, `MaterialSheet`, `PraiseScreen`, `AudioPlayerBottomSheet`, sidebar), capturar a tela atual antes da transição de rota e injetar no rascunho inicial como `screenshot`.
- **RF-P2. Otimização e resiliência da captura:** capturar com `pixelRatio <= 2.0`, redimensionando se necessário para o lado maior ter no máximo `1600 px` e codificar em PNG ou JPEG (qualidade 85) para manter o print leve (~200–600 KB). Se a plataforma ou renderização impedir a captura (ex.: `PlatformView`/WebGL sem suporte), falhar silenciosamente e abrir o formulário normalmente sem travar o fluxo.
- **RF-P3. Transparência e privacidade:** o print automático **nunca** é enviado oculto. Ele aparece no topo da área de anexos com o rótulo *"Print automático desta tela"* e botões imediatos **Rabiscar** e **Remover** em 1 toque. Não capturar automaticamente ao abrir a partir de telas de autenticação/login.
- **RF-P4. Editor rápido de anotação (`ScreenshotAnnotator`):** abrir em modal/tela cheia sobre o print com ferramentas enxutas:
  - **Pincel livre**
  - **Seta** (arrastar da origem até o ponto de interesse)
  - **Círculo / destaque**
  - **2 cores de alto contraste:** vermelho (`#E53935`) e dourado (`#D4AF37`)
  - **Desfazer**, **Limpar** e **Concluir** (achata as anotações sobre a imagem original e atualiza o papel do anexo para `annotated_screenshot`).
- **RF-P5. Colar imagem no Web/Desktop (`Ctrl+V` / `Cmd+V`):** registrar listener de evento `paste` (`package:web`) enquanto `ContributeScreen` estiver montada. Ao detectar `image/png`, `image/jpeg` ou `image/webp` na área de transferência, validar limites, adicionar como anexo (`screenshot`) e exibir feedback rápido (*"Print colado"*).
- **RF-P6. Seletor amigável de galeria no mobile:** usar seletor de mídia/galeria (`image_picker` ou `file_picker` `FileType.media`) para fotos e vídeos no celular, mantendo `file_picker` para documentos (`pdf`, `chordpro`, `txt`, `mscz`, `mxl`, `musicxml`).

### 3.3 Mensagens de áudio no app

- **RF-A1. Gravador embutido estilo WhatsApp:** fluxo acessível **tocar para gravar / tocar para parar** (mesma ergonomia no touch, mouse e teclado), exibindo cronômetro ao vivo (`0:00`), indicador visual de nível de áudio/onda e botões **Cancelar** e **Concluir**.
- **RF-A2. Permissão sob demanda:** solicitar permissão de microfone apenas quando o usuário tocar em **Gravar áudio**. Em caso de recusa (`NotAllowedError` no Web, recusa no iOS/Android), exibir instrução clara de como liberar o microfone sem fechar o rascunho.
- **RF-A3. Codecs por plataforma:**
  - Android e iOS: AAC em container M4A (`audio/mp4`, mono, ~48–64 kbps).
  - Web: `MediaRecorder` em `audio/webm;codecs=opus` (Chrome/Edge/Firefox) com fallback automático para `audio/mp4` (Safari).
- **RF-A4. Teto de duração:** limite máximo de **3 minutos** por mensagem de áudio (aviso visual nos últimos 15 s e encerramento automático limpo aos `3:00`, mantendo cada gravação em ~1–2 MB). É permitido gravar múltiplos áudios respeitando o teto total de 5 anexos.
- **RF-A5. Preview antes de enviar:** todo áudio gravado vira um cartão com player inline (play/pause, barra de progresso, duração e opção de remover/regravar).
- **RF-A6. Coordenação com o player de louvores:** ao iniciar uma gravação ou reproduzir o preview de um áudio de feedback, pausar automaticamente qualquer reprodução ativa no player de áudio do app.

### 3.4 Envio de vídeos

- **RF-V1. Formatos aceitos:** seleção da galeria/arquivos aceitando `mp4`, `mov` e `webm`.
- **RF-V2. Validação antecipada antes de ler bytes:** checar tamanho antes de carregar o arquivo na RAM. Manter o teto de **32 MiB por arquivo** e **96 MiB por envio**. Quando ultrapassar 32 MiB, exibir mensagem objetiva orientando enviar um trecho mais curto ou colar o link do Google Drive.
- **RF-V3. Cartão de preview:** exibir nome, tamanho formatado, duração (quando disponível) e ação de remover.
- **RF-V4. Progresso de upload e resiliência:** barra de progresso contínua (`LinearProgressIndicator` com percentual e MB enviados/totais via `onSendProgress`), `sendTimeout` compatível com redes móveis (5 min) e preservação integral do formulário em caso de falha de conexão.

### 3.5 Histórico do usuário (`MyContributionsScreen` e `ContributionDetailScreen`)

- **RF-H1. Resumo visual de mídias:** exibir ícones e contadores dos anexos nos cards de "Minhas contribuições" e no detalhe (ex.: áudio com duração, print, vídeo, arquivo).
- **RF-H2. Exibição quando enviado sem texto:** quando `body` estiver vazio, exibir resumo amigável gerado a partir das mídias enviadas (ex.: *"Enviada com 1 mensagem de áudio e 1 print"*), sem deixar blocos em branco.

---

## 4. Requisitos funcionais e arquitetura — Backend (`coldigom-api`)

### 4.1 Validação de payload e metadados

- **RF-B1. `body` opcional com mídia ou link:** atualizar `parsePayload` (`schema.ts`) e `POST /api/contributions` (`contributions.ts`) para aceitar `body` vazio desde que `files.length > 0 || payload.links.length > 0`. Se `body` estiver vazio e não houver anexos nem links, responder `400 { error: 'content_required' }`.
- **RF-B2. Derivação de título no servidor:** atualizar `deriveTitle` para gerar título coerente com o resumo dos arquivos/links quando `body` e `title` não forem informados.
- **RF-B3. Liberar áudio e vídeo em `kind = 'bug'`:** remover a restrição `payload.kind === 'bug' && !IMAGE_TYPES.includes(type)` em `contributions.ts` (e o espelho `kind == ContributionKind.bug` em `attachment_rules.dart`). Bugs passam a aceitar prints, vídeos e áudios.
- **RF-B4. Metadados por anexo (`attachmentsMeta`):** aceitar campo opcional `attachmentsMeta` no JSON `payload`, indexado pela ordem das partes `file`:
  - `role`: `'voice_note' | 'screenshot' | 'annotated_screenshot' | 'video' | 'file'`
  - `durationMs?: number` (inteiro `>= 0`, limitado ao teto razoável de mídia)
  - `width?: number`, `height?: number`
  - Persistir em `contribution_files` e expor na API do usuário (`/mine`, `/:id`) e do admin.

### 4.2 Tipos aceitos, sniffing e scan estrutural sem OOM

- **RF-B5. Expansão de `ALLOWED_TYPES` e `CONTENT_TYPES` (`sniff.ts`):**
  - **Imagens:** `jpg`, `png`, `webp` (`image/webp`), `heic` (`image/heic` — cliente deve converter prints/HEIC para PNG/JPG sempre que possível para visualização universal em navegadores).
  - **Áudios:** `mp3` (`audio/mpeg`), `m4a` (`audio/mp4`), `ogg` (`audio/ogg`), `wav` (`audio/wav`), `webm` (`audio/webm`).
  - **Vídeos:** `mp4` (`video/mp4`), `mov` (`video/quicktime`), `webm` (`video/webm`).
  - **Documentos existentes:** `pdf`, `txt`, `chordpro` (alinhando também eventuais extensões já previstas no cliente como `mscz`, `mxl`, `musicxml` se necessário na mesma passada).
- **RF-B6. Magic bytes em `sniff.ts`:**
  - `webp`: `RIFF....WEBP`
  - `wav`: `RIFF....WAVE`
  - `ogg`: `OggS`
  - `webm`: EBML `1A 45 DF A3` (diferenciar áudio vs vídeo usando `declared_type` / `media_role` para gravar `audio/webm` ou `video/webm`)
  - ISO BMFF (`mp4`, `m4a`, `mov`, `heic`): assinatura `ftyp` nos bytes `4..8` combinada com *brands* compatíveis (`qt  ` para `mov`; `M4A ` para `m4a`; `heic`/`heix`/`mif1` para `heic`; `isom`/`mp41`/`mp42`/`avc1` etc. para `mp4`).
- **RF-B7. Proteção contra OOM no Worker (`scan.ts` e `structural.ts`):**
  - Hoje `structuralAndDedupe` lê o objeto R2 inteiro para um `Uint8Array` (`await obj.arrayBuffer()`), o que arrisca estourar o limite de 128 MB de RAM do Worker com vídeos de até 32 MiB sob concorrência.
  - Para áudio e vídeo (`mp4`, `mov`, `webm`, `m4a`, `ogg`, `wav`), ler apenas o prefixo de cabeçalho usando `r2.get(key, { range: { offset: 0, length: 65536 } })` na verificação estrutural.
  - Manter varredura de buffer completo apenas nos tipos que inspecionam conteúdo/cauda (`pdf`, `txt`, `chordpro`, imagens).
- **RF-B8. Pipeline de quarentena e scan preservado:** todos os novos formatos continuam entrando em `quarantine/<contribId>/...`, passando por checagem estrutural + dedupe por `sha256` + VirusTotal (≤ 32 MiB) e só vão para `contributions/` após `scan_status = 'limpa'`. Nenhum arquivo fora de `limpa` é servido.
- **RF-B9. Cota diária:** manter o teto de 20 envios/dia por usuário e ajustar o teto diário de bytes (`MAX_DAILY_BYTES` em `quota.ts`) de 200 MiB para 300 MiB para comportar envios com vídeo sem comprometer a proteção contra abuso.

### 4.3 Transcrição automática via Workers AI Whisper

- **RF-B10. Disparo automático para áudios limpos:** quando um arquivo de áudio (`media_role = 'voice_note'` ou extensão de voz `m4a`, `ogg`, `wav`, `webm` áudio, até 10 MiB) atingir `scan_status = 'limpa'`, disparar a transcrição automática usando o binding `env.AI` já existente (`wrangler.toml`) com `@cf/openai/whisper-large-v3-turbo` (fallback `@cf/openai/whisper`) e idioma `pt`.
- **RF-B11. Desacoplamento do status da contribuição:** a contribuição passa para `status = 'pendente'` assim que o scan termina limpo. A transcrição corre em etapa assíncrona separada atualizando `transcript_status` (`pending` → `done` | `failed` | `skipped`), **sem nunca bloquear** o curador de acessar o card e ouvir o áudio.
- **RF-B12. Tolerância a falhas e reprocessamento:**
  - Áudio mudo/sem fala detectada ou > 10 MiB marca `transcript_status = 'skipped'`.
  - Erro ou timeout do Workers AI grava `transcript_status = 'failed'` sem gerar loop infinito de retries.
  - Nova rota admin `POST /api/admin/contributions/:id/files/:fileId/transcribe` (com `requireAuth`) permite ao curador solicitar retranscrição manual.
- **RF-B13. Integração com Triagem (`triage.ts`) e Planejador (`planner.ts`):**
  - Injetar o texto transcrito em bloco estruturado (`[Transcrição do áudio 1]: ...`) no contexto enviado ao `@cf/cloudflare/clef-omni` (`triage.ts`) e ao `@cf/zai-org/glm-5.3-flash` (`planner.ts`).
  - Quando a contribuição não tiver `body` digitado e a transcrição concluir, enriquecer o resumo usado na triagem/planejamento com a transcrição.
- **RF-B14. Escopo de visibilidade:** a transcrição é exibida no Painel Admin e consumida pelos agentes internos de triagem/planejamento; não é exposta publicamente.

### 4.4 Streaming com HTTP `Range` para Admin

- **RF-B15. Suporte a `206 Partial Content`:** atualizar `GET /api/admin/contributions/:id/files/:fileId` (`contributionsAdmin.ts`) para ler o header `Range: bytes=start-end`, validar limites contra `obj.size` (retornando `416 Range Not Satisfiable` quando inválido) e buscar a fatia no R2 via `c.env.ASSETS.get(file.r2_key, { range: { offset, length } })`. Responder `206 Partial Content` com `Content-Range`, `Accept-Ranges: bytes` e `Content-Length`, mantendo `X-Content-Type-Options: nosniff`, `Content-Security-Policy: sandbox` e `Cache-Control: private, no-store`.

### 4.5 Migração D1 (`040_contribution_media_metadata.sql`)

Adicionar colunas na tabela `contribution_files`:

```sql
ALTER TABLE contribution_files ADD COLUMN media_role TEXT;
ALTER TABLE contribution_files ADD COLUMN duration_ms INTEGER;
ALTER TABLE contribution_files ADD COLUMN transcript_status TEXT;
ALTER TABLE contribution_files ADD COLUMN transcript_text TEXT;
ALTER TABLE contribution_files ADD COLUMN transcript_lang TEXT;
ALTER TABLE contribution_files ADD COLUMN transcribed_at TEXT;

CREATE INDEX IF NOT EXISTS idx_cfiles_transcript
  ON contribution_files(transcript_status, media_role);
```

---

## 5. Requisitos funcionais — Painel Admin (`coldigom/web`)

- **RF-W1. Badges de mídia na fila:** exibir indicadores compactos por contribuição na `ContributionsQueuePage` (ex.: `🎙️ 0:34`, `🖼️ 2`, `🎥 0:22`) e selo de status da transcrição (`Transcrição pronta`, `Transcrevendo...`, `Falha na transcrição`).
- **RF-W2. Player de áudio inline:** dentro do card expandido da contribuição, renderizar player `<audio controls>` direto (sem precisar abrir modal separado), com controles rápidos de velocidade (`1x`, `1.5x`, `2x`) e duração exibida.
- **RF-W3. Bloco de transcrição automática:** logo abaixo do player de áudio, mostrar caixa destacada *"Transcrição automática (IA)"* com o texto transcrito, botão para copiar texto e botão *"Retranscrever"* (chamando `POST /api/admin/contributions/:id/files/:fileId/transcribe`) em caso de falha ou necessidade de reexecução.
- **RF-W4. Player de vídeo com busca na timeline:** substituir o `<iframe>` atual para arquivos `video/*` por `<video controls playsInline preload="metadata">` conectado ao endpoint com suporte a HTTP `Range`, permitindo avançar/retroceder sem baixar o vídeo inteiro de uma vez. (Quando o Admin consumir a API em origem cruzada onde o cookie de sessão não acompanha `<video src>` direto, usar mecanismo compatível com autenticação vigente ou blob/token de curta duração sem expor o R2 publicamente.)
- **RF-W5. Lightbox de imagens:** manter visualização direta `<img>` com zoom/inspeção confortável para prints e marcações/rabiscos; reservar `<iframe>` sandboxed apenas para documentos (`application/pdf`, `text/*`).

---

## 6. Arquitetura e fluxo ponta-a-ponta

```mermaid
flowchart TD
    A["App coldigui: Tela de origem (RepaintBoundary)"] -->|"openContribute()"| B["ContributeScreen (Composer estilo WhatsApp)"]
    B -->|"Print automático / Rabisco / Ctrl+V Web"| C["Anexos locais + attachmentsMeta"]
    B -->|"Gravador in-app (m4a / opus)"| C
    B -->|"Galeria/Arquivos (vídeo <= 32 MiB, docs)"| C
    C -->|"POST /api/contributions (multipart)"| D["coldigom-api: Validação + Sniff + Cota"]
    D -->|"put stream"| E["R2 quarantine/ + D1 contributions & contribution_files"]
    E -->|"Queue CONTRIB_SCAN"| F["scan.ts: Structural (range 64 KiB em mídia) + Dedupe + Safe Browsing + VirusTotal"]
    F -->|"Tudo limpo"| G["R2 contributions/ + status='pendente'"]
    F -->|"Suspeita/Infectada"| H["Permanece em quarantine/ + status='bloqueada'"]
    G -->|"Se áudio de voz <= 10 MiB"| I["Workers AI Whisper (env.AI) -> transcript_text"]
    G --> J["triage.ts (Clef-omni) & planner.ts (GLM)"]
    I --> J
    I --> K["ContributionsQueuePage (Player áudio/vídeo + Range 206 + Lightbox + Transcrição)"]
    G --> K
```

---

## 7. Dependências técnicas e matriz de plataformas (Android / iOS / Web)

| Capacidade | Android | iOS | Web / PWA | Observação técnica |
|---|---|---|---|---|
| **Gravação de áudio** | `record` (AAC/M4A `audio/mp4`) + permissão `RECORD_AUDIO` | `record` (AAC/M4A `audio/mp4`) + `NSMicrophoneUsageDescription` no `Info.plist` | `record` / `MediaRecorder` (`audio/webm;codecs=opus`; Safari `audio/mp4`) | Unificar atrás de um port (`VoiceRecorderPort`) com fake em testes de widget. |
| **Preview de áudio no app** | `just_audio` (já no `pubspec.yaml`) | `just_audio` | `just_audio_web` (via `Blob` URL / `AudioSource.uri`) | Pausar player principal de louvores antes de iniciar gravação ou preview. |
| **Print automático da tela** | `RepaintBoundary` na casca do app | `RepaintBoundary` na casca do app | `RepaintBoundary` (CanvasKit; falha segura se houver `HtmlElementView` ativo) | Nunca bloquear a abertura do formulário se a captura falhar. |
| **Rabisco / Anotação** | `CustomPainter` + `PictureRecorder` → PNG/JPG | `CustomPainter` + `PictureRecorder` → PNG/JPG | `CustomPainter` + `PictureRecorder` → PNG/JPG | 100% Flutter nativo, sem dependência externa pesada. |
| **Colar print (`Ctrl+V`)** | — (opcional) | — (opcional) | Listener `paste` via `package:web` (já no `pubspec.yaml`) | Aceita `image/png`, `image/jpeg`, `image/webp`. |
| **Galeria de fotos e vídeos** | `image_picker` / `file_picker` (`FileType.media`) | `image_picker` / `file_picker` (`FileType.media`) | `<input type="file">` via `file_picker` / `image_picker_for_web` | Checar tamanho antes de carregar bytes na memória. |

---

## 8. Fatiamento em entregas (Roadmap sugerido)

### Fase 1 — Fundação Multimídia e Texto Opcional (Backend + App base + Admin players)
- **Backend:** migração `040_contribution_media_metadata.sql`, `body` opcional com anexo/link (`schema.ts`, `contributions.ts`), remoção da trava de apenas imagens em `bug`, novos tipos e magic bytes em `sniff.ts`, leitura por `range` (64 KiB) anti-OOM em `scan.ts`/`structural.ts`, suporte a `Range` (`206`) na rota admin de arquivos.
- **App:** `ContributionDraft.isValid` permitindo texto opcional, `attachmentsMeta`, barra de ações multimídia + cartões visuais de anexo (substituindo `Chip`), seleção amigável de fotos/vídeos até 32 MiB e progresso detalhado no envio.
- **Admin:** badges de mídia na lista, `<audio controls>` inline, `<video controls>` no visualizador e lightbox de imagem.

### Fase 2 — Mensagens de Áudio + Transcrição Whisper
- **App:** `VoiceRecorderPort` (Android/iOS/Web com `record`), gravador estilo WhatsApp com timer/amplitude/limite de 3 min, preview inline no cartão e pausa automática do player de louvores.
- **Backend:** job assíncrono com `env.AI` (Whisper `pt`) após scan limpo, gravação de `transcript_status`/`transcript_text`, rota `POST /api/admin/contributions/:id/files/:fileId/transcribe`, injeção das transcrições em `triage.ts` e `planner.ts`.
- **Admin:** exibição do bloco *"Transcrição automática (IA)"* com botão copiar e retranscrever.

### Fase 3 — Print Automático, Rabisco e `Ctrl+V` Web
- **App:** `RepaintBoundary` na casca do app integrado a `openContribute(...)`, miniatura explícita *"Print automático desta tela"* com remoção em 1 toque, editor `ScreenshotAnnotator` (pincel/seta/círculo + 2 cores + desfazer), listener `Ctrl+V`/`Cmd+V` no Web e persistência local segura de anexos de rascunho no nativo via `path_provider`.

---

## 9. Arquivos prováveis impactados (para referência futura)

### App Flutter (`coldigui`)
- `pubspec.yaml` (avaliação de `record`, `image_picker` e permissões em `android/app/src/main/AndroidManifest.xml` / `ios/Runner/Info.plist`).
- `lib/features/app_shell/presentation/shell_scaffold.dart` (âncora de `RepaintBoundary` para captura contextual).
- `lib/features/contributions/presentation/utils/open_contribute.dart` (captura opcional antes de navegar).
- `lib/features/contributions/domain/entities/contribution_draft.dart` & `contribution_attachment.dart` (`isValid`, título automático, `mediaRole`, `durationMs`, rascunho com path nativo).
- `lib/features/contributions/domain/validators/attachment_rules.dart` (formatos de áudio/vídeo/imagem, liberar mídia em `bug`).
- `lib/features/contributions/data/datasources/contribution_draft_local_datasource.dart` & `contributions_remote_datasource.dart` (envio de `attachmentsMeta`).
- `lib/features/contributions/presentation/pages/contribute_screen.dart` & `contribution_detail_screen.dart` & `my_contributions_screen.dart`.
- `lib/features/contributions/presentation/widgets/contribution_attachments_section.dart` + novos widgets de barra multimídia, gravador de voz, mini-player e editor de rabisco.
- `lib/l10n/app_pt.arb` e `lib/l10n/app_en.arb`.

### Backend (`coldigom/api`)
- `migrations/040_contribution_media_metadata.sql` (nova migração D1).
- `src/contributions/schema.ts` (`body` opcional com mídia/link, `attachmentsMeta`, `deriveTitle`).
- `src/contributions/sniff.ts` & `src/contributions/structural.ts` (novos formatos + checagem por prefixo).
- `src/contributions/scan.ts` (leitura por `range` em áudio/vídeo + disparo de transcrição pós-limpa).
- `src/contributions/quota.ts` (ajuste de `MAX_DAILY_BYTES` para 300 MiB).
- `src/contributions/repo.ts` (gravação e leitura de `media_role`, `duration_ms` e campos de transcrição).
- `src/routes/contributions.ts` & `src/routes/contributionsAdmin.ts` (liberar mídias em `bug`, `206 Partial Content`, rota `transcribe`).
- `src/agent/triage.ts` & `src/agent/planner.ts` (consumo das transcrições).

### Painel Admin (`coldigom/web`)
- `src/pages/ContributionsQueuePage.tsx` (badges de mídia, player `<audio>` inline com velocidade, bloco de transcrição + retranscrever, `<video>` com seek, lightbox de imagem).
- `src/services/api.ts` e `src/types.ts` (novos campos de arquivo/transcrição e chamada `transcribe`).

---

## 10. Riscos, segurança e casos de borda

1. **OOM no Cloudflare Worker com vídeos de 32 MiB:** mitigado no `structural.ts`/`scan.ts` ao ler apenas `range` de `64 KiB` para áudio/vídeo em vez de materializar `arrayBuffer()` completo, mantendo `max_concurrency = 2` na fila.
2. **Privacidade do print automático:** captura apenas dentro do app ao acionar Colaborar/Reportar, exibindo imediatamente a miniatura com remoção em 1 toque; desativado em telas de autenticação.
3. **Diferenças entre Safari/iOS e Chrome/Android:** Safari Web usa `MediaRecorder` em `audio/mp4`, enquanto Chrome/Firefox usam `audio/webm;codecs=opus`; fotos de iPhone podem vir em `heic` (preferir conversão para `jpg`/`png` no cliente quando possível, mantendo suporte defensivo no sniff do servidor).
4. **Permissão de microfone negada ou hardware ausente:** o gravador falha graciosamente mantendo o restante do formulário intacto e oferecendo envio por texto/print/arquivo.
5. **Áudio mudo, muito curto ou ruído de ensaio no Whisper:** texto vazio ou erro de transcrição vira `skipped`/`failed` sem impedir a contribuição de chegar como `pendente` nem bloquear o player manual no Admin.
6. **Upload em rede 4G instável:** `sendTimeout` de 5 min, barra de progresso explícita e preservação do formulário/anexos em caso de erro de rede.
7. **Segurança ao servir mídia no Admin:** `206 Partial Content` deve manter obrigatoriamente `scan_status = 'limpa'`, `X-Content-Type-Options: nosniff`, `Content-Security-Policy: sandbox` e `Cache-Control: private, no-store`.

---

## 11. Critérios de aceite e estratégia de verificação

### Critérios de aceite
- [ ] É possível enviar contribuição apenas com áudio, apenas com print/foto, apenas com vídeo ou apenas com link, sem exigir texto digitado.
- [ ] Ao clicar em "Reportar / Colaborar" a partir de um louvor ou leitor, o formulário abre já com a miniatura do print da tela anterior e botões 1-toque para **Rabiscar** e **Remover**.
- [ ] O editor de anotação permite desenhar pincel livre, seta e círculo em duas cores, desfazer e salvar a imagem anotada.
- [ ] No Web/Desktop, `Ctrl+V` / `Cmd+V` com uma imagem na área de transferência anexa o print diretamente no formulário.
- [ ] O gravador de voz funciona no Android, iOS e Web com cronômetro, preview antes do envio, limite de 3 min e pausa automática do player de louvores.
- [ ] Vídeos (`mp4`, `mov`, `webm`) até 32 MiB são aceitos inclusive em relatos de `bug`; arquivos > 32 MiB são rejeitados antes de carregar bytes na memória com orientação clara.
- [ ] Arquivos de áudio/vídeo passam por quarentena, verificação estrutural por prefixo (sem estourar memória do Worker) e VirusTotal antes de ficarem disponíveis no Admin.
- [ ] Áudios limpos são transcritos automaticamente via Workers AI Whisper (`pt`) e alimentam `triage.ts` e `planner.ts`.
- [ ] No Painel Admin (`ContributionsQueuePage`), áudios tocam inline com controle de velocidade e exibem a transcrição + botão *"Retranscrever"*; vídeos reproduzem com seek via HTTP `Range` (`206`).

### Estratégia de verificação (quando implementado)
- **Flutter (`coldigui`):** testes unitários (`ContributionDraft.isValid`, `_deriveTitle`, `attachment_rules` para áudio/vídeo/imagem/bug) e testes de widget (`ContributeScreen` sem texto com áudio/print, editor de anotação com fake, gravador via `VoiceRecorderPort` fake, exibição em `ContributionDetailScreen`), além de prova visual no browser local (Web) e dispositivos/simuladores mobile.
- **Backend (`coldigom/api` - vitest):** `schema.test.ts` (`body` opcional + `content_required`), `sniff.test.ts` (magic bytes `webp`, `wav`, `ogg`, `webm`, `mp4`, `m4a`, `mov`, `heic`), `structural.test.ts` & `scan.test.ts` (leitura por `range` em vídeo/áudio), `transcribe.test.ts` (`env.AI` mockado, `done`/`skipped`/`failed`), `contributionsAdmin.test.ts` (`Range 206` e `416`) e testes de `triage`/`planner` com transcrição.
- **Painel Admin (`coldigom/web`):** verificação visual na `ContributionsQueuePage` com contribuição contendo áudio transcrito, print rabiscado e vídeo.

---

## 12. Fora de escopo (v1)

- Gravação de vídeo da tela *in-app* (exige integrações complexas de `ReplayKit`/`MediaProjection` e permissões extras nas lojas).
- Compressão/transcodificação de vídeo no cliente (ex.: FFmpeg embarcado) e upload direto via URL pré-assinada do R2 para arquivos > 32 MiB (candidato para v2 caso os logs mostrem rejeições frequentes no teto de 32 MiB).
- Edição ou corte (trim) de vídeo ou áudio dentro do app.
- Chat bidirecional ou resposta por áudio do admin para o usuário.
- Contribuições anônimas sem login Google.
