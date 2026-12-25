#!/bin/zsh
set -euo pipefail
ROOT="/Users/shining/WorkBuddy/2026-12-24-13-28-19/AndTime/AndTime"
PATTERN='URLSession|URLRequest|URL\(string:|URLComponents|NSURLSession|import Network|NWConnection|NWListener|Alamofire|Socket|http://|https://|WKWebView|ASWebAuthenticationSession|UIApplication\.shared\.open|Link\(|NSAllowsArbitraryLoads|NSAllowsLocalNetworking'

echo "== 离线校验：扫描 $ROOT 下所有 Swift 源码 =="
HITS=0
while IFS= read -r -d '' f; do
  if /usr/bin/grep -En "$PATTERN" "$f" >/dev/null 2>&1; then
    echo "FAIL: $f"
    /usr/bin/grep -En "$PATTERN" "$f" || true
    HITS=$((HITS + 1))
  fi
done < <(/usr/bin/find "$ROOT" -name '*.swift' -print0)

echo "== 校验 Info.plist 网络策略 =="
PLIST="$ROOT/Info.plist"
/usr/bin/grep -q '<key>NSAllowsArbitraryLoads</key>' "$PLIST" || { echo "FAIL: 缺少 ATS 显式关闭声明"; HITS=$((HITS + 1)); }
/usr/bin/grep -A1 '<key>NSAllowsArbitraryLoads</key>' "$PLIST" | /usr/bin/grep -q '<false/>' || { echo "FAIL: NSAllowsArbitraryLoads 不是 false"; HITS=$((HITS + 1)); }
/usr/bin/grep -A1 '<key>NSAllowsLocalNetworking</key>' "$PLIST" | /usr/bin/grep -q '<false/>' || { echo "FAIL: NSAllowsLocalNetworking 不是 false"; HITS=$((HITS + 1)); }

# 检查 Info.plist 除 XML DTD 声明外是否含外链
if /usr/bin/grep -v 'DOCTYPE plist' "$PLIST" | /usr/bin/grep -Eq 'https?://'; then
  echo "FAIL: Info.plist 含外部 URL"; HITS=$((HITS + 1))
fi

if [ "$HITS" -gt 0 ]; then
  echo "== 离线校验失败：$HITS 处问题 =="
  exit 1
fi
echo "== 离线校验通过：零网络 API、零外链、ATS 全禁 =="
