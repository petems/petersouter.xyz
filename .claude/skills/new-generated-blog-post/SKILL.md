---
name: blog-post-writer
description: "Write a new blog post for petersouter.xyz. Gathers requirements, researches source material, creates the post with correct Hugo frontmatter and site conventions, and verifies the build. Use when the user wants to write, draft, or start a new blog post."
user-invocable: true
---

# Blog Post Writer for petersouter.xyz

## Blog Conventions

- **Site URL**: https://petersouter.xyz/
- **Hugo theme**: PaperMod
- **Post files**: page bundles at `content/post/YYYY/MM/slug/index.md`
- **Image files**: inline images live in the post bundle; cover images go under `static/images/YYYY/MM/`
- **Frontmatter**: TOML (`+++` delimiters, NOT YAML `---`)
- **Permalinks**: `/:title/` (title-based, no dates in URLs)
- **Language**: British English (`en-uk`)

---

## Execution Flow

Work through these steps in order.

---

### Step 0: Gather Requirements

Before starting any work, confirm the following with the user:

1. **Topic**: What is the post about?
2. **Source material** (optional): Reference URLs, documents, notes, GitHub repos
3. **Target keywords** (optional): SEO keywords for discoverability

If the user has already provided this information, proceed directly to Step 1.

---

### Step 1: Determine Category, Slug, and File Path

#### Category Standards

Select a category based on article content. Only use established categories from the blog:

| Category | Applicable Content |
|----------|-------------------|
| **Tech** | Technical posts, tutorials, tools, programming, DevOps |
| **Personal** | Personal reflections, life updates, non-technical |
| **Conference** | Trip reports, event coverage, conference summaries |
| **Meta** | Posts about the blog itself |
| **Blogging** | Posts about the writing process |
| **Career** | Career advice, professional development |
| **Cooking** | Recipes, food-related |
| **Travel** | Travel-related content (can be combined with **Tech**) |

Multiple categories can be combined as an array: `categories = ["Meta", "Blogging"]`

#### File Path

1. Get the current UK date with `TZ=Europe/London date +%Y/%m` (the machine may not be on UK time)
2. Generate a slug: lowercase, hyphenated, descriptive (e.g. `getting-started-with-terraform-modules`)
3. Check for slug collisions: `grep -r '^slug = "your-new-slug"' content/post/` to ensure no existing post uses the same slug
4. Post file: `content/post/YYYY/MM/slug/index.md`
5. Cover image directory (if needed): `static/images/YYYY/MM/`

---

### Step 1.5: Create the Branch

Blog posts always get their own branch, named `feat/blog/<short-slug>`. `<short-slug>` is a shortened, kebab-case version of the post slug chosen in Step 1 — keep it under ~40 characters so the branch name stays readable. Examples: post slug `the-moneyball-problem-love-the-movie-loathe-its-legacy` → branch `feat/blog/moneyball-problem`; post slug `fosdem-2026-highlights` → branch `feat/blog/fosdem-2026`.

**Branch safety checks** — before creating the branch:

1. Check current branch: `git branch --show-current`
2. Check for uncommitted changes: `git status --short`
3. If there are uncommitted changes, **stop and warn the user**. Don't create a branch with dirty state — ask them to commit or stash first.
4. If already on a `feat/blog/*` branch, ask the user if they want to add to the current branch or create a new one.
5. Check the branch name is unused locally: `git rev-parse --verify feat/blog/<short-slug>` should fail.
6. Check the branch name is unused on origin: `git ls-remote --exit-code --heads origin feat/blog/<short-slug>` should fail. If either exists, pick a more specific slug and re-check.

**Create the branch:**

```bash
git checkout master
git pull origin master
git checkout -b feat/blog/<short-slug>
```

---

### Step 2: Research Source Material

#### 2.1 Read User-Provided Material

If the user provided reference links, read them thoroughly using WebFetch. Do not guess based on titles alone. For GitHub links, use the `gh` CLI or access raw content.

#### 2.2 Proactive Research

Always perform the following:

- Use `WebSearch` to find the latest developments and authoritative sources on the topic
- Check for official documentation, best practices, or canonical references
- Search for contrasting viewpoints or common misconceptions
- If the topic involves tools/frameworks, find official docs and GitHub repositories

#### 2.3 Check Existing Posts (for Internal Linking)

Run the following to get the blog's existing article list:

```bash
find content/post/ -name "*.md" | sort
```

Record existing posts for use in adding internal links during Step 3. Look for topical overlap with the new post.

---

### Step 3: Create the Post File

Create the bundle directory and `index.md` directly, as `AGENTS.md` describes.

#### Frontmatter Template (TOML)

```toml
+++
author = "Peter Souter"
categories = ["Tech"]
date = YYYY-MM-DDTHH:MM:SS+HH:MM
description = "A concise SEO description of the post (one sentence)."
draft = true
slug = "post-slug-here"
tags = ["Tag1", "Tag2", "Tag3"]
title = "Post Title Here"
keywords = ["keyword1", "keyword2"]

[cover]
  image = ""
+++
```

Field rules:
- `author` is always `"Peter Souter"`
- `draft` is always `true` (user publishes manually)
- `date` uses ISO 8601 with the UK offset that matches the recorded time: `+01:00` during BST, `+00:00` during GMT. Take the clock time and offset together in UK time, whatever the machine's time zone: `TZ=Europe/London date +%Y-%m-%dT%H:%M:%S%z` prints e.g. `2026-12-17T15:04:05+0000`; add the colon to the offset. Writing BST wall-clock time with `+00:00` (or `Z`) puts the post an hour in the future, so Hugo skips it until then
- `slug` must be unique across all existing posts
- `description` should be filled for SEO, but can be `""` if unclear
- `[cover] image` is `""` if no cover image is provided (see Step 4)

#### Writing Style

Peter's voice is:
- **Conversational and first-person**: Uses "I", "you", personal anecdotes
- **Informal**: Contractions ("I've", "it'd"), colloquialisms, rhetorical questions
- **Honest and self-deprecating**: Admits mistakes, acknowledges limitations
- **British English spelling**: recognised, organised, colour, favourite, humour
- **Link-heavy**: Both internal cross-links to other posts and external references
- **Uses `<!--more-->`**: Place after the first paragraph or opening hook to set the excerpt boundary

#### Content Structure

For technical posts, follow a logical structure:

```text
Opening hook / why this matters
<!--more-->
## Background / Context
## The core content (concepts, tutorial, walkthrough)
## Practical examples or real-world experience
## Gotchas / things I learned the hard way
## Wrap-up
```

For personal/meta posts, a more narrative flow is fine.

#### Linking

- **Internal links**: Link to existing blog posts where relevant using Hugo's `relref` shortcode, e.g., `[link text]({{< relref "post/YYYY/MM/slug/index.md" >}})`
- **External links**: Link to authoritative sources (official docs, GitHub repos, RFCs)
- Use inline markdown links: `[link text](url)`

#### Available Shortcodes

- YouTube: `{{< youtube VIDEO_ID >}}`
- Bluesky: `{{< bluesky link="URL" >}}`
- Standard Hugo shortcodes: `figure`, `gist`, `highlight`

---

### Step 4: Handle Images

No image generation. If the user provides images:

1. Inline images: place them in the post bundle with descriptive kebab-case names and reference by filename: `![descriptive alt text](filename.ext)`
2. Cover image: place it in `static/images/YYYY/MM/` and set `[cover] image = "/images/YYYY/MM/descriptive-name.jpg"`

If no cover image is available, leave `[cover] image` as `""`.

GitHub Actions will automatically optimise images on commit — no manual compression needed.

---

### Step 5: Pre-Publication Check

#### Frontmatter Validation

- [ ] Uses TOML format with `+++` delimiters (NOT `---`)
- [ ] `author = "Peter Souter"` is present
- [ ] `draft = true`
- [ ] `date` is valid ISO 8601 and its offset matches the recorded time (`+01:00` in BST, `+00:00` in GMT)
- [ ] `slug` is unique (no collision with existing posts)
- [ ] `categories` uses established values only
- [ ] Image paths point to real files or are `""`

#### AI Writing Tells

Before finalising, review the draft against `.claude/references/ai-writing-tells.md`. Scan for and eliminate:

- Clusters of AI-overrepresented vocabulary (for example "delve", "crucial", "robust", "leverage", "foster"; the full, current list is in `.claude/references/ai-writing-tells.md`)
- Inflated significance phrases ("stands as a testament", "plays a pivotal role")
- Trailing -ing phrases that add no information ("...ensuring a seamless experience")
- Formulaic transitions ("moreover", "furthermore", "it's important to note")
- Every list having exactly three items: vary the count
- Copula avoidance ("serves as" when "is" is more direct)
- Elegant variation (cycling through synonyms instead of repeating the concrete noun)
- **Peter's overrides (do not flag)**: Title Case on every H1/H2/H3 heading and on bold prefixes of `**Term:** description` bullets. These are intentional.
- **Zero em-dashes, zero en-dashes in prose**: Search the draft's prose for `—` and `–`. Every instance must be replaced with a hyphen (-), parentheses, a comma, or a colon. Number ranges included (`5-10`, not `5–10`). Code blocks and verbatim quotes from external sources are exempt.

The signal is density: one instance is fine; a cluster in a section means rewrite that section in Peter's natural voice.

#### Content Quality

- [ ] `<!--more-->` is present after opening paragraph
- [ ] British English spelling used throughout
- [ ] No AI writing tell clusters (checked against `.claude/references/ai-writing-tells.md`)
- [ ] No em-dashes (—) or en-dashes (–) in prose (code blocks and verbatim quotes exempt)
- [ ] All headings (H1/H2/H3) use Title Case
- [ ] Internal links to existing posts where relevant
- [ ] External links to authoritative sources
- [ ] No broken markdown links or image references
- [ ] Shortcode syntax is correct (if used)

#### Hugo Build Verification

Run build verification:

```bash
hugo --buildDrafts --quiet
```

The post is only considered complete after confirming there are no build errors.

#### Next Steps (suggest to user)

- Preview: `hugo server --buildDrafts` then visit `http://localhost:1313/slug-name/`
- Commit: `git add content/post/YYYY/MM/slug/ static/images/YYYY/MM/` (the latter only if a cover image was added)
- Commit message: `feat(blog): add draft post about [topic]`
- Push: `git push -u origin feat/blog/<short-slug>`
