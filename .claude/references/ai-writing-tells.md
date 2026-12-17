# AI Writing Tells - Self-Review Checklist

Adapted from [Wikipedia: Signs of AI writing](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing), which catalogs patterns statistically overrepresented in LLM output. Last checked against the source in December 2026. Use this as a final pass to catch robotic phrasing that slipped through into blog drafts.

This checklist is **descriptive, not prescriptive**. A few of these patterns appear naturally in good human writing, and the source itself warns that no single sign is proof. The signal is density - one "pivotal" is fine; five AI vocabulary words in two paragraphs is a rewrite.

The tells also shift as models change. Some patterns below are marked as older-model habits: they are less likely to show up in a current draft, but they are still weak writing, so fix them when you see them.

## Personal Style Overrides

A few patterns in this checklist are genuine AI tells, but Peter prefers them in his own writing. These overrides are deliberate - do not "correct" them during drafting or review:

- **Title Case for All Headings (H1, H2, H3).** LLMs overuse Title Case (see Formatting tells below). Peter uses it anyway: it reads cleaner on his site and matches his aesthetic preference. Sentence case is not the house style.
- **Title Case for Bold Prefixes in Headline-Style Bullets.** Bullets of the shape `**Term:** description` use Title Case on the term (Chicago style: capitalize principal words; lowercase articles, short prepositions, coordinating conjunctions). Plain prose bullets keep natural sentence case.
- **Zero Em-Dashes and Zero En-Dashes in Prose.** LLMs overuse em-dashes (see Em dash overuse below). Peter's rule is stricter than the checklist: none at all in published content. Use a hyphen (-), parentheses, a comma, or a colon. Applies even to number ranges (`5-10 minutes`, not `5–10 minutes`). Verbatim quotes from external sources are exempt.

When editing or reviewing Peter's content: do not flag Title Case headings or `**Term:**` bullet prefixes as AI tells. Do flag every em-dash and en-dash as a hard error, stricter than the general "overuse" framing below.

## Overused AI vocabulary

Words that spiked in frequency after 2023. Scan for clusters of these:

> additionally (especially starting a sentence), align with, boasts (meaning "has"), bolstered, crucial, deep dive, delve, emphasizing, enduring, enhance, fostering, garner, highlight (verb), interplay, intricate/intricacies, landscape (abstract), meticulous/meticulously, pivotal, robust, showcase, tapestry (abstract), testament, underscore (verb), valuable, vibrant

The list drifts by model generation. "Delve", "tapestry" and "testament" were the classic 2023-2024 words and have dropped off sharply since. Words reported for the newest models are a weaker, less well-sourced signal, but worth noticing in clusters: challenge, clearer, dependable, echoed, foster, leverage, matters, multifaceted, practical, prioritize, quietly, steady.

One or two in a full post is fine. Co-occurrence is the real tell: a cluster of 3+ in a section means the LLM was on autopilot. Synonyms of these words are not suspect, and literal uses don't count (an underscore character is not "underscore" the verb).

**Blog-specific note:** Tech blog posts are particularly susceptible to "leverage", "robust", "seamless", "cutting-edge", and "best-in-class". These are vendor cliches even without AI involvement, but LLMs reach for them reflexively.

## Inflated significance

LLMs inflate importance with a small repertoire of phrases. Scan for:

- "stands as" / "serves as" / "is a testament to" / "is a reminder of"
- "plays a vital/significant/crucial/pivotal/key role"
- "underscores/highlights its importance"
- "reflects broader trends"
- "marks a shift" / "represents a shift" / "marking/shaping the"
- "watershed moment" / "key turning point" / "focal point"
- "indelible mark"
- "setting the stage for"
- "evolving landscape"
- "deeply rooted"
- "enduring/lasting legacy"
- "has shaped conversations/discussions about"
- "forms part of the wider"
- "this distinction matters because"

Watch for the variant that opens by playing something down ("while a small project...") and then claims it matters anyway.

**The fix:** Say what actually happened. Specific facts beat vague significance. In blog posts, concrete details and real experiences are always more compelling than inflated language.

## Superficial -ing analysis

LLMs tack present participle phrases onto sentences as fake depth:

- "...ensuring a seamless experience"
- "...highlighting its importance"
- "...underscoring the need for"
- "...reflecting broader trends"
- "...contributing to the ecosystem"
- "...fostering a sense of community"
- "...offering valuable insights"

**The fix:** If the -ing clause adds no information the reader didn't already have, cut it. Blog posts should be concise - trailing participle phrases pad length without adding value.

## Vague connection

A newer and now very common tell: linking two things without saying how they relate.

- "in connection with..." / "connected to..."
- "in association with..." / "associated with..."

**The fix:** Say what the relationship is. "I spoke at the conference" beats "I am associated with the conference".

## Promotional language

Words that read like a travel brochure or sales deck. This was a strong tell for 2023-2025 models and is less common in current output, but it's still weak writing:

> breathtaking, stunning, nestled, in the heart of, boasts a, vibrant, rich (figurative), profound, groundbreaking (figurative), renowned, showcasing, exemplifies, commitment to, natural beauty, rich cultural tapestry/heritage

Good blog writing is enthusiastic but specific. "I cut the deploy time from 8 minutes to 45 seconds" beats "this groundbreaking approach delivers a profound improvement in deployment performance."

## Vague authority

LLMs attribute claims to phantom experts. The source marks this as an older-model pattern, but it's worth catching regardless:

- "Industry reports suggest..."
- "Observers have cited..."
- "Experts argue..."
- "Some critics contend..."
- "Several publications have noted..." (when one or none are cited)
- "such as" in front of what is actually the complete list

**The fix:** Name the source or drop the attribution. Link to the actual documentation, blog post, or case study. Readers trust specificity over anonymous authority.

## Hedging disclaimers

Newer models hedge about their own sources in ways that leak into drafts:

- "based on available information"
- "while specific details are limited..."
- "not widely documented"
- "X should be treated as Y rather than Z"
- "the available information does not establish that..."
- "it's important to note that..." (the older-model version)

**The fix:** In a personal blog post, you either know the thing or you say plainly that you don't ("I couldn't find out why"). Cut source-availability hedges entirely.

## Leftover chatbot text and placeholders

Text meant for the person prompting the model, pasted in by mistake:

- "I hope this helps", "Certainly!", "Of course!", "You're absolutely right!"
- "Would you like me to...", "let me know if...", "is there anything else"
- "Here is a draft of..."
- Unfilled placeholders: "[Your Name]", "[Insert link here]", "INSERT_SOURCE_URL_HERE", "2026-XX-XX"

These are unambiguous. Search for square-bracket placeholders and `XX` dates before publishing.

## Link and citation artefacts

- Tracking parameters that reveal where a link came from: `utm_source=chatgpt.com`, `utm_source=openai`, `utm_source=copilot.com`, `referrer=grok.com`. Strip them.
- Leaked citation markup such as `contentReference[oaicite:1]`.
- Links that 404 and aren't in any archive, or that point somewhere unrelated to the claim. Check every link actually opens and supports the sentence it's attached to.

## Formulaic transitions

These transitions read like a five-paragraph essay:

> moreover, furthermore, in addition, on the other hand, in contrast, it's important to note, it is worth mentioning, no discussion would be complete without

A single transition word on its own isn't a tell; a pattern of them is. Good blog writing uses direct transitions or none at all. A line break between topics is often better than a forced connector.

## Negative parallelism overuse

The "not X, it's Y" family:

- "It's not just about X, it's about Y"
- "Not only... but also..."
- "It isn't X - it's Y"
- "No X, no Y, just Z"
- "Y rather than X" (the reversed form, especially common in recent models)

**Nuance:** This pattern works sparingly for genuine emphasis. The tell is when every other paragraph uses it, or when it creates false profundity from obvious contrasts. One instance per post section is the maximum before it becomes a tic.

## Rule of three

LLMs default to grouping things in threes:

- "convenient, efficient, and innovative"
- "keynote sessions, panel discussions, and networking opportunities"

When every list has exactly three items, it's suspicious. Vary the count. Two items is fine. Four is fine. One is fine.

**Blog-specific note:** Lists in blog posts should contain exactly as many items as are relevant - no padding to hit three, no trimming to avoid four.

## Copula avoidance

LLMs replace "is" with fancier verbs. The source marks this as more common in older models, but it still creeps in:

- "serves as" / "stands as" / "functions as" / "operates as" instead of "is"
- "represents" / "marks" instead of "is"
- "boasts" / "features" / "offers" / "maintains" instead of "has"

Sometimes the fancy verb is right. Usually "is" is better. In blog writing, directness builds trust.

## Elegant variation

LLMs use increasingly elaborate synonyms to avoid repeating a word (an older-model habit, but still worth catching):

> the tool - the solution - the platform - the offering - the ecosystem

If you're talking about Hugo, just say Hugo again. If you're talking about Terraform, say Terraform. Readers don't mind repetition of concrete nouns. They notice when you cycle through thesaurus entries.

## Em dash overuse

**Personal override applies - see Personal Style Overrides at the top of this file.** Peter bans em-dashes and en-dashes entirely in his content.

LLMs have historically used em dashes far more than human writers, substituting them for commas, parentheses, and colons in a formulaic, "punched up" style. Some newer models have reportedly been tuned away from em dashes, so the source now treats them as an older sign. That doesn't change the house rule: replace every em-dash (—) and en-dash (–) with one of: a hyphen (-), parentheses, a comma, or a colon. Applies to number ranges too (`5-10 minutes`, not `5–10 minutes`). Verbatim quotes from external sources are exempt.

The flip side to watch for: models that avoid dashes tend to over-correct into choppy prose, with lots of full stops and every sentence a similar medium length. Vary sentence length on purpose.

## Formatting tells

- **Excessive boldface**: bolding every key term mechanically, "key takeaways" style
- **Title Case in Every Heading**: genuine AI tell in most contexts, but Peter's personal override (see top of file) keeps Title Case for all H1/H2/H3 headings and for bold prefixes in headline-style bullets. Do not flag these in his content.
- **Bullet + bold header + colon**: the "**Term:** Description of term" pattern in every list
- **Emoji decoration**: emoji before every section heading or bullet point
- **Wrong heading levels**: a stray H1 in the body, or several H1s in one post
- **Curly quotes in the Markdown source**: pasted “smart quotes” and ’ apostrophes where the rest of the file uses straight ones (Hugo renders curly quotes itself)

**Blog-specific note:** Blog posts should use formatting sparingly. A wall of bold text and bullet points can feel like a product datasheet rather than a personal post. Use formatting to aid scanning, not to decorate.

## Challenges-and-future formula

The rigid "Despite its success, X faces challenges... Despite these challenges, X continues to thrive" sandwich, often under a "Challenges and Legacy" or "Future Outlook" heading. Mentioning challenges is fine; the formula is the tell. If you catch yourself writing "despite" twice in a paragraph, restructure.

## Not reliable signs

Don't flag these on their own: perfect grammar, a bland or a fancy register, an isolated transition word, or a mix of formal and casual tone. Plenty of human writing has all of them.

## How to use this checklist

1. Finish the draft first - don't self-censor while writing
2. Search for the unambiguous ones: placeholders, chatbot phrases, `utm_source=` links, em-dashes and en-dashes
3. Read through once scanning for vocabulary clusters
4. Read through again checking structural patterns (parallelism density, list uniformity, transition formality, hedging)
5. For each hit: Is this a deliberate rhetorical choice, or did the LLM default to it? If you can't articulate why the fancy version is better, use the plain one
6. When in doubt, read it aloud. If it sounds like a press release, rewrite it. If it sounds like something you'd actually say in a conversation, keep it
