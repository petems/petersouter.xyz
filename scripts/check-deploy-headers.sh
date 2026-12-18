#!/bin/sh
# Checks the S3 headers `hugo deploy` would set, without touching AWS.
#
# Builds the site, deploys it to a temporary local folder (a file:// target),
# then reads the metadata Hugo writes next to each file (*.attrs) and checks a
# sample of file types against the matchers in the deployment section of
# hugo.yaml.
#
# Needs a Hugo build that includes deploy ("withdeploy" in `hugo version`).
# Run from the repo root:  sh scripts/check-deploy-headers.sh
set -eu

if ! hugo version | grep -q withdeploy; then
  echo "FAIL: this Hugo build has no deploy command (no 'withdeploy' in 'hugo version')." >&2
  echo "      Install a withdeploy build, or use the ghcr.io/gohugoio/hugo image." >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/target"

cat > "$work/check-target.yaml" <<EOF
publishDir: "$work/public"
deployment:
  targets:
    - name: "check"
      url: "file://$work/target"
EOF

config="hugo.yaml,$work/check-target.yaml"
hugo --quiet --config "$config"
hugo deploy --config "$config" --target check > /dev/null

failures=0

# expect <description> <file> <attribute> <value>
# Attributes: cache_control, content_type, content_encoding
expect() {
  desc=$1 file=$2 attr=$3 value=$4
  attrs="$work/target/$file.attrs"
  if [ -z "$file" ] || [ ! -f "$attrs" ]; then
    echo "FAIL: $desc: no deployed file found (${file:-nothing matched})"
    failures=$((failures + 1))
  elif grep -qF "\"user.$attr\":\"$value\"" "$attrs"; then
    echo "ok:   $desc: $attr = \"$value\""
  else
    actual=$(grep -o "\"user.$attr\":\"[^\"]*\"" "$attrs" || true)
    echo "FAIL: $desc: expected $attr \"$value\", got ${actual:-nothing}"
    failures=$((failures + 1))
  fi
}

# first <find -name pattern>: path (relative to the target) of the first match
first() {
  (cd "$work/target" && find . -name "$1" ! -name '*.attrs' | sed 's|^\./||' | sort | head -n 1)
}

html=index.html
md=$(first index.md)
png=$(first '*.png')
jpg=$(first '*.jpg')
talks_js=$(first 'talks-filter.min.*.js')
css=$(first 'stylesheet.*.css')

# HTML: revalidate every time, left uncompressed for CloudFront to compress
expect "HTML" "$html" cache_control "public, no-cache"
expect "HTML" "$html" content_encoding ""

# Markdown: CloudFront won't compress it, so it's gzipped at upload
expect "Markdown" "$md" content_type "text/markdown; charset=utf-8"
expect "Markdown" "$md" content_encoding "gzip"

# Images: already compressed, so never gzipped
expect "PNG" "$png" cache_control "max-age=604800, public"
expect "PNG" "$png" content_encoding ""
expect "JPG" "$jpg" content_encoding ""

# Fingerprinted assets: cached forever
expect "talks filter JS" "$talks_js" cache_control "max-age=31536000, public, immutable"
expect "stylesheet" "$css" cache_control "max-age=31536000, public, immutable"
expect "stylesheet" "$css" content_encoding ""

# Favicon: CloudFront won't compress image/x-icon
expect "favicon" favicon.ico content_encoding "gzip"

# XML: Hugo labels every .xml file as RSS unless a matcher overrides it
expect "sitemap" sitemap.xml content_type "application/xml"
expect "browserconfig" browserconfig.xml content_type "application/xml"
expect "feed" feed.xml content_type "application/rss+xml"

# Plain text: RFC 9116 requires this exact type for security.txt
expect "security.txt" .well-known/security.txt content_type "text/plain; charset=utf-8"
expect "Bluesky handle" .well-known/atproto-did content_type "text/plain; charset=utf-8"

if [ "$failures" -gt 0 ]; then
  echo "$failures header check(s) failed."
  exit 1
fi
echo "All header checks passed."
