# SKILL.md template

Copy this into `skills/<skill-name>/SKILL.md` and fill it in. `scripts/new-skill.ps1` does this for you.

````markdown
---
name: <skill-name>
description: <What it does, in one sentence.> Use this skill whenever <situations>, even if the user only says "<casual phrase 1>", "<casual phrase 2>" or "<phrase in German or Portuguese>".
metadata:
  version: 0.1.0
  owner: <Full Name>
  owner_github: <github-username>
---

# <Skill title>

<One or two sentences: the goal and who it is for.>

## Prerequisites

- <Connector or skill it depends on, or "None">

## Workflow

### 1. <First step>

<What to do and why.>

### 2. <Second step>

<What to do and why.>

## Output format

Use this exact structure:

# <Title>
## <Section>

## Example

**Input:** <a realistic request>
**Output:** <what a good answer looks like>

## Edge cases

- <What to do when X is missing or ambiguous.>
````
