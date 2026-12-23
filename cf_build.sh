#!/usr/bin/env bash
# بناء تطبيق المندوب لـCloudflare Pages.
#
# نفس أمر البناء اللي في نشر Firebase: flutter build web --release --web-content-hash
# من غير أي dart-define (الافتراضيات في الكود هي الإنتاج)، وبعدها نفس خطوة الـ
# service worker، وبعدها ختم version.json بالكوميت (§١٥).
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.1}"
SDK_DIR="${FLUTTER_SDK_DIR:-$PWD/.flutter-sdk}"
export PUB_CACHE="${PUB_CACHE:-$PWD/.pub-cache}"

if [ ! -x "$SDK_DIR/bin/flutter" ]; then
  echo "== تنزيل Flutter $FLUTTER_VERSION =="
  rm -rf "$SDK_DIR"
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$SDK_DIR"
fi

export PATH="$SDK_DIR/bin:$PATH"
flutter --version
flutter pub get

defines=()
if [ -n "${SUPABASE_URL:-}" ]; then defines+=("--dart-define=SUPABASE_URL=$SUPABASE_URL"); fi

flutter build web --release --web-content-hash ${defines[@]+"${defines[@]}"}

entry="$(ls build/web/main.dart.*.js 2>/dev/null | head -1)"
if [ -z "$entry" ]; then
  echo "::error::مفيش build/web/main.dart.<hash>.js — البناء مش بالـweb-content-hash"
  exit 1
fi
echo "entrypoint: $entry"

# نفس اللي بيعمله نشر Firebase: service worker بيكاش الأصول المبنية بالـhash بس.
cp web/offline_sw.js build/web/flutter_service_worker.js

# §١٥: إثبات إن اللايف على الكوميت.
SHA="${CF_PAGES_COMMIT_SHA:-$(git rev-parse HEAD)}"
python3 tool/version_json.py "$SHA"
