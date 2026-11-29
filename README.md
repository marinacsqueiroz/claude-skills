<div align="center">

# 🧩 claude-skills

**A self-governing workspace for building, versioning and shipping Claude skills as a team.**

Anyone can create a skill. Nobody can change what isn't theirs. Everything else is automated.

[![Claude Skills](https://img.shields.io/badge/Claude-Skills-D97757?logo=anthropic&logoColor=white)](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview)
[![GitHub Actions](https://img.shields.io/badge/CI-GitHub_Actions-2088FF?logo=githubactions&logoColor=white)](.github/workflows)
[![PowerShell](https://img.shields.io/badge/PowerShell-7-5391FE?logo=powershell&logoColor=white)](scripts)
[![Python](https://img.shields.io/badge/Python-3-3776AB?logo=python&logoColor=white)](scripts/build.py)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

🇩🇪 [Deutsche Version](README.de.md)

</div>

---

## The problem

[Claude skills](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview) are folders of instructions, scripts and templates that Claude loads when a request matches them. They are easy to write, and that is the problem: once a team starts using them, skills end up living on individual laptops, copied between chats, edited by whoever touched them last, with no owner, no version and no review. One bad edit to a skill that writes SQL or a report is enough to produce wrong numbers that people act on.

## The solution

This repository turns skills into **owned, validated, versioned artifacts**, with almost no process overhead:

- 🧑‍💻 **One owner per skill**, declared in the skill itself and enforced by CI.
- 🛡️ **A tamper-proof PR guard**: you can add new skills freely and change your own, but a PR that touches someone else's skill is blocked.
- ⚡ **Zero-wait merges**: a PR that stays inside your own skill and passes the checks is merged automatically. No reviewer needed.
- 🤖 **Meta-skills that do the work**: Claude itself creates, edits and imports skills for you, from idea to merged PR.
- 📦 **One-click install**: every build produces a `.zip` and a `.skill` file that installs straight from the Claude chat.
- 🔁 **Portable by design**: the repository address is a single config value, so the whole framework moves to another repo by changing one file.

## How it works

```mermaid
flowchart LR
    A["💬 'Make me a skill'"] --> B["skill-builder<br/>(Claude)"]
    B --> C["skills/my-skill/<br/>+ validate + build"]
    C --> D["Pull request"]
    D --> G{"guard<br/>(runs from main)"}
    D --> K{"check<br/>(validate-skill)"}
    G -- "only own skills" --> M["✅ auto-merge"]
    K -- "valid" --> M
    G -- "touches someone<br/>else's skill" --> X["⛔ blocked"]
    M --> Z["📦 .skill → Save skill<br/>in Claude"]
```

| Step | What happens |
|---|---|
| **Create** | You ask Claude for a skill. `skill-builder` asks a few questions, writes the `SKILL.md` and makes you its owner. |
| **Validate** | `validate-skill` checks the frontmatter, the name, the description (the part that decides when the skill triggers), the owner, the version, broken links and possible secrets. |
| **Guard** | `guard` reads who opened the PR and which files it touches, and compares that with the owners on `main`. |
| **Merge** | If the PR only touches the author's own skills and both checks pass, GitHub merges it. Anything else waits for an admin. |
| **Install** | The build produces `dist/<skill>.skill`. Sent in a Claude chat, its card shows a **Save skill** button. |

## The meta-skills

Three skills ship with the repo. They are skills about skills: install them and Claude runs the whole workflow for you, including git, the PR and waiting for the merge.

| Skill | Use it when you say... | What it does |
|---|---|---|
| [`skill-builder`](skills/skill-builder/SKILL.md) | *"make me a skill that..."*, *"build the zip"*, *"my skill doesn't trigger"* | Takes an idea to a merged skill: intent, name, owner, `SKILL.md`, tests with realistic prompts, zip, install, PR. Ships with [best practices](skills/skill-builder/references/best-practices.md) and a [template](skills/skill-builder/references/skill-template.md). |
| [`skill-editor`](skills/skill-editor/SKILL.md) | *"update skill X"*, *"fix the description of X"*, *"hand the skill over to..."* | Changes an existing skill only after confirming you own it, bumps the version by semver, tests the behavior and opens the PR. |
| [`skill-importer`](skills/skill-importer/SKILL.md) | *"save my skill to GitHub"*, *"this skill isn't in the repo"* | Finds a skill installed only on your machine, refuses vendor skills, scans for secrets, fixes what validation needs and opens the PR. |

Each one works in a local terminal, in Claude Desktop and in a cloud session, and says which route it is taking. When something fails, it reports the exact error and says "this is NOT on GitHub yet" instead of pretending.

## Quick start

```bash
git clone https://github.com/marinacsqueiroz/claude-skills.git
cd claude-skills
python scripts/build.py          # builds every skill into dist/
```

Then, in Claude: **Settings → Capabilities → Skills → Upload skill** and pick a zip from `dist/` (or click **Save skill** on a `.skill` file in the chat). Ask *"make me a skill that..."* and `skill-builder` takes it from there.

Prefer the command line?

```powershell
.\scripts\new-skill.ps1 -Name my-skill -Owner "First Last"   # scaffold, you are the owner
.\scripts\validate-skill.ps1 my-skill                        # check it
.\scripts\build.ps1 my-skill                                 # zip it
.\scripts\list-skills.ps1                                    # every skill with owner and version
.\scripts\check-owner.ps1 -Skill my-skill                    # may I change this?
```

## Point it at your own repository

The skills never hard-code where they live. The repository is defined once, in [`skills-repo.json`](skills-repo.json):

```json
{
  "owner": "marinacsqueiroz",
  "repo": "claude-skills"
}
```

Skill files use placeholders, and the build fills them in when it makes the zip:

| Placeholder | Becomes |
|---|---|
| `{{REPO_URL}}` | `https://github.com/<owner>/<repo>` |
| `{{REPO_SLUG}}` | `<owner>/<repo>` |
| `{{REPO_NAME}}` | `<repo>` |

To run the framework in a fork or a company repo, change those two values and rebuild. `{{!REPO_URL}}` (with `!`) renders as the literal placeholder, for text that explains them, and the validator warns if anyone writes the URL by hand.

## Who may change what

> **Everyone can create skills. Nobody changes what is not theirs.**

| You want to... | Result |
|---|---|
| Add a **new skill** | ✅ Allowed for anyone. You must declare yourself as owner. Auto-merged when the checks pass. |
| Change a skill you **own** | ✅ Allowed. Auto-merged when the checks pass. |
| Change a skill **owned by someone else**, or with no owner | ⛔ Blocked. Ask the owner, or create your own variation under a new name. |
| Change scripts, workflows or docs | 🔐 Admins only, listed in [`.github/skill-admins.txt`](.github/skill-admins.txt). |

### Security design

The guard is the trust boundary, so it is built so that a PR cannot argue its way past it:

- **It runs from `main`, not from the PR.** [`skills-guard.yml`](.github/workflows/skills-guard.yml) uses `pull_request_target` and checks out the base commit, so a PR that edits the guard changes nothing until it is merged.
- **It never executes PR code.** It lists the changed files through the GitHub API and reads the PR's `SKILL.md` as plain data.
- **Ownership is read from `main`.** Editing `owner_github` in a branch does not make you the owner. Handing over a skill counts as changing it, so only the current owner can do it.
- **New skills must be owned by their author**, so nobody can create a skill in someone else's name.
- **Least privilege.** The guard job is read-only. Only the separate auto-merge job gets write access, and the ruleset still requires `guard` and `check`.
- **Secret scanning** on import and validation catches JWTs, `sk-` keys, service-role tokens and private keys before they reach git.

## Repository layout

```
claude-skills/
├── skills-repo.json              ← the one place the repo address lives
├── skills/
│   ├── skill-builder/            create a skill (+ best practices, template)
│   ├── skill-editor/             change a skill you own
│   └── skill-importer/           bring an installed skill into the repo
├── scripts/
│   ├── build.py / build.ps1      zip + .skill, fills in the placeholders
│   ├── validate-skill.ps1        frontmatter, owner, version, links, secrets
│   ├── new-skill.ps1             scaffold with you as owner
│   ├── import-skill.ps1          find installed skills (Windows, macOS, Claude Code)
│   ├── check-owner.ps1           "may I change this?" (exit 0 / 3 / 4)
│   ├── guard-pr.ps1              the PR guard used by CI
│   ├── list-skills.ps1           table of skills, owners and versions
│   └── repo-config.ps1           shared config reader
└── .github/
    ├── workflows/skills-guard.yml
    ├── workflows/skills-check.yml
    └── skill-admins.txt
```

## Setting up the guard (one time)

Without these settings the guard reports but does not block.

1. **Settings → General → Pull Requests** → tick **Allow auto-merge**.
2. Open one PR so `guard` and `check` run once. They only appear in the ruleset list after that.
3. **Settings → Rules → Rulesets → New branch ruleset**:
   - Name `main protection`, Enforcement **Active**, Target **Include default branch**.
   - Bypass list: yourself (or the Repository admin role), mode **For pull requests only**.
   - Rules: **Restrict deletions**, **Block force pushes**, **Require a pull request before merging** (0 approvals, no Code Owners review), **Require status checks to pass** with `guard` and `check`.
4. List the admins' GitHub usernames in `.github/skill-admins.txt`.

## Conventions

- **Languages:** English for logic, scripts, commits and PRs. German only in trigger phrases, German output templates and `README.de.md`. The two READMEs stay in sync.
- **Names** are `kebab-case`, and the folder name equals the frontmatter `name`.
- **Frontmatter:** `name` and `description` at the top, `version`, `owner` and `owner_github` under `metadata:`.
- **Versions** follow semver: patch for wording, minor for new behavior, major for a changed output format.
- **Never commit** `.zip` or `.skill` files. `dist/` is generated.
- **Python** scripts use the standard library only.

---

<div align="center">

Built by [Marina Lucchesi](https://github.com/marinacsqueiroz) · Skills are run by [Claude](https://claude.ai)

</div>
