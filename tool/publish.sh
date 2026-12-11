#!/usr/bin/env bash
# 本地发布 device_layout 到 pub.dev。
#
#   tool/publish.sh             先跑检查，确认后发布
#   tool/publish.sh --dry-run   只跑检查
#
# 骨架照 chinese_codec / hyperlens 的 tool/publish.sh（版本一致性 / 镜像 / 代理 / 凭据
# 探测那一套原样搬过来），四处是 device_layout 自己的情况：
#   1. 这是 **Flutter 包**（pubspec 依赖 flutter sdk），分析、测试、发布一律走
#      `flutter pub` —— `dart pub publish` 会以「依赖 flutter sdk」拒掉；
#   2. 文档中英双份：`CHANGELOG.md` 与 `CHANGELOG.cn.md` 都要有本版小节，且标题行
#      `## <版本> - <YYYY-MM-DD>` 必须逐字一致（中文那份由 `.pubignore` 挡在包外）；
#   3. **不跑 `dart format`**：仓库是旧式排版，实测 24 个文件里 12 个会被重排，
#      `--set-exit-if-changed` 会直接把发布挡死，真让它改写则是整仓重排。格式靠 review；
#   4. 本仓有 `.pubignore`，pub 因此**不再读 `.gitignore`**：`example/ohos/` 里的
#      本机配置（DevEco 写进 `build-profile.json5` 的签名路径与加密口令）曾经被算进
#      发布包。`.pubignore` 已逐条排除（那里只能用 basename，路径写法实测不生效），
#      脚本再把 dry-run 的归档清单筛一遍，命中就停。
#
# 环境上的两个坑（同 chinese_codec）：
#   1. 本机 ~/.zshrc 设了 PUB_HOSTED_URL=https://pub.flutter-io.cn（国内镜像）。镜像只读、
#      不代理发布，直接照着发会以「requested authentication」失败。所以 publish 这几步
#      单独把 PUB_HOSTED_URL 覆盖成 pub.dev；依赖解析不受影响。
#   2. 默认走本地 7897（Clash Verge 的 mixed 端口，http 与 socks5 同一个口）。连不上就
#      自动直连，不会因为代理没开而把发布卡死。换端口 PUB_PROXY=... / PUB_SOCKS_PROXY=...，
#      强制直连用 PUB_PROXY=。
set -euo pipefail

cd "$(dirname "$0")/.."

FLUTTER_BIN="${FLUTTER_BIN:-flutter}"
PUB_PROXY="${PUB_PROXY-http://127.0.0.1:7897}"
PUB_SOCKS_PROXY="${PUB_SOCKS_PROXY-socks5://127.0.0.1:7897}"
PUB_PUBLISH_URL="${PUB_PUBLISH_URL:-https://pub.dev}"

DRY_RUN_ONLY=0
if [ "${1:-}" = '--dry-run' ]; then
  DRY_RUN_ONLY=1
fi

# pub 的凭据位置随平台/版本不同：macOS 上是 ~/Library/Application Support/dart，
# Linux 与老版本在 $XDG_CONFIG_HOME/dart 或 ~/.config/dart。写死任何一个都会误判成
# 「没登录」，所以按候选顺序探测，也可以用 PUB_CREDENTIALS 直接指定。
CREDENTIALS="${PUB_CREDENTIALS:-}"
if [ -z "${CREDENTIALS}" ]; then
  for candidate in \
    "${XDG_CONFIG_HOME:-${HOME}/.config}/dart/pub-credentials.json" \
    "${HOME}/Library/Application Support/dart/pub-credentials.json"; do
    if [ -f "${candidate}" ]; then
      CREDENTIALS="${candidate}"
      break
    fi
  done
fi

# ---------- 版本一致性 ----------
VERSION="$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml | head -1)"
if [ -z "${VERSION}" ]; then
  echo 'pubspec.yaml 里没有 version'
  exit 1
fi

# 两份都要有：中文那份是仓库里的主文档之一，漏写就等于中文读者看不到本版改了什么。
# 标题必须带日期（pub 的「changelog 是否提到当前版本」校验只认 `## <版本>` 前缀，
# 日期是仓库自己的约定），所以这里连格式一起卡。
for changelog in CHANGELOG.md CHANGELOG.cn.md; do
  if [ ! -f "${changelog}" ]; then
    echo "缺少 ${changelog}"
    exit 1
  fi
  if ! grep -qE "^## ${VERSION} - [0-9]{4}-[0-9]{2}-[0-9]{2}$" "${changelog}"; then
    echo "${changelog} 里没有 \`## ${VERSION} - YYYY-MM-DD\` 标题，先补上再发"
    exit 1
  fi
done

HEADING_EN="$(grep -m1 "^## ${VERSION} - " CHANGELOG.md)"
HEADING_CN="$(grep -m1 "^## ${VERSION} - " CHANGELOG.cn.md)"
if [ "${HEADING_EN}" != "${HEADING_CN}" ]; then
  echo '两份 CHANGELOG 的本版标题行不一致：'
  echo "  CHANGELOG.md     ${HEADING_EN}"
  echo "  CHANGELOG.cn.md  ${HEADING_CN}"
  exit 1
fi
echo "== 版本 ${VERSION}，发布目标 ${PUB_PUBLISH_URL} =="

# ---------- pana 元数据 ----------
# 这三条 pub 的 dry-run 不查，pana 是发出去以后才打分，事后补救只能再发一版。
DESCRIPTION="$(sed -n 's/^description:[[:space:]]*//p' pubspec.yaml | head -1)"
DESCRIPTION="${DESCRIPTION#\"}"
DESCRIPTION="${DESCRIPTION%\"}"
DESCRIPTION_LEN="${#DESCRIPTION}"
if [ "${DESCRIPTION_LEN}" -lt 60 ] || [ "${DESCRIPTION_LEN}" -gt 180 ]; then
  echo "description 长度 ${DESCRIPTION_LEN}，pana 要求 60–180（当前描述是英文，字节数即字符数）"
  exit 1
fi
TOPICS="$(awk '
  /^topics:/ { flag = 1; next }
  /^[^[:space:]]/ { flag = 0 }
  flag && /^[[:space:]]+-/ { n++ }
  END { print n + 0 }
' pubspec.yaml)"
if [ "${TOPICS}" -lt 1 ] || [ "${TOPICS}" -gt 5 ]; then
  echo "topics 数量 ${TOPICS}，pana 上限 5"
  exit 1
fi
if grep -q '^homepage:' pubspec.yaml; then
  echo 'pubspec 里不要写 homepage：pana 从境外抓它，指 atomgit 会判 unreachable'
  exit 1
fi

if [ -n "${PUB_HOSTED_URL:-}" ] && [ "${PUB_HOSTED_URL}" != "${PUB_PUBLISH_URL}" ]; then
  echo "   环境里 PUB_HOSTED_URL=${PUB_HOSTED_URL}（镜像，只读），publish 这几步会临时覆盖"
fi

# ---------- 工作区 ----------
# pub 只对「已跟踪文件被改动」告警；本仓还有 `.pubignore`（它让 pub 不再读 .gitignore），
# 未跟踪文件与本地配置都可能被静默打进包，所以真正发布前不分类型，有任何条目就停。
if [ -n "$(git status --porcelain)" ]; then
  if [ "${DRY_RUN_ONLY}" -eq 1 ]; then
    echo '注意：工作区不干净，dry-run 照跑；真正发布前必须先提交。'
    git status --short | head -10
  else
    echo '工作区不干净，先提交或清理再发布（未跟踪文件同样会进包）：'
    git status --short
    exit 1
  fi
fi

# ---------- 代理（默认 7897，连不上就直连） ----------
if [ -n "${PUB_PROXY}" ]; then
  if curl -s -m 2 -o /dev/null "${PUB_PROXY}" 2>/dev/null; then
    export HTTP_PROXY="${PUB_PROXY}"
    export HTTPS_PROXY="${PUB_PROXY}"
    export ALL_PROXY="${PUB_SOCKS_PROXY}"
    export NO_PROXY="${NO_PROXY:-localhost,127.0.0.1}"
    echo "== 走代理 ${PUB_PROXY}（socks ${PUB_SOCKS_PROXY}）=="
  else
    echo "== ${PUB_PROXY} 连不上，直接直连 =="
  fi
fi

# ---------- 检查 ----------
# 没有 format 那一步，原因见文件头第 3 条。
echo '== analyze =='
"${FLUTTER_BIN}" analyze

echo '== test（核心） =='
"${FLUTTER_BIN}" test

# example 会随包发布，它自己坏掉同样是发布事故；这里的 path 依赖只在本地仓库里成立。
echo '== analyze / test（example） =='
(
  cd example
  "${FLUTTER_BIN}" analyze
  "${FLUTTER_BIN}" test
)

# ---------- 归档自检 ----------
echo '== dry run =='
ARCHIVE_LOG="$(mktemp -t device_layout_publish)"
trap 'rm -f "${ARCHIVE_LOG}"' EXIT
# dry-run 把 warning 也算失败（退出码 1），工作区有未提交改动就会中招。直接让 set -e
# 掐掉的话，看起来像「发布完了」却什么都没发生，所以这里自己接住。
if ! PUB_HOSTED_URL="${PUB_PUBLISH_URL}" "${FLUTTER_BIN}" pub publish --dry-run > "${ARCHIVE_LOG}" 2>&1; then
  cat "${ARCHIVE_LOG}"
  echo
  echo 'dry-run 没通过：上面的问题先处理掉再发（工作区有未提交改动也会被算成 warning）。'
  exit 1
fi
tail -3 "${ARCHIVE_LOG}"

# `.pubignore` 在时 pub 不读 `.gitignore`，本机配置与构建产物只能靠这里兜住。
# 只扫归档清单那一段：dry-run 的其余输出里有依赖列表与提示文本（例如
# 「overridden in ./pubspec_overrides.yaml」），整份 grep 会误报。
ARCHIVE_LIST="$(mktemp -t device_layout_archive)"
trap 'rm -f "${ARCHIVE_LOG}" "${ARCHIVE_LIST}"' EXIT
awk '/^Publishing .* to https?:/{flag=1} /^Total compressed archive size/{flag=0} flag' \
  "${ARCHIVE_LOG}" > "${ARCHIVE_LIST}"

FORBIDDEN=(
  'build-profile\.json5'
  '\.sign'
  'local\.properties'
  'oh_modules'
  'node_modules'
  'flutter_assets'
  'oh-package-lock\.json5'
  'BuildProfile\.ets'
  'pubspec\.lock'
  'pubspec_overrides'
  '\.dart_tool'
  'design\.md'
  'publish\.sh'
)
LEAKED=0
for pattern in "${FORBIDDEN[@]}"; do
  if grep -qE "${pattern}" "${ARCHIVE_LIST}"; then
    echo "发布包里出现了本机文件 / 内部文档：${pattern}"
    grep -E "${pattern}" "${ARCHIVE_LIST}" | head -3
    LEAKED=1
  fi
done
if [ "${LEAKED}" -ne 0 ]; then
  echo
  echo '先把它们补进 .pubignore 再发（.pubignore 存在时 pub 不读 .gitignore）。'
  exit 1
fi
echo '== 归档清单里没有本机配置、构建产物与内部文档 =='

if [ "${DRY_RUN_ONLY}" -eq 1 ]; then
  echo '只做了检查，没有发布'
  exit 0
fi

# ---------- 发布 ----------
if [ -z "${CREDENTIALS}" ]; then
  echo '还没登录 pub.dev（没找到 pub-credentials.json）。先执行：'
  echo "  PUB_HOSTED_URL=${PUB_PUBLISH_URL} ${FLUTTER_BIN} pub login"
  exit 1
fi
echo "== 凭据 ${CREDENTIALS} =="

echo
echo "即将发布 ${VERSION} 到 ${PUB_PUBLISH_URL}（Ctrl-C 取消）"
sleep 3
PUB_HOSTED_URL="${PUB_PUBLISH_URL}" "${FLUTTER_BIN}" pub publish --force

echo
echo "发布完成。打 tag（纯版本号，不加平台后缀）："
echo "  git tag -a ${VERSION} -m 'device_layout ${VERSION}'"
echo "  git push origin ${VERSION}    # atomgit 公开仓"
echo "  git push github ${VERSION}    # GitHub 镜像（pubspec.repository 指向它）"
echo
echo '伴生包另算：到 device_layout_harmony 仓库把 device_layout 依赖改成'
echo "  device_layout: ^${VERSION}"
echo '再发它自己的 0.1.0 —— pub 上先有核心包，伴生包才解析得到。'
