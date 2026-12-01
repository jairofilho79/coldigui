# Deep Links — PLPCG Flutter

Configuração de Universal Links (iOS) e App Links (Android) para importar
playlists e abrir conteúdos compartilhados em
`https://plpcg.com/?p=...&n=...`, `https://plpcg.com/louvor/:id` e
`https://plpcg.com/ao-vivo/:code`.

**App (Fase 4.5):** `SyncDeepLinkState` + `DeepLinkListener` + `app_links`  
**Servidor:** Worker `workers/plpcg-catalog`, publicado no domínio `plpcg.com`.

---

## iOS — Universal Links

### 1. Associated Domains (já no app)

- Arquivo: [`ios/Runner/Runner.entitlements`](../ios/Runner/Runner.entitlements)
- Entitlement: `applinks:plpcg.com`
- URL scheme fallback dev: `plpcg://` em [`ios/Runner/Info.plist`](../ios/Runner/Info.plist)

### 2. Apple App Site Association (AASA)

Publicar em:

```text
https://plpcg.com/.well-known/apple-app-site-association
```

**Sem extensão `.json`**, `Content-Type: application/json`.

Exemplo (substituir `TEAM_ID` pelo Apple Team ID e confirmar bundle ID):

```json
{
  "applinks": {
    "apps": [],
    "details": [
      {
        "appID": "PX8Z8276X5.com.plpcg.app",
        "paths": ["*"]
      }
    ]
  }
}
```

| Campo | Valor atual do projeto |
|-------|------------------------|
| Team ID | `PX8Z8276X5` (Xcode `DEVELOPMENT_TEAM`) |
| Bundle ID | `com.plpcg.app` |

### 3. Validação iOS

```bash
# Formato atual por praise (?p=...&n=...)
xcrun simctl openurl booted "https://plpcg.com/?p=0a1-fff&n=Demo"

# Louvor individual (/louvor/:id)
xcrun simctl openurl booted "https://plpcg.com/louvor/0a1"

# Simulador com app instalado (formato legado)
xcrun simctl openurl booted "https://plpcg.com/?sharepdfs=TEST&sharename=Demo"

# Formato curto antigo (?s=...&n=...)
xcrun simctl openurl booted "https://plpcg.com/?s=0000&n=Demo"

# Scheme customizado (sem AASA)
xcrun simctl openurl booted "plpcg:///?p=0a1-fff&n=Demo"
```

Settings → Developer → Universal Links (diagnóstico).

---

## Android — App Links (futuro)

Quando o target Android existir, publicar:

```text
https://plpcg.com/.well-known/assetlinks.json
```

Exemplo:

```json
[
  {
    "relation": ["delegate_permission/common.handle_all_urls"],
    "target": {
      "namespace": "android_app",
      "package_name": "com.plpcg.app",
      "sha256_cert_fingerprints": ["SHA256_DO_CERTIFICADO_DE_ASSINATURA"]
    }
  }
]
```

Obter SHA-256:

```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

`AndroidManifest.xml` — `intent-filter` com `android:autoVerify="true"` para `https://plpcg.com`.

---

## Portabilidade entre o site clássico e a v2

1. `plpcg.com` permanece como origem canônica dos links compartilhados.
2. Com o app instalado e os arquivos `.well-known` verificados pelo sistema,
   Android/iOS entrega diretamente o Universal/App Link ao app.
3. Se o navegador receber a rota, o Worker tenta abrir o scheme
   `plpcg://` mantendo path e query.
4. Se o app não assumir a navegação, após 1,5 segundo o Worker encaminha para
   a mesma rota em `https://v2.plpcg.com`.
5. Todas as páginas da v2 exibem o botão **Abrir no app**. Ele reconstrói o
   deep link da rota atual; se não houver handler, a pessoa continua na web e
   recebe uma explicação curta.

Os links emitidos pela v1 em `?s=...&n=...` e `sharepdfs`/`sharename` também
entram no bridge e são traduzidos na v2 pelo crosswalk Coldigom. Formatos
históricos sem tradutor (`shareitems`, `shareaudios`, `/l/`) permanecem na v1
com o aviso existente.

## Comportamento esperado no app

1. O sistema entrega a URI ao `app_links`.
2. `DeepLinkListener` importa playlists atuais (`p` + `n`) e legadas
   (`s` + `n`, `sharepdfs` + `sharename`), abre `/louvor/:id` e traduz
   `live`/`/ao-vivo/:code`.
3. As demais rotas internas recebidas pelo botão da web são validadas por
   uma allowlist antes da navegação.
4. `SyncDeepLinkState` chama `ImportSharedPlaylistFromUrl` sem diálogo.
5. O carousel é carregado, a playlist é persistida no Isar e o app navega para
   `/` sem os parâmetros de compartilhamento.

Import manual (FAB em Listas) continua com confirmação de substituição do carousel.

---

## Referências

- [FEATURE_INDEX.md](features/FEATURE_INDEX.md) — APIs `SyncDeepLinkState`, `DeepLinkListener`
- [MVP Roadmap.md](MVP%20Roadmap.md) — Fase 4.5
- [`DeepLinkConfig`](../lib/core/constants/deep_link_config.dart) — domínio/scheme
- [`app_deep_link_url.dart`](../lib/core/utils/app_deep_link_url.dart) — conversão e validação de rotas web/nativas
- [`open_in_app_banner.dart`](../lib/features/app_shell/presentation/widgets/open_in_app_banner.dart) — botão global da v2
