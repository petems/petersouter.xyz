# GitHub Actions Workflows

This directory contains GitHub Actions workflows for automated testing and deployment.

## Workflows

### test.yml - Continuous Testing

**Triggers:**
- Push to `master` branch
- Pull requests targeting `master` branch

**What it does:**
1. Checks out the code
2. Sets up Node.js 20 with npm caching
3. Installs dependencies (`npm ci`)
4. Runs Jest tests (`npm test`)
5. Generates coverage report (`npm run test:coverage`)
6. Uploads coverage to Codecov (on master branch pushes)

**Purpose:** Ensures all JavaScript tests pass before code is merged or deployed. This validates the talks page filtering logic works correctly.

### deploy.yml - Production Deployment

**Triggers:**
- Push to `master` branch
- Manual run (`workflow_dispatch`), with an optional "force" re-upload

**What it does:**
1. **Test Job:**
   - Runs Jest tests to ensure code quality
   - Blocks deployment if tests fail

2. **Build and Deploy Job** (runs after test job passes):
   - Checks out code with submodules
   - Builds the site in Hugo's official image (`ghcr.io/gohugoio/hugo:v0.168.0`), which includes the deploy command
   - Checks the S3 headers with `scripts/check-deploy-headers.sh`
   - Splits the build into assets and pages (`scripts/split-deploy-phases.sh`)
   - Skips the rest if the commit is no longer the tip of `master` (a newer run deploys it)
   - Configures AWS credentials via OIDC (only this job can request a token, and AWS only accepts `master`)
   - Uploads changed assets to S3 with `hugo deploy`, then pages only if that succeeded, so a failed asset upload never leaves a page linking to a missing asset (settings in the `deployment` section of `hugo.yaml`)

Runs go one at a time per branch, queued in the order they were triggered (concurrency is set on the whole workflow, not the deploy job, so the order doesn't depend on which run's tests finish first). A running upload is never cancelled; a newer run waits, and replaces any older run that's still waiting, so the newest `master` commit always deploys.

**Manual run:** run the workflow from the Actions tab (or `gh workflow run deploy.yml -f force=true`) with "force" ticked to re-upload every file in the current build. Do this after changing headers in `hugo.yaml`, since `hugo deploy` only re-uploads files whose contents changed. Older files kept in the bucket because deletes are off aren't in the build, so they keep their old headers. Deploys only run from `master`, including manual runs.

**Purpose:** Deploys the website to production (S3/CloudFront) only after tests pass.

### deploy-vercel-preview.yml - Preview Deployments

**Triggers:**
- Pull requests

**What it does:**
- Deploys preview versions of the site to Vercel
- Allows reviewing changes before merging

### calibreapp-image-actions.yml - Image Optimization

**Triggers:**
- Pull requests

**What it does:**
- Runs `calibreapp/image-actions` scoped to files changed in the PR only, so each image is optimised exactly once (when it's introduced).
- Commits the optimised versions back to the PR branch.

**Why there is no scheduled/cron variant:** a previous `compress-images-cron.yml` scanned every image in the repo daily. Because calibreapp always re-encodes (PNGs via different compression heuristics, JPEGs lossily at quality 80), each run found marginal new savings and opened another "Optimised images" PR. Over repeated passes this degraded JPEG quality. Do not reintroduce a repo-wide scheduled run — rely on the PR-scoped flow above.

## Test Configuration

The test workflows use:
- **Node.js 20**: LTS version for stability
- **npm ci**: Clean install for reproducible builds
- **Jest**: JavaScript testing framework
- **Coverage reporting**: Tracks code coverage over time

## Secrets Required

### AWS Deployment
- `AWS_ROLE_ARN`: IAM role ARN for OIDC authentication to AWS
  - Example: `arn:aws:iam::ACCOUNT_ID:role/petersouter-website-github-actions-role`
  - Configured in repository secrets

### Optional
- `CODECOV_TOKEN`: Token for uploading coverage reports to Codecov
  - Only needed if Codecov is configured
  - Coverage upload continues even if this fails

## Testing Locally

You can run the same tests that CI runs:

```bash
# Install dependencies
npm ci

# Run tests
npm test

# Run tests with coverage
npm run test:coverage

# Run tests in watch mode (development)
npm run test:watch
```

## Debugging Failed Workflows

### Test Failures

1. Check the "Run Jest tests" step output in the Actions tab
2. Look for which specific test failed
3. Run the test locally: `npm test`
4. Fix the issue and push again

### Deployment Failures

1. Check if tests passed (they run first)
2. Check AWS credentials are valid
3. Check S3 bucket permissions
4. Review the `hugo deploy` output in the "Deploy assets to S3" and "Deploy pages to S3" steps. "Skipping N deletes" in the pages step is expected.
5. If the run says it skipped the deploy because master moved on, the newer commit's run deploys instead

## CI Best Practices

✅ **Tests run on every PR** - Catches issues early
✅ **Tests block deployment** - Prevents broken code in production
✅ **Fast feedback** - Tests complete in ~30 seconds
✅ **Cached dependencies** - npm packages cached for speed
✅ **Coverage tracking** - Monitors test coverage over time

## Adding New Tests

When you add new JavaScript functionality:

1. Write tests in `tests/` directory
2. Run tests locally: `npm test`
3. Create a pull request
4. CI will automatically run tests
5. Tests must pass before merging
6. Deployment to production runs tests again as final check

## Workflow Dependencies

```
test.yml (PR/Push)
   ↓
deploy.yml (Master only)
   ├─→ test (job)
   └─→ build-and-deploy (job, needs: test)
```

The `deploy.yml` workflow ensures tests pass before deploying, providing two layers of protection:
1. Tests run on PRs before merging
2. Tests run again before production deployment

## Status Badges

You can add status badges to your README:

```markdown
![Tests](https://github.com/petems/petersouter.xyz/workflows/Run%20Tests/badge.svg)
![Deploy](https://github.com/petems/petersouter.xyz/workflows/Deploy%20to%20S3/badge.svg)
```

## Monitoring

- **GitHub Actions tab**: View all workflow runs
- **Pull request checks**: See test status on PRs
- **Email notifications**: Get notified of failures (configure in GitHub settings)
- **Codecov dashboard**: Track coverage trends over time
