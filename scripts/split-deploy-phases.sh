#!/bin/sh
# Splits the built site into two folders for a two-phase S3 upload:
#
#   assets: images, fingerprinted CSS/JS, fonts and anything else pages link to
#   pages:  HTML, feeds and other files that reference assets
#
# The deploy workflow uploads the assets folder first and the pages folder only
# if that succeeded, so a failed asset upload never leaves a live page linking
# to a file that isn't in the bucket. (Hugo's own `order` setting waits for each
# group to finish, not to succeed.)
#
# Usage: sh scripts/split-deploy-phases.sh <built site> <assets dir> <pages dir>
set -eu

usage="usage: split-deploy-phases.sh <built site> <assets dir> <pages dir>"
src=${1:?$usage}
assets_arg=${2:?$usage}
pages_arg=${3:?$usage}

rm -rf "$assets_arg" "$pages_arg"
mkdir -p "$assets_arg" "$pages_arg"
assets=$(cd "$assets_arg" && pwd)
pages=$(cd "$pages_arg" && pwd)

cd "$src"
find . -type f | sed 's|^\./||' | while IFS= read -r f; do
  case "$f" in
    *.html | *.xml | *.json | *.md | *.txt) dest=$pages ;;
    *) dest=$assets ;;
  esac
  mkdir -p "$dest/$(dirname "$f")"
  cp -p "$f" "$dest/$f"
done

total=$(find . -type f | wc -l | tr -d ' ')
n_assets=$(find "$assets" -type f | wc -l | tr -d ' ')
n_pages=$(find "$pages" -type f | wc -l | tr -d ' ')
echo "Split $total files: $n_assets assets, $n_pages pages"
if [ $((n_assets + n_pages)) -ne "$total" ]; then
  echo "FAIL: split lost files ($n_assets + $n_pages != $total)" >&2
  exit 1
fi
