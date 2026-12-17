---
name: code-cover-image
description: "Generate a Carbon-style (carbon.now.sh look) image of a code snippet for a petersouter.xyz blog post: a syntax-highlighted dark code window with traffic-light buttons and a drop shadow on a gradient background, rendered locally. Use whenever the user wants a header, cover, hero or thumbnail image for a post made from code, a 'pretty picture of the code', a 'carbon-style screenshot', or a code image for a tech post. Also adds it to the post's page bundle and [cover] frontmatter."
user-invocable: true
allowed-tools:
  - Bash
  - Read
  - Edit
  - AskUserQuestion
---

# Code Cover Image for petersouter.xyz

Renders a code snippet as a Carbon-style image and wires it in as a blog post's
cover. Everything runs locally with the bundled `scripts/code-cover.sh`. Never
paste code into carbon.now.sh or any other web service: snippets can come from
private repos.

## Example Output

![Example cover: a syntax-highlighted Python function, gradient, from this skill's scripts/compose.py, in a dark Dracula code window with traffic-light buttons on a purple-to-orange sunset gradient.](examples/example-cover.png)

`examples/example-cover.png` was made with this skill's own workflow: lines 28-38
of `scripts/compose.py`, `-l python -g sunset`, default width (1800x918). Use it
as the reference for what a finished cover should look like.

## Prerequisites

- `freeze` (charmbracelet): `command -v freeze`, else `brew install charmbracelet/tap/freeze`
- `uv` (supplies Pillow through `uvx`): `command -v uvx`, else `brew install uv`
- `timeout` (GNU coreutils; macOS doesn't ship it): `command -v timeout || command -v gtimeout`, else `brew install coreutils`

If any is missing, tell the user the install command and stop.

## Steps

### 1. Pick the Post and the Code

Work out which post the image is for (usually the one on the current branch:
`content/post/YYYY/MM/<dir>/index.md`). Read the post if you have not already.

Then choose the code:

- **User gave code or a file:** use that.
- **User pointed at a repo:** prefer public repos, and real source over shell commands. A good
  cover snippet is one function or block (roughly 12-30 lines, under ~90
  characters wide) that the post actually talks about, ideally the gotcha or
  the "aha" bit. Suggest one or two candidates if it is not obvious, and ask.

Rules for the snippet:

- **Verbatim.** Copy lines from the source exactly (`sed -n START,ENDp file`).
  Do not tidy, rename or "improve" the code. Trimming a function's tail is fine
  if the cut is at a natural boundary.
- **Label it.** Add one comment line on top with the repo-relative path, in the
  language's comment syntax (`# three_bill/contract.py`, `// cmd/root.go`).
- **No secrets or personal data.** Scan for tokens, keys, account numbers,
  emails, internal hostnames. If anything turns up, pick another snippet or ask.
- **Cleared for publication.** The image ends up on a public blog (and on PR
  preview deploys before that), so treat it as publishing the code. Check where
  it comes from: `gh repo view --json visibility -q .visibility` in the source
  repo, or the remote URL. If the repo is public, carry on. If it is private,
  internal, a work repo, has no remote, or you can't tell, stop and show the
  user the exact snippet, including the path label, and ask whether that code
  and path are cleared to publish. Only continue on an explicit yes for that
  exact snippet; a scan finding nothing is not clearance. If they change the
  snippet later, ask again.

Make a private scratch directory for this run (never a fixed `/tmp` path, so
runs can't clobber each other and private code isn't left world-readable):

```bash
mktemp -d -t code-cover
```

Shell variables don't persist between tool calls, so note the printed path and
use it literally as `WORK` below. Write the snippet there, not into the repo.
Quote every path, and put the source path in a quoted variable rather than
splicing it into the command, so odd filenames can't be read as shell syntax:

```bash
src='path/to/file.py'
{ echo "# path/to/file.py"; sed -n 128,152p "$src"; } > "WORK/snippet.py"
```

### 2. Render

```bash
"<this skill's base directory>/scripts/code-cover.sh" "WORK/snippet.py" "WORK/cover.png" -l python -g sunset
```

Options:

- `-l LANG`: language for highlighting (`python`, `go`, `ruby`, `bash`, `hcl`, `yaml`, `javascript`...). Always pass it.
- `-g GRADIENT`: `sunset` (default, purple to orange), `ocean`, `forest`, `candy`, `midnight`, `grey` (Carbon's plain default). Pick one that suits the post, or ask if the user cares.
- `-w WIDTH`: final width in px (default 1800). Height follows the snippet.

The theme is always Dracula and the font Menlo. It prints `<path> <W>x<H>` on success.

### 3. Check It Looks Right

Read the PNG with the Read tool and look at it, comparing it with
`examples/example-cover.png` if unsure what "right" looks like. Check:

- No lines cut off or wrapped badly (if they are, shorten the snippet or raise `-w`)
- Operators show as typed: `!=` and `->`, not `≠` and `→`
- The code matches the source

Show the user and offer changes (different snippet, gradient, width) before going on.

### 4. Add It to the Post

Posts are page bundles, so the image goes next to `index.md`. Name it
`cover-<what-the-code-is>.png` in kebab-case (e.g. `cover-check-auth-body.png`).

Before copying anything, check both of these:

- Does the post's frontmatter already have a `[cover]` table?
- Does the destination file already exist?

If either is true, ask the user before going further. Never overwrite an
existing image: if they want to replace the cover, pick a new filename (e.g.
add `-v2`) and point `[cover]` at it, leaving the old file for them to delete.
That way, declining, or changing their mind, leaves the current cover and any
uncommitted edits to it untouched.

Copy with a guard so an existing file is never replaced, and only remove the
scratch directory once the copy has worked:

```bash
dest='content/post/YYYY/MM/<dir>/cover-<short-name>.png'
if [ -e "$dest" ]; then echo "EXISTS, not copied: $dest" >&2; else cp -- "WORK/cover.png" "$dest" && rm -rf -- "WORK"; fi
```

If it prints `EXISTS`, stop and ask as above.

Add or update the `[cover]` table at the end of the TOML frontmatter (just before
the closing `+++`), matching existing posts:

```toml
[cover]
image = "cover-check-auth-body.png"
alt = "A syntax-highlighted Python function, check_auth_body, from three-bill's contract.py, in a dark code window on a purple-to-orange gradient."
caption = "One sentence tying the code to the post."
```

- `alt` describes what is in the image: language, function or file name, the look.
- `caption` is optional; keep it in Peter's voice, British English, no em or en dashes.
- If the post already has a `[cover]`, you should already have asked (see above);
  don't edit it without a yes.

### 5. Verify the Build

```bash
hugo --buildDrafts --quiet
```

Then find the rendered page (the URL comes from the post **title**, not the
`slug` field) and confirm the image is referenced:

```bash
grep -rl 'cover-<short-name>' public/ | head
```

Tell the user the file path, the snippet source, and the preview URL
(`http://localhost:1313/<title-based-path>/` with `hugo server --buildDrafts`).
Do not commit unless asked.

## Gotchas (Already Handled by the Script)

- **freeze hangs without a TTY.** It waits on stdin forever when run from an
  agent; the script feeds it `</dev/null` and wraps it in `timeout`.
- **Ligatures.** JetBrains Mono turns `!=` into `≠`, and freeze's
  `--font.ligatures` flag does not stop it, so the script uses Menlo.
- **Transparent margin.** freeze's `--margin` is transparent (shows as black),
  not a backdrop, so the gradient and shadow are composited with Pillow in
  `scripts/compose.py`.
- **Slow gradients.** A per-pixel loop over a full-size canvas takes minutes;
  `compose.py` draws a tiny gradient and upscales it.
