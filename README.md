# claude-skills

🇩🇪 [Deutsche Version](README.de.md)

A repository for building, versioning and sharing Claude skills, with an owner for every skill and a GitHub guard that keeps people from changing what is not theirs.

A skill is a folder with a `SKILL.md` file (and optionally scripts, templates and references). In Claude chat it is activated automatically when a request matches the `description` in the `SKILL.md`. No command is needed.

## Point it at your repository

The skills and scripts never name the repository directly. They read it from **`skills-repo.json`** at the repo root:

```json
{
  "owner": "marinacsqueiroz",
  "repo": "claude-skills"
}
```

To use this framework in another repository (a fork, your company's repo), change these two values and rebuild the zips. Nothing else needs to change.

In skill files the repository is written as a placeholder, which the build replaces when it makes the zip:

| Placeholder | Becomes |
|---|---|
| `{{REPO_URL}}` | `https://github.com/<owner>/<repo>` |
| `{{REPO_SLUG}}` | `<owner>/<repo>` |
| `{{REPO_NAME}}` | `<repo>` |

Write `{{!REPO_URL}}` (with `!`) where the text should show the placeholder itself instead of its value, for example in a rule that explains the placeholders. `validate-skill.ps1` warns if a skill writes the repo URL by hand.

## Skills

Skills live in [`skills/`](skills). List them with their owner and version:

```powershell
.\scripts\list-skills.ps1
```

| Skill | What it does |
|---|---|
| `skill-builder` | Guides you from an idea to a new skill: name, owner, `SKILL.md`, validation, zip, install, PR. |
| `skill-editor` | Changes an existing skill, but only after checking that you are its owner. Validates, bumps the version, rebuilds and opens the PR. |
| `skill-importer` | Copies a skill that is installed only in your Claude into the repo, cleans it up so it passes validation, checks for secrets and opens the PR. |

Each skill documents its own trigger, prerequisites and output in its `SKILL.md`. The list is generated from the `SKILL.md` files on purpose: anyone can add a skill without editing a shared file.

**Owner** is one person, never a team. The owner is set in `metadata.owner` (name) and `metadata.owner_github` (GitHub username) in the `SKILL.md`. The owner keeps the skill working when data or tools change and answers questions.

## Who may change what

**Everyone can create skills. Nobody changes what is not theirs.**

| You want to... | Result |
|---|---|
| Add a **new skill** (`skills/<new-name>/`) | Allowed for anyone. You become its owner, and the PR is merged automatically once the checks pass. |
| Change a skill you **own** | Allowed. Merged automatically once the checks pass. |
| Change a skill **owned by someone else**, or a skill with no owner | Blocked. Ask the owner, or create a separate skill with a new name. |
| Change scripts, workflows, docs or settings (anything outside `skills/<name>/`) | Admins only, listed in `.github/skill-admins.txt`. |

How it works:

- The owner is `metadata.owner_github` in the `SKILL.md`. A new skill must declare its creator as owner, so nobody can create a skill in someone else's name.
- `.github/workflows/skills-guard.yml` runs `scripts/guard-pr.ps1` on every PR. It uses `pull_request_target`, so it runs the version on `main`: a PR cannot edit its own guard. It reads the list of changed files through the GitHub API and never runs code from the PR.
- `.github/workflows/skills-check.yml` validates the skills (`scripts/validate-skill.ps1`).
- A PR that touches only `skills/` and passes `guard` and `check` is merged automatically (GitHub auto-merge). Other PRs wait for an admin.
- `scripts/check-owner.ps1 -Skill <name>` shows who owns a skill and whether that is you. It reads the owner from `main`.
- Changing a skill's owner counts as changing the skill: only the current owner (or an admin) can do it.
- Merged is not installed: a skill reaches Claude only when someone uploads its zip (see "Install").

**One-time GitHub setup (repo admin).** Without it the guard only reports and does not block.

1. Settings → General → Pull Requests → tick **Allow auto-merge**.
2. Merge the PR that adds the two workflows first (or push them to `main`). The checks `guard` and `check` only appear in the ruleset's list after they have run once.
3. Settings → Rules → Rulesets → New branch ruleset:
   - Name `main protection`, Enforcement **Active**, Target branches **Include default branch**.
   - Bypass list: add yourself (or the Repository admin role), mode **For pull requests only**.
   - Rules: tick **Restrict deletions**, **Block force pushes**, **Require a pull request before merging** (required approvals `0`, leave **Require review from Code Owners** unticked), and **Require status checks to pass** with `guard` and `check`.
4. Put the GitHub usernames of the admins in `.github/skill-admins.txt`.

## Create a new skill

The easiest way is to ask the `skill-builder` skill in Claude. It guides you from the idea to an installed zip and opens the PR for you. From the command line:

```powershell
.\scripts\new-skill.ps1 -Name my-skill -Owner "First Last" -OwnerGithub github-username
.\scripts\validate-skill.ps1 my-skill
.\scripts\build.ps1 my-skill
```

Then open a PR that contains only `skills/my-skill/`. If the checks pass, it is merged automatically.

To bring in a skill that only exists in your Claude installation, ask the `skill-importer` skill or run `.\scripts\import-skill.ps1 -List`.

## Install (Claude chat)

1. Build the skill's zip (see below) or download it from Releases.
2. Go to **Claude → Settings → Capabilities → Skills → Upload skill** and upload the `.zip`. If your chat sends a `.skill` file, you can instead click **Save skill** on its file card.
3. If an older version is installed, remove it first, otherwise you test the old version.
4. In the chat, ask for something that matches the skill's `description`.

Always install the zip from `dist/`, never the raw `skills/<name>` folder: only the zip has the placeholders replaced.

## Change a skill

```powershell
git clone https://github.com/marinacsqueiroz/claude-skills.git
cd claude-skills
git checkout -b skill/my-change
```

1. Check who owns it: `.\scripts\check-owner.ps1 -Skill <name>`. If it is not you, stop: ask the owner or create a separate skill.
2. Edit the files in `skills/<name>/`. `SKILL.md` changes behavior; `scripts/`, `templates/` and `schema/` change code and layout.
3. Raise `metadata.version` in the `SKILL.md` frontmatter.
4. Build the zip: `.\scripts\build.ps1 <name>`, or `python scripts/build.py <name>` on any system (no PowerShell needed). The file lands in `dist/<name>.zip`. Without an argument it builds every skill.
5. Reinstall the zip in Claude and test.
6. Open a PR. For your own skill it is merged automatically once the checks pass. Then publish the new zip in Releases.

## Structure

```
claude-skills/
├── skills-repo.json           owner and repo the skills point to
├── skills/
│   ├── skill-builder/
│   ├── skill-editor/
│   ├── skill-importer/
│   └── <one folder per skill>
├── scripts/                   build (.ps1/.py), validate, new, import, list, check-owner, guard-pr, repo-config
├── .github/                   workflows (guard, check) and skill-admins.txt
└── dist/                      generated, not in git
```

## Conventions

- **Languages:** English and German only. Skill logic, scripts, commit messages and PRs are in English. German appears in trigger phrases in the `description`, in output templates for German deliverables (for example `references/de.md`) and in `README.de.md`. Keep `README.md` and `README.de.md` in sync.
- Skill names are `kebab-case`, and the folder name equals the frontmatter `name`.
- Every `SKILL.md` has `name` and `description` at the top, and `version`, `owner` and `owner_github` inside `metadata:`. Other top-level fields may be rejected on upload. The `description` decides when the skill triggers, so write it carefully.
- Never write the repo URL by hand in a skill: use the placeholders above.
- `scripts/validate-skill.ps1` checks all of this, and `build.ps1` runs it before building a zip.
- Never commit `.zip` or `.skill` files. They are generated by `build.ps1` / `build.py`.
- Python scripts use Python 3 with no dependencies beyond `jsonschema`.
