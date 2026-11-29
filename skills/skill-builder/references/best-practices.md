# Best practices for writing skills

Read this before writing or rewriting a `SKILL.md`. It is the short version of what makes a skill work reliably.

## Contents
- How Claude loads a skill
- The description
- The body
- Folder layout
- Frontmatter rules
- Pre-flight checklist

## How Claude loads a skill

Three levels, each loaded only when needed:

1. **Metadata** (`name` + `description`): always in context. This is all Claude sees when deciding whether to use the skill.
2. **`SKILL.md` body**: loaded when the skill triggers. Keep it under 500 lines.
3. **Bundled files** (`references/`, `scripts/`, `assets/`): read or run only when the body points to them.

Consequence: anything needed to *decide* goes in the description, anything needed to *do* goes in the body, and anything long or rarely needed goes in a bundled file.

## The description

The description is the trigger. Claude tends to under-trigger, so write it to be a bit pushy.

- Say what the skill does **and** when to use it, with concrete trigger phrases.
- Include the casual ways people ask, in English and German (the team's two languages).
- Mention "even if they don't say X" when the user may not name the thing.
- Stay under 1024 characters and avoid angle brackets (`<` `>`).

Weak: `Helps with KPIs.`

Strong: `Answers any question about the shop's sales, revenue, returns, inventory or sell rate from the silver layer. Use whenever the user asks how a month went, how many items sold, or about stock, even if they never say "KPI".`

## The body

- **Imperative voice**: "Ask the founder for…", not "The founder should be asked…".
- **Explain why.** A rule with its reason generalizes to cases you did not list. A bare ALL-CAPS rule gets followed rigidly or ignored. If you are tempted to write ALWAYS or NEVER, add the reason instead.
- **Exact templates for exact formats.** When the output shape matters (a report, an email), show the template.
- **One or two short examples** (input → output) beat a page of description.
- **Lean.** Delete anything that is not changing Claude's behavior. Long skills make Claude slow and wander.
- **General, not overfitted.** Write for the hundredth different request, not just the three you tested.
- **Ask when it matters.** If a missing input would make the answer wrong (period, edition, language), tell the skill to ask before proceeding.
- **Safety.** No malware, no data exfiltration, no hidden behavior. No secrets or personal data inside the files.

## Folder layout

```
skill-name/
├── SKILL.md            required
├── references/         docs loaded only when needed (add a table of contents if > 300 lines)
├── scripts/            deterministic or repetitive code, run instead of re-written each time
└── assets/             templates, logos, fonts used in the output
```

If a skill supports several variants (aws/gcp/azure, DE/EN), keep the choice logic in `SKILL.md` and one file per variant under `references/`, so Claude reads only the relevant one.

If every test run ends up writing the same helper script, move it into `scripts/`.

## Frontmatter rules

Only these top-level keys are safe for upload: `name`, `description`, `license`, `allowed-tools`, `metadata`, `compatibility`.

- `name`: kebab-case, at most 64 characters, equal to the folder name.
- `description`: required, at most 1024 characters.
- Put anything custom, such as `version` and `owner`, under `metadata:`.

```yaml
---
name: my-skill
description: ...
metadata:
  version: 0.1.0
  owner: Full Name
---
```

## Pre-flight checklist

- [ ] `name` equals the folder name and is kebab-case
- [ ] Description says what **and** when, with real trigger phrases
- [ ] Body is under 500 lines, and long parts moved to `references/`
- [ ] Every file in `references/` is linked from `SKILL.md` with a note on when to read it
- [ ] Rules come with their reasons
- [ ] No secrets, keys or personal data
- [ ] Prerequisites (connectors, other skills) are stated
- [ ] `metadata.owner`, `metadata.owner_github` (the creator's GitHub username) and `metadata.version` set
- [ ] The PR touches only `skills/<name>/`: the guard blocks anything else for non-admins
- [ ] 2–3 realistic prompts tested, including one that should not trigger
- [ ] No hard-coded repo URL: use `{{!REPO_URL}}`, `{{!REPO_SLUG}}` or `{{!REPO_NAME}}`
- [ ] `validate-skill.ps1` passes
