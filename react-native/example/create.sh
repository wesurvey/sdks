#!/usr/bin/env bash
# 用官方 RN CLI 生成可运行宿主，挂上本仓库的 @wesurvey/react-native，换上 App.tsx。
set -euo pipefail

EXAMPLE_DIR="$(cd "$(dirname "$0")" && pwd)"
HOST_DIR="${EXAMPLE_DIR}/host"
APP_TSX="${EXAMPLE_DIR}/App.tsx"

FORCE=0
if [[ "${1:-}" == "--force" ]]; then
  FORCE=1
fi
if [[ "${FORCE}" -eq 1 && -e "${HOST_DIR}" ]]; then
  echo "丢掉 host/ 后重新生成…"
  rm -rf "${HOST_DIR}"
fi

if ! command -v node >/dev/null 2>&1; then
  echo "需要 Node 18+。" >&2
  exit 1
fi

NODE_MAJOR="$(node -p "process.versions.node.split('.')[0]")"
if [[ "${NODE_MAJOR}" -lt 18 ]]; then
  echo "需要 Node 18+，当前是 $(node -v)。" >&2
  exit 1
fi

if [[ ! -f "${APP_TSX}" ]]; then
  echo "找不到 ${APP_TSX}" >&2
  exit 1
fi

if [[ ! -f "${HOST_DIR}/package.json" ]]; then
  if [[ -e "${HOST_DIR}" ]]; then
    echo "${HOST_DIR} 已存在但不是完整 RN 工程。丢掉重来：./create.sh --force" >&2
    exit 1
  fi
  # 钉死 CLI 与 RN 模板版本。@latest 会换成不兼容的工程结构（SPM、AGP、autolink）。
  RN_CLI_VERSION="21.1.2"
  RN_TEMPLATE_VERSION="0.89.1"
  echo "正在用官方 CLI @${RN_CLI_VERSION} 生成 RN ${RN_TEMPLATE_VERSION} 工程到 host/ …"
  CI=1 npx --yes "@react-native-community/cli@${RN_CLI_VERSION}" init WeSurveyExample \
    --version "${RN_TEMPLATE_VERSION}" \
    --directory "${HOST_DIR}" \
    --skip-git-init \
    --skip-install \
    --skip-spm \
    --install-pods false \
    --package-name cn.wesurvey.rn.example \
    --title "WeSurvey example" \
    --pm npm
fi

HOST="${HOST_DIR}" node <<'NODE'
const fs = require('fs');
const path = require('path');
const host = process.env.HOST;
const pkgPath = path.join(host, 'package.json');
const pkg = JSON.parse(fs.readFileSync(pkgPath, 'utf8'));
pkg.dependencies = pkg.dependencies || {};
pkg.dependencies['@wesurvey/react-native'] = 'file:../..';
fs.writeFileSync(pkgPath, `${JSON.stringify(pkg, null, 2)}\n`);
NODE

cat > "${HOST_DIR}/metro.config.js" <<'EOF'
const path = require('path');
const { getDefaultConfig, mergeConfig } = require('@react-native/metro-config');

const sdkRoot = path.resolve(__dirname, '../..');

/**
 * Metro configuration
 * https://reactnative.dev/docs/metro
 *
 * @type {import('@react-native/metro-config').MetroConfig}
 */
const config = {
  watchFolders: [sdkRoot],
  resolver: {
    nodeModulesPaths: [path.resolve(__dirname, 'node_modules')],
  },
};

module.exports = mergeConfig(getDefaultConfig(__dirname), config);
EOF

if [[ -f "${HOST_DIR}/App.tsx" ]]; then
  cp "${APP_TSX}" "${HOST_DIR}/App.tsx"
elif [[ -f "${HOST_DIR}/src/App.tsx" ]]; then
  cp "${APP_TSX}" "${HOST_DIR}/src/App.tsx"
elif [[ -f "${HOST_DIR}/App.js" ]]; then
  cp "${APP_TSX}" "${HOST_DIR}/App.tsx"
  rm -f "${HOST_DIR}/App.js"
else
  echo "生成的工程里没有 App.tsx / App.js，无法换上 example 界面。" >&2
  exit 1
fi

echo "npm install …"
(
  cd "${HOST_DIR}"
  npm install
)

if [[ "$(uname -s)" == "Darwin" ]]; then
  if ! command -v pod >/dev/null 2>&1; then
    echo "未找到 CocoaPods。跑 iOS 请先：brew install cocoapods" >&2
  else
    echo "pod install …"
    (
      cd "${HOST_DIR}/ios"
      pod install
    )
  fi
fi

cat <<'EOF'

好了。不要用 Expo Go。

  cd packages/sdks/react-native/example/host
  npx react-native run-ios
  # 或
  npx react-native run-android

指定模拟器：npx react-native run-ios --simulator "iPhone 17"
丢掉重来：./create.sh --force
EOF
