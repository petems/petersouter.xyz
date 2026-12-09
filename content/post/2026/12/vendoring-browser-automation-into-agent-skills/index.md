+++
author = "Peter Souter"
categories = ["Tech"]
date = 2026-12-08T16:45:00Z
description = "Why I moved my bill-downloading agent skills off scripted Chrome DevTools MCP calls and onto small bundled Patchright CLIs, and how I actually use them: me doing the MFA, the agent doing the boring bit."
draft = true
slug = "vendoring-browser-automation-into-agent-skills"
tags = ["AI", "Claude Code", "Agent Skills", "Playwright", "Patchright", "Automation", "MCP"]
title = "Vendoring Browser Automation Into My Agent Skills"
keywords = ["agent skills", "claude code skills", "patchright", "playwright", "chrome devtools mcp", "browser automation", "expenses automation"]

[cover]
image = "cover-check-auth-body.png"
alt = "A syntax-highlighted Python function, check_auth_body, from three-bill's contract.py, shown in a dark code window on a purple-to-orange gradient."
caption = "The fail-closed My3 session check, now a tested Python function instead of a JavaScript snippet in a Markdown file."
+++

Every month there's a little pile of admin I have to get through. Download the broadband bill from Hyperoptic. Download the phone bill from Three. Grab the Peloton membership receipt. Then file the lot as expense claims before the claim window closes. None of it is hard, all of it is tedious, and it's exactly the kind of thing I'd let slide for three months and then have to do in one grumpy evening.

So naturally, I spent far more time automating it than it would have taken to just do it. This post is about the second go at that automation, why the first one was a bit of a mess, and the slightly unglamorous way I actually use it.

<!--more-->

## Background: Skills That Drive a Browser

I've [mentioned before]({{< relref "post/2026/04/april-update-gardens-grass-and-big-fish/index.md" >}}) that I've been leaning on Claude Code's [Skills](https://docs.anthropic.com/en/docs/claude-code/skills) feature for blog chores. My generalist ones live in [petems/petems-skills](https://github.com/petems/petems-skills), and back in March I added a couple for bill downloads: [three-phone-bill-download-petems](https://github.com/petems/petems-skills/tree/master/skills/three-phone-bill-download-petems) and [hyperoptic-bill-download-petems](https://github.com/petems/petems-skills/tree/master/skills/hyperoptic-bill-download-petems), with a Peloton one following later.

The obvious tool at the time was Google's [Chrome DevTools MCP](https://github.com/ChromeDevTools/chrome-devtools-mcp). It gives an agent a live Chrome to drive: navigate, snapshot the page, click things, run some JavaScript, list network requests. Point the agent at a website, write a skill that says "go here, click that, download this", and off you go.

And honestly? It worked! For a while.

## The Old Approach: A Very Long Script for the Model to Follow

The problem is what a skill like that turns into after a few months of real use. Here's roughly what the Three skill looked like before I rewrote it. The frontmatter alone was a list of eleven `mcp__chrome-devtools__*` tools, and then came the steps:

1. Navigate to the login page, take a snapshot
2. Dismiss the cookie banner
3. Look for "Good morning" or "Account Number" to decide if I'm logged in
4. If not, ask me to log in and `wait_for` up to two minutes
5. Check the origin, because after login the tab sometimes sits on `auth.three.co.uk` instead of `www.three.co.uk`
6. Navigate to `/account`, because the landing page after Auth0 doesn't populate the customer ID (it literally reads back as the string `"undefined"`)
7. Run a JavaScript snippet to confirm the backend session isn't anonymous
8. Run another snippet to dig the customer ID out of a double-encoded redux-persist blob in `sessionStorage`
9. Run another snippet, with the customer ID pasted in where it says `REPLACE_WITH_CUID`, to call the seed and list-bills APIs

...and it kept going from there. The SKILL.md was nearly 500 lines. The Peloton one was 640.

A lot of that was hard-won knowledge, and I'm not knocking the knowledge. Three redesigned their portal in early 2026 and the old page-scraping flow broke, so in May I switched it to calling their JSON API directly. That was a much better idea, but it meant the skill was now full of inline JS with comments like "`bills[i].month` is **not** a calendar month" and "`financialAccount` is an **array**". Every one of those was a bug I'd hit for real.

But think about what's happening at runtime. Every single month, the model reads this giant document and re-performs it step by step, copying JavaScript into `evaluate_script` calls and substituting values into placeholders. A few things kept biting me:

- **No Real Tests:** All the logic lived in Markdown. I could review it, but I couldn't unit test "derive the month from `billCloseDate`, not from `month`". The tests were me, running it live, once a month.
- **Duplication:** The login-wait dance, the cookie banner, the PDF verification, the error handling. Every skill had its own slightly different copy of the same stuff, slowly drifting apart.
- **Browser Plumbing:** The MCP wants a Chrome with a remote debugging port and its own profile, and every skill had a section on what to do when it said "The browser is already running" (go and find the stale `SingletonLock` and kill the right process, not your normal Chrome!).
- **Tokens in the Context:** Session tokens and API responses flowed straight through the model's context, because that's where the `fetch` results came back to.
- **Placeholders Are a Trap:** There was an entire paragraph explaining how to substitute the customer ID with `JSON.stringify` so a malformed value couldn't break out of the string literal. If you need that paragraph, you probably shouldn't be asking a language model to do string templating on every run.

Peloton was the worst. It needed a second headless Chrome to print the receipt to PDF, plus a temp-file clean-up protocol. That's a lot of moving parts for "get me a receipt".

## The New Approach: Vendor a Little CLI Into Each Skill

In November I [moved all three skills](https://github.com/petems/petems-skills/pull/19) onto a different model. Each skill now bundles its own small Python CLI, built on [Patchright](https://github.com/Kaliiiiiiiiii-Vinyzu/patchright-python). Patchright is a drop-in fork of Playwright (Chromium only) that's patched to be less obviously an automated browser, which matters more than you'd think on sites with fussy login flows.

So the Three skill ships a `three-bill` command:

```bash
uv tool install --editable skills/three-phone-bill-download-petems/three-bill
three-bill install-browser
three-bill login
three-bill download --latest --out '~/Desktop'
```

On success it prints one JSON document on stdout (path, month, amount, account number) and that's it. On failure it prints JSON on stderr and exits with a code that means something specific:

| Exit | Meaning | What the skill does |
| ---- | ------- | ------------------- |
| 3 | Not logged in | Ask me to run `three-bill login` |
| 4 | Profile busy | Wait and retry, never delete lock files |
| 5 | The site's API changed shape | Report it, with redacted diagnostics |
| 6 | That bill doesn't exist | Show what does exist, ask me |
| 10 | File already exists | Ask before overwriting |

There are a few more, but you get the idea. The SKILL.md went from 498 lines to 214, and its `allowed-tools` went from eleven browser tools down to two: `Bash` and `Read`. The model's job is now "run the command, branch on the exit code, then read the PDF and check it's actually the right bill". That's a job it's genuinely good at.

All the fiddly site knowledge moved into a `contract.py` per tool: pure functions for URLs, response shapes and identifier formats, with proper unit tests. The site module just moves data between the browser and the contract. And the end-to-end tests run against a little local fake of each site, so nothing in the test suite ever touches the real Three or Hyperoptic.

### Sharing the Boring Bits

The first Three CLI proved the idea, but about 570 of its lines turned out to be generic. Copying that into each skill would've just rebuilt my duplication problem in Python instead of Markdown, so the generic parts became [`packages/skill-browser`](https://github.com/petems/petems-skills/tree/master/packages/skill-browser):

- One persistent browser profile per tool at `~/.<tool>/profile`, never my everyday Chrome
- An `flock` lease on that profile, released only once the browser close is confirmed
- The human login loop (more on that below)
- Typed errors with one exit code per failure class
- Redacted network logs for diagnostics: paths with IDs swapped out, status codes, no bodies, tokens or cookies
- Atomic, `0600` file writes that refuse to overwrite unless told to

This is where the "vendored" bit comes in. Each CLI depends on `skill-browser` by a git URL pinned to a tag, so if someone installs just one skill with `npx skills add petems/petems-skills@three-phone-bill-download-petems`, it still pulls in everything it needs. Inside the repo, a uv workspace overrides that with the local copy, so I can change both at once. A GitHub Action tags a new `skill-browser-v*` release whenever the version gets bumped on `master`.

Across the shared package and the three CLIs that's 304 tests, which is 304 more than the Markdown version had.

## How I Actually Use It: Not Left to Its Own Devices

Here's the bit that I think gets lost in a lot of the agent hype. This isn't some autonomous thing running on a cron job at 3am, logging into my accounts and filing claims while I sleep. I don't want that, and frankly most of these sites wouldn't let it happen anyway.

Every one of these accounts has some flavour of MFA: an SMS code, an email link, an identity provider bounce. Three's session lasts about 20 minutes after a sign-in. So the realistic flow is:

1. Once a month, when the bills are in, I kick off the skills
2. The first CLI exits 3 because the session has expired
3. The skill asks me to run `! three-bill login` (the `!` prefix runs it straight in the Claude Code session)
4. A browser window opens on that tool's dedicated profile, I sign in and do the MFA dance myself
5. The CLI waits until it sees a signed-in page on three polls in a row (so a dashboard flashing mid-redirect doesn't count), then exits
6. The skill re-runs the download, reads the PDF, and checks the bill date, amount and account number match what the API said

The skill never sees my password. It's not allowed to type, ask for or handle credentials, and that's written into the repo's rules rather than being something I hope the model remembers.

What I get out of this isn't autonomy, it's **consistency**. The same steps, the same checks, the same file naming, every month. My part is maybe a minute of logging in and tapping a code. Then I can work through the whole backlog in one sitting: bills downloaded and verified, then straight into filing the expense claims with the right PDFs attached. The bit that used to make me put it off (remembering where each site hides its bills, which month is which, did I already file October?) is gone.

It's less "AI agent" and more "a runbook that executes itself and tells me when it needs a human". Which, as an ex-sysadmin who's written plenty of runbooks nobody read, I'm quite happy with.

## So Is the Chrome DevTools MCP Dead to Me?

Not at all! It's just in a different job now. The repo's rules say the MCP is for **investigation only**:

- Exploring a new site before I write its `contract.py`
- Working out what changed when a CLI exits 5 because the site moved its API around

Poking around a live site, watching network requests and trying out bits of JavaScript is where an agent with a real browser is brilliant. What it's not great at is being the runtime for something you want to happen the same way every month. You learn with the MCP, then write what you learned into tested code and `references/`.

I'll admit not everything's moved over yet. My expense-filing skill is still a long list of DevTools MCP steps, preflight checks for a remote-debugging Chrome and all. It's next on the list.

## Gotchas I Hit Along the Way

A few things that would've been miserable to debug as Markdown instructions:

- **Anonymous Sessions That Look Logged In:** Three's Auth0 login can succeed while the backend session stays anonymous (usually if the browser got killed mid-flow). The header says "My3 account", the API says no. The CLI only accepts a literal `isAnonymous === false` and fails closed on anything else.
- **Chromium Drops Session Cookies on Exit:** Some sites set cookies with no expiry. A persistent profile doesn't keep them between runs, so `skill-browser` has an opt-in to carry them across in a `0600` file.
- **Downloads Folder Polling Is Fragile:** The old Hyperoptic skill watched `~/Downloads` for a new PDF to appear. The CLI takes the file straight from the browser's download event instead.
- **You Don't Need a Second Browser to Make a PDF:** Peloton's receipt is an HTML page. Playwright's `page.pdf()` does the job without spinning up another Chrome and cleaning up temp files after it.
- **Don't Let Anything Overwrite Your Records:** If a re-run finds a file with the same name already there, the CLI refuses and exits 10, and the skill has to ask me. A bill I've already filed is a record, and I'd rather not find out it got silently replaced.

## Wrap-Up

The pattern I've landed on is pretty simple: if a skill needs to log in to a website and fetch something, the browser driving goes in a small bundled CLI with tests, and the skill just runs it and checks the result. The model does what models are good at (reading a PDF and spotting that the dates don't match), the code does what code is good at (doing the same thing exactly the same way every time), and I do the one bit neither of them should: proving I'm me.

If you want to nick the approach, [`packages/skill-browser/README.md`](https://github.com/petems/petems-skills/blob/master/packages/skill-browser/README.md) has a step-by-step for building a new browser skill on it. And if you've found a nicer way of handling the MFA-in-the-loop problem, I'd love to hear about it, because "I'll just do it myself once a month" is a very human solution to an automation problem.
