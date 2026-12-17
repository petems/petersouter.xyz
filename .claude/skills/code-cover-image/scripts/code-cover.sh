#!/usr/bin/env bash
# Render a code snippet as a Carbon-style image (code window on a gradient).
#
# Usage: code-cover.sh SNIPPET_FILE OUTPUT_PNG [-l LANG] [-g GRADIENT] [-w WIDTH]
#
# Needs: freeze (charmbracelet/freeze), uv (for Pillow via uvx) and timeout
# (GNU coreutils: timeout or gtimeout).
set -euo pipefail

usage() { sed -n 2,7p "$0" | sed 's/^# \{0,1\}//'; exit 2; }
[[ $# -ge 2 ]] || usage
snippet=$1 output=$2; shift 2
lang="" grad="sunset" width=1800
while getopts "l:g:w:" opt; do
  case $opt in
    l) lang=$OPTARG ;; g) grad=$OPTARG ;; w) width=$OPTARG ;;
    *) usage ;;
  esac
done

command -v freeze >/dev/null || { echo "freeze not found: brew install charmbracelet/tap/freeze" >&2; exit 3; }
command -v uvx >/dev/null || { echo "uvx not found: brew install uv" >&2; exit 3; }
timeout_bin=$(command -v timeout || command -v gtimeout) \
  || { echo "timeout not found: brew install coreutils" >&2; exit 3; }
[[ -f $snippet ]] || { echo "snippet not found: $snippet" >&2; exit 2; }

here=$(cd "$(dirname "$0")" && pwd)
snippet=$(cd "$(dirname "$snippet")" && pwd)/$(basename "$snippet")
out_dir=$(mkdir -p "$(dirname "$output")" && cd "$(dirname "$output")" && pwd)
output=$out_dir/$(basename "$output")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

lang_args=()
[[ -n $lang ]] && lang_args=(-l "$lang")

# ${arr[@]+...}: an empty array trips set -u on Bash < 4.4 (macOS /bin/bash).
# Menlo has no ligatures (JetBrains Mono turns != into a single glyph, and
# freeze's --font.ligatures flag does not turn that off).
# </dev/null matters: without a TTY, freeze waits on stdin forever.
# Dracula only: the window background below is Dracula's, so another theme
# would sit on a mismatched panel.
# -m 0: freeze's margin is transparent, so the backdrop is added by compose.py.
"$timeout_bin" 60 freeze "$snippet" ${lang_args[@]+"${lang_args[@]}"} -t dracula --window \
  -b "#282a36" -m 0 -p 30,40 -r 10 \
  --font.family "Menlo" --font.size 15 --line-height 1.45 \
  -o "$tmp/window.png" </dev/null >/dev/null

# Run from the temp dir with -I so nothing near the snippet gets imported.
cd "$tmp"
"$timeout_bin" 120 uvx --quiet --with pillow python -I "$here/compose.py" \
  "$tmp/window.png" "$output" --gradient "$grad" --width "$width" </dev/null
