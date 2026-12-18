# Spec 005: Replace go3up with hugo deploy

## Status

Done. Shipped in #132 and #215 (December 2026). See [Outcome](#outcome) and issue #216 for the full summary.

## Summary

Replace the Docker-based `go3up` S3 upload tool with Hugo's built-in `hugo deploy` command, simplifying the CI pipeline and eliminating an external dependency.

## Motivation

The current deployment pipeline uses a Docker container (`petems/go3up`) to upload the built site to S3. Hugo v0.65.0 introduced a built-in `deploy` command that can push directly to S3, GCS, or Azure Blob Storage with differential sync and CloudFront cache invalidation.

**Current approach drawbacks:**
- Requires pulling a Docker image on every deploy
- Relies on a custom Docker image (`petems/go3up`) that must be maintained
- Needs a separate cache file (`.go3up.txt`) managed via GitHub Actions cache
- Adds ~30s overhead for Docker pull/run
- The `.go3up.json` config file is an additional artifact to maintain

**`hugo deploy` advantages:**
- Built into Hugo -- no additional tools needed
- Native S3 differential sync (compares local vs remote by MD5)
- Built-in CloudFront cache invalidation
- Configuration lives in the Hugo config file (single source of truth)
- Safety limit of 256 max deletes by default (prevents accidental wipes)
- Works with the existing OIDC temporary credentials

## Current State

**`.github/workflows/deploy.yml:79-88`:**
```yaml
- name: Upload to S3 using go3up with OIDC credentials
  run: |
    docker run --rm \
      -v $(pwd):/workspace \
      -w /workspace \
      -e AWS_ACCESS_KEY_ID \
      -e AWS_SECRET_ACCESS_KEY \
      -e AWS_SESSION_TOKEN \
      petems/go3up \
      /usr/local/bin/go3up -source="$SOURCE_DIR" -region="$S3_REGION" -bucket="$S3_BUCKET" --verbose
```

**`.go3up.json`** -- separate deployment config
**`.go3up.txt`** -- cache file for incremental uploads (managed via `actions/cache`)

## Proposed Changes

### 1. Add deployment config to Hugo config

```toml
[deployment]
  [[deployment.targets]]
    name = "production"
    URL = "s3://petersouter.xyz?region=eu-west-1"
    # Uncomment and set if you want automatic CDN cache invalidation:
    # cloudFrontDistributionID = "EXXXXXXXXXX"

  # Long-lived static assets: aggressive caching
  [[deployment.matchers]]
    pattern = "^.+\\.(js|css|png|jpg|jpeg|gif|svg|webp|ico|ttf|woff|woff2|eot)$"
    cacheControl = "max-age=31536000, public, immutable"
    gzip = true

  # HTML pages: short cache, always revalidate
  [[deployment.matchers]]
    pattern = "^.+\\.(html)$"
    cacheControl = "max-age=0, must-revalidate, public"
    gzip = true

  # XML/JSON feeds and data: moderate cache
  [[deployment.matchers]]
    pattern = "^.+\\.(xml|json)$"
    cacheControl = "max-age=3600, public"
    gzip = true
```

### 2. Simplify the GitHub Actions workflow

```diff
      - name: Build site
        run: hugo --destination "$SOURCE_DIR" --minify

-     # go3up configuration files (.go3up.json, .go3up.txt) are in repository root
-     # and will be automatically discovered by go3up
-
-     - name: Restore go3up cache
-       uses: actions/cache@v5
-       with:
-         path: .go3up.txt
-         key: go3up-cache-${{ github.sha }}
-         restore-keys: |
-           go3up-cache-
-
      - name: Configure AWS credentials via OIDC
        uses: aws-actions/configure-aws-credentials@v5
        with:
          role-to-assume: ${{ secrets.AWS_ROLE_ARN }}
          aws-region: ${{ env.S3_REGION }}
          role-session-name: github-actions-deploy-${{ github.run_id }}

-     - name: Upload to S3 using go3up with OIDC credentials
-       run: |
-         docker run --rm \
-           -v $(pwd):/workspace \
-           -w /workspace \
-           -e AWS_ACCESS_KEY_ID \
-           -e AWS_SECRET_ACCESS_KEY \
-           -e AWS_SESSION_TOKEN \
-           petems/go3up \
-           /usr/local/bin/go3up -source="$SOURCE_DIR" -region="$S3_REGION" -bucket="$S3_BUCKET" --verbose
-
-     - name: Save go3up cache
-       uses: actions/cache/save@v5
-       if: always()
-       with:
-         path: .go3up.txt
-         key: go3up-cache-${{ github.sha }}
+     - name: Deploy to S3
+       run: hugo deploy  # maxDeletes: 0 in hugo.yaml, so nothing is ever deleted
```

### 3. Clean up go3up artifacts

```bash
rm .go3up.json
# .go3up.txt is in .gitignore (or generated at runtime) -- verify and remove if tracked
```

## Files Affected

| File | Change |
|---|---|
| `hugo.toml` (or `config.toml`) | Add `[deployment]` section |
| `.github/workflows/deploy.yml` | Replace go3up Docker steps with `hugo deploy` |
| `.go3up.json` | Delete |
| `.go3up.txt` | Delete (if tracked) |

## Effort Estimate

Medium -- config changes plus CI workflow update. Should be testable with a `--dryRun` flag first.

## Risks

- **IAM permissions**: The existing OIDC IAM role must have `s3:ListBucket`, `s3:GetObject`, `s3:PutObject`, and `s3:DeleteObject` permissions. `go3up` likely required the same, so this should already be in place.
- **Cache-Control headers**: `go3up` may have been setting different cache headers. The new `deployment.matchers` config should be reviewed to match the desired caching strategy.
- **Max deletes safety**: `hugo deploy` defaults to 256 max deletes per invocation. This site sets `maxDeletes: 0` in `hugo.yaml` because the bucket still serves legacy URLs and images that aren't in the build, and a deleted object can't be recreated from a rebuild. Never pass a positive `--maxDeletes` (or `-1`) against production.
- **CloudFront invalidation**: If not configured, the CDN cache will expire naturally based on TTL. Adding the `cloudFrontDistributionID` requires the IAM role to have `cloudfront:CreateInvalidation` permission.

## Validation

```bash
# Dry run to see what would be uploaded/deleted
hugo deploy --dryRun

# Deploy for real (deletes stay off via maxDeletes: 0 in hugo.yaml;
# don't override it with --maxDeletes)
hugo deploy

# Verify the site is accessible
curl -I https://petersouter.xyz

# Check S3 object metadata (cache-control headers)
aws s3api head-object --bucket petersouter.xyz --key index.html
```

## Outcome

The migration shipped, with some changes from the plan above once it met real-world conditions:

- **Hugo build:** the plan assumed any Hugo binary could run `hugo deploy`. Only `withdeploy` builds can, and `peaceiris/actions-hugo` installs the standard build, so CI runs Hugo's official image (`ghcr.io/gohugoio/hugo`) instead.
- **Deletes:** the plan suggested starting with the default `maxDeletes` of 256 and raising it later. Deletes are off for good (`maxDeletes: 0`), because the bucket still serves legacy URLs and images that aren't in the build.
- **Compression:** text files are uploaded uncompressed so CloudFront can serve Brotli or gzip. Only Markdown and the favicon are gzipped at upload, since CloudFront doesn't compress those types. Images aren't gzipped.
- **Content types:** `hugo.yaml` matchers fix types Hugo gets wrong or leaves out: `sitemap.xml` and `browserconfig.xml` (Hugo labels all `.xml` as RSS), Markdown copies of pages, `security.txt` and the Bluesky `atproto-did` file.
- **Upload safety:** CI uploads in two phases, assets then pages, so a failed asset upload never leaves a page linking to a missing asset. Pages all upload in one phase, so a failure partway through that phase can still leave some pages updated and others not until the next successful run. Runs are serialized in trigger order, and a run skips writing if its commit is no longer the tip of `master`.
- **Header changes:** `hugo deploy` only re-uploads files whose contents changed, so header changes need a manual forced run (`gh workflow run deploy.yml -f force=true`). A push that arrives while a forced run is still queued replaces it, so check the forced run actually ran and re-run it if not. CloudFront can also keep old headers after revalidating unchanged files, which needed a manual invalidation.
- **Security:** the AWS deploy role only trusts `master`, only the deploy job can request a token, and the role has no `s3:DeleteObject`.
- **Checks:** `scripts/check-deploy-headers.sh` checks the headers against a local `file://` deploy on every PR and before each deploy.
- **Related fix:** CloudFront now returns a real 404 status for missing pages (#215).

## References

- [Hugo Deploy Docs](https://gohugo.io/hosting-and-deployment/hugo-deploy/)
- [Hugo deploy with GitHub Actions to AWS](https://capgemini.github.io/development/Using-GitHub-Actions-and-Hugo-Deploy-to-Deploy-to-AWS/)
