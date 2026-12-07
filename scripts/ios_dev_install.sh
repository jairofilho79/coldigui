#!/usr/bin/env bash
# Instala um build de teste (.dev) no iPhone/iPad SEM desinstalar a versão da App Store.
#
# Mantém o bundle ID `com.plpcg.app.dev` e DerivedData próprio (`build/ios/XcodeDerivedDataDev`),
# completamente isolado de `scripts/ios_homolog_install.sh` e do app da App Store (`com.plpcg.app`).
#
# Pipeline: ios_resolve_device.py → flutter build --profile → xcodebuild
#   (PRODUCT_BUNDLE_IDENTIFIER=com.plpcg.app.dev, -allowProvisioningUpdates) → install.
# Artefato: build/ios/XcodeDerivedDataDev/Build/Products/Profile-iphoneos/Runner.app
#
# Modo profile (AOT): abre pelo ícone sem depender do Mac/debugger.
# Validade ~7 dias com conta Apple pessoal; reinstale após expirar.
# Usa Runner-Homolog.entitlements (sem Associated Domains) para evitar conflito com o app da App Store.
#
# Uso:
#   ./scripts/ios_dev_install.sh
#   FLUTTER_DEVICE_ID=<udid> ./scripts/ios_dev_install.sh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

BUNDLE_ID="com.plpcg.app.dev"
DART_DEFINES_FILE="dart_defines/plpcg.json"
PRIVATE_DEFINES_FILE="dart_defines/private.json"
DERIVED_DATA="build/ios/XcodeDerivedDataDev"
APP_PATH="$DERIVED_DATA/Build/Products/Profile-iphoneos/Runner.app"

DEFINE_ARGS=(--dart-define-from-file="$DART_DEFINES_FILE")
if [[ -f "$PRIVATE_DEFINES_FILE" ]]; then
  echo "==> dart_defines privados: $PRIVATE_DEFINES_FILE"
  DEFINE_ARGS+=(--dart-define-from-file="$PRIVATE_DEFINES_FILE")
fi

resolve_ios_device() {
  python3 "$ROOT_DIR/scripts/ios_resolve_device.py"
}

install_on_device() {
  local device_id="$1"
  if flutter install -d "$device_id" --use-application-binary="$APP_PATH" 2>/dev/null; then
    return 0
  fi
  echo "    flutter install falhou; tentando devicectl..."
  xcrun devicectl device install app -d "$device_id" "$APP_PATH"
}

echo "==> Resolvendo dispositivo iOS (deve aparecer em 'flutter devices')..."
DEVICE_ID="$(resolve_ios_device)"

echo "==> Removendo apenas build de teste anterior ($BUNDLE_ID)..."
echo "    (A versão da App Store 'com.plpcg.app' NÃO será alterada.)"
if xcrun devicectl device uninstall app -d "$DEVICE_ID" "$BUNDLE_ID" >/dev/null 2>&1; then
  echo "    Build de teste anterior desinstalado."
else
  echo "    Build de teste não estava instalado (ok)."
fi

echo "==> Dependências Flutter..."
"$ROOT_DIR/scripts/setup_deps.sh"

echo "==> Build iOS (profile — standalone, Bundle ID: $BUNDLE_ID)..."
flutter build ios --profile "${DEFINE_ARGS[@]}"

echo "==> Assinatura isolada para o dispositivo conectado ($BUNDLE_ID)..."
xcodebuild \
  -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Profile \
  -destination "id=$DEVICE_ID" \
  -allowProvisioningUpdates \
  -derivedDataPath "$DERIVED_DATA" \
  DEVELOPMENT_TEAM=PX8Z8276X5 \
  PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
  CODE_SIGN_ENTITLEMENTS=Runner/Runner-Homolog.entitlements \
  build

if [[ ! -d "$APP_PATH" ]]; then
  echo "Erro: $APP_PATH não encontrado após xcodebuild." >&2
  exit 1
fi

echo "==> Instalando build de teste ($BUNDLE_ID) no dispositivo..."
install_on_device "$DEVICE_ID"

echo ""
echo "Pronto! Build de teste ($BUNDLE_ID) instalado ao lado da versão da App Store."
echo "Os dados locais (login, banco Isar, PDFs) ficam em sandbox isolada."
echo "Se pedir confiança: Ajustes → Geral → VPN e Gerenciamento de Dispositivo."
echo "Reinstale com este script quando o perfil de desenvolvimento expirar (~7 dias)."
