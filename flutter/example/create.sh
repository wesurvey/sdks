#!/usr/bin/env bash
# 补齐或重建 ios/ android。手写源码（README、pubspec、lib/main.dart、本脚本）会在 flutter create 之后写回。
set -euo pipefail

EXAMPLE_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "${EXAMPLE_DIR}"

MIN_FLUTTER="3.16.0"
FORCE=0
if [[ "${1:-}" == "--force" ]]; then
  FORCE=1
fi

if [[ "${FORCE}" -eq 1 ]]; then
  echo "丢掉 ios/ android 后按本机 Flutter 重建…"
  rm -rf ios android
fi

if [[ -d ios && -d android ]]; then
  echo "ios/ 和 android/ 已经在，直接："
  echo "  flutter pub get"
  echo "  flutter run -d iPhone    # 或 -d android"
  echo "丢掉重来：./create.sh --force"
  exit 0
fi

if ! command -v flutter >/dev/null 2>&1; then
  echo "需要 Flutter ≥ ${MIN_FLUTTER}。先装 SDK 再跑本脚本。" >&2
  exit 1
fi

FLUTTER_VERSION="$(flutter --version | awk 'NR==1 { print $2; exit }')"
OLDEST="$(printf '%s\n%s\n' "${MIN_FLUTTER}" "${FLUTTER_VERSION}" | sort -V | head -n1)"
if [[ "${OLDEST}" != "${MIN_FLUTTER}" ]]; then
  echo "需要 Flutter ≥ ${MIN_FLUTTER}，当前是 ${FLUTTER_VERSION}。" >&2
  exit 1
fi

KEEP_DIR="$(mktemp -d)"
cleanup() { rm -rf "${KEEP_DIR}"; }
trap cleanup EXIT

# flutter create 会改写 README / pubspec，先留一份再写回。
for f in README.md README.zh-CN.md create.sh pubspec.yaml lib/main.dart .gitignore analysis_options.yaml; do
  if [[ -e "${f}" ]]; then
    mkdir -p "${KEEP_DIR}/$(dirname "${f}")"
    cp -a "${f}" "${KEEP_DIR}/${f}"
  fi
done

flutter create . --project-name wesurvey_example --org cn.wesurvey --platforms=ios,android

for f in README.md README.zh-CN.md create.sh pubspec.yaml lib/main.dart .gitignore analysis_options.yaml; do
  if [[ -e "${KEEP_DIR}/${f}" ]]; then
    cp -a "${KEEP_DIR}/${f}" "${f}"
  fi
done

python3 - <<'PY'
from pathlib import Path

manifest = Path("android/app/src/main/AndroidManifest.xml")
if manifest.exists():
    text = manifest.read_text()
    if "android.permission.INTERNET" not in text:
        needle = '<manifest xmlns:android="http://schemas.android.com/apk/res/android">'
        text = text.replace(
            needle,
            needle + '\n    <uses-permission android:name="android.permission.INTERNET" />',
            1,
        )
        manifest.write_text(text)

widget_test = Path("test/widget_test.dart")
if widget_test.exists():
    widget_test.unlink()
PY

echo "好了。先开机模拟器，再："
echo "  flutter pub get"
echo "  flutter run -d iPhone    # 或 -d android"
echo "本机 Flutter ${FLUTTER_VERSION}。丢掉重来：./create.sh --force"
