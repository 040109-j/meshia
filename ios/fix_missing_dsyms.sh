#!/bin/bash
# Flutterのnative assets（objective_cパッケージなど）は
# dSYMを生成しないため、App Store Connectへのアップロード時に
# 警告が出る。このスクリプトはアーカイブ内の.frameworkに対して
# dSYMを生成し、dSYMsフォルダに配置する。
#
# 使い方:
#   1. Xcodeでアーカイブを作成
#   2. このスクリプトに .xcarchive のパスを渡す
#      ./fix_missing_dsyms.sh "~/Library/Developer/Xcode/Archives/YYYY-MM-DD/Runner ....xcarchive"
#   3. Xcode Organizer から Distribute App で再アップロード

set -e

ARCHIVE="${1:-}"
if [ -z "$ARCHIVE" ]; then
  # 引数が無ければ最新のアーカイブを自動検出
  ARCHIVE=$(ls -dt ~/Library/Developer/Xcode/Archives/*/Runner*.xcarchive 2>/dev/null | head -1)
  if [ -z "$ARCHIVE" ]; then
    echo "エラー: アーカイブが見つかりません。パスを引数で指定してください。" >&2
    exit 1
  fi
  echo "最新のアーカイブを使用: $ARCHIVE"
fi

if [ ! -d "$ARCHIVE" ]; then
  echo "エラー: アーカイブが存在しません: $ARCHIVE" >&2
  exit 1
fi

FRAMEWORKS_DIR="$ARCHIVE/Products/Applications/Runner.app/Frameworks"
DSYMS_DIR="$ARCHIVE/dSYMs"

if [ ! -d "$FRAMEWORKS_DIR" ]; then
  echo "エラー: Frameworksフォルダが見つかりません" >&2
  exit 1
fi

mkdir -p "$DSYMS_DIR"

added=0
for framework in "$FRAMEWORKS_DIR"/*.framework; do
  [ -d "$framework" ] || continue
  name=$(basename "$framework" .framework)
  binary="$framework/$name"
  dsym="$DSYMS_DIR/$name.framework.dSYM"

  [ -f "$binary" ] || continue

  # 既にdSYMがあればスキップ
  if [ -d "$dsym" ]; then
    continue
  fi

  echo "dSYMを生成: $name"
  dsymutil "$binary" -o "$dsym" 2>&1 | grep -v "^warning: no debug symbols" || true
  added=$((added + 1))
done

echo ""
echo "完了: ${added} 個のdSYMを追加しました"
echo "Xcode Organizer からアーカイブを再配布してください"
