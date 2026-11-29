---
name: skill-builder
description: Guides anyone through creating, changing, validating, zipping, installing and assigning an owner to a Claude skill in the {{REPO_NAME}} repo. Use this skill whenever the user wants to create a new skill, edit or fix an existing one, build the .zip, install or reinstall a skill in Claude, define or change a skill's owner, or asks how skills work here — even if they only say "make me a skill", "how do I install this skill", "build the zip", "who owns this skill", "new skill", "change skill X", "my skill doesn't trigger", or in German "neue Skill erstellen", "Skill installieren", "Zip bauen", "wem gehört diese Skill", "Skill ändern", "Skill wird nicht ausgelöst".
metadata:
  version: 0.8.0
  owner: Marina Lucchesi
  owner_github: marinacsqueiroz
---

# Skill Builder

Walks the user, step by step, from an idea to an installed skill with a named owner. Every skill in this repo follows the same shape, so anyone can find it, change it and install it later.

## The rule of the repo

**Everyone can create skills. Nobody changes what is not theirs.** A GitHub check (`guard`) enforces it on every pull request:

- A **new skill** (`skills/<new-name>/`) is allowed for anyone. Its `metadata.owner_github` must be the GitHub username of the person who creates it.
- An **existing skill** may be changed only by its owner (`metadata.owner_github` on `main`). A skill with no owner can be changed only by an admin.
- Anything **outside `skills/<name>/`** (scripts, workflows, `README.md`, settings) can be changed only by an admin (`.github/skill-admins.txt`).

A pull request that passes the checks and stays inside `skills/` is merged automatically, so nobody waits for a review. Plan your work around these limits: touch only the folder of the skill you create or own.

## Language

The repo uses English and German only, each with a clear role, so nothing is duplicated or contradicts itself:

- **Talk to the user** in the language they write in (English or German).
- **Write everything in the repo in English**: the body of every `SKILL.md`, script messages, commit messages and PR text. English is the single source of truth for the logic.
- **German appears in two places in a skill**: German trigger phrases in the `description` (so German colleagues trigger the skill) and output templates for deliverables that must be in German (put them in `references/de.md`). Never copy a whole instruction block into both languages, because the two copies drift apart.
- **State the output language in the skill** whenever it produces text for others, for example "answer in the language the user writes in" or "the Business-Angel edition is always German".

Avoid jargon: if you say "frontmatter" or "zip", add a few words of explanation the first time.

## Work in the repo, not beside it

The goal is that the skill ends up in the `{{REPO_NAME}}` repository, on a branch, with a pull request. Do that work yourself whenever you can. Find out how you can reach the repo before step 3, trying these in order and using the first that works:

1. **A local clone is open.** Run `git rev-parse --show-toplevel` and `git remote get-url origin`. If the remote is `github.com/{{REPO_SLUG}}`, use that folder.
2. **No clone, but `git` exists.** Test that git can reach the repo: `git ls-remote {{REPO_URL}}.git`. If it answers, clone it (ask where to put it, suggest `~/{{REPO_NAME}}`). Git can be authorized even when `gh` is not, so a failing `gh auth status` or an invalid `GH_TOKEN` is not a reason to stop: carry on with `git` and see the cloud-session note below for opening the PR. Only if `git ls-remote` fails too, ask the user to run `gh auth login` or to reconnect GitHub in Claude.
3. **A GitHub connector is available** (no local shell). Create the branch, write the files and open the PR through it. The PowerShell scripts will not run there, so apply the checklist in [references/best-practices.md](references/best-practices.md) by hand and say that validation was manual.
4. **None of the above.** Write the full content of each file in code blocks, say where each goes (`skills/<name>/SKILL.md`), and give the commands. Never claim a file, commit or PR exists when it does not.

**In a cloud session** (web or remote chat), `gh` often has an invalid or missing `GH_TOKEN`. That is not a reason to stop. The repo is granted to the session itself: if `{{REPO_NAME}}` is not attached yet, attach it with the session's repo tool (`add_repo`, for `{{REPO_SLUG}}`) and work in the clone it gives you. `git push` uses the session's own credentials, so it does not need `gh`. Open the PR with a GitHub tool of the session if there is one; otherwise push and give the one-click link `{{REPO_URL}}/compare/main...<branch>?expand=1`, and say that the PR is not open yet. If `pwsh` is not installed in the session, the `.ps1` scripts will not run: do the checks by hand and say validation was manual. Without a working `gh` you cannot watch the checks: once the PR is open, tell the user that it merges by itself when `guard` and `check` pass and that they can follow it on the PR page. A session token can also expire during a long session: if `gh` worked earlier and now answers "invalid token", say so plainly and ask the user to start a new session rather than guessing.

Say in one line which route you are using, so the user knows what will happen on their machine.

### Repo placeholders

The files of this skill (and of `skill-editor` and `skill-importer`) do not name the repository directly. They use placeholders that `scripts/build.py` and `scripts/build.ps1` replace with the values in `skills-repo.json` at the repo root when they build the zip:

- `{{!REPO_URL}}`: `https://github.com/<owner>/<repo>`
- `{{!REPO_SLUG}}`: `<owner>/<repo>`
- `{{!REPO_NAME}}`: `<repo>`

When you edit these skills, keep the placeholders and never write the URL by hand, so the same files work in any fork after a one-line change to `skills-repo.json`. A skill you create for the user can use them too, if it needs to name the repo.

### Git rules

These protect a repo that several people share:

- Always work on a branch named `skill/<skill-name>` (new skill) or `skill/<skill-name>-<short-change>` (edit). Never commit to `main`.
- Start from an up-to-date `main`: `git switch main`, `git pull --ff-only`, then `git switch -c <branch>`.
- **Stage only `skills/<skill-name>/`.** Do not edit `README.md`, `scripts/` or `.github/`: the guard blocks the whole PR if it touches anything else, unless the author is an admin. The skills list is generated from the `SKILL.md` files (`scripts/list-skills.ps1`), so there is no README row to add. Never `git add -A` blindly, and never commit `dist/`, `.zip` or `.skill` files.
- **Publishing to GitHub is part of the job.** A request to create or change a skill is a request to put it on GitHub, so that request is the authorization to push the skill's branch and open the PR. Do it without asking again, and tell the user what you are doing as you go (branch name, commit message, PR title). Skip publishing only when the user explicitly says to keep it local.
- **Never merge a PR yourself, and never work around a block**: no `gh pr merge`, no `--admin`, no force-push, no editing the guard or the ruleset. CI merges eligible PRs on its own.

### Definition of done

The task is finished only when the pull request exists on GitHub and you have given the user its link. A skill that lives only in the user's folder, or only as a local commit, is unfinished: nobody else can find or install it.

- Never end your turn with the work only local after steps 5, 6 or 7. Continue to step 9.
- If the push or the PR fails (not logged in to `gh`, no write access, no network), say so in the first line of your answer with the exact error and "this is NOT on GitHub yet". Then fix it (for example ask the user to run `gh auth login`, and retry) or give the exact commands to finish. Never describe a local commit as done.
- After the PR is open, wait for the checks and for the automatic merge (step 9, item 6) and report the outcome: merged, or exactly why not.
- The last line of your report is the PR link and whether it was merged, or an explicit statement that there is no PR and why.

## Workflow

Follow the steps in order. Each one exists because skipping it caused a problem before (a skill that never triggers, a zip that fails to upload, a skill nobody can maintain).

### 1. Capture intent

Ask only what the conversation has not answered yet, in one short message:

1. What should Claude be able to do with this skill?
2. What would a person actually type to need it? (Get 3 real phrases, casual ones included.)
3. What does a good output look like (a table, a file, an email, a number with context)?
4. What does it depend on: Supabase, Notion, another skill, files?

Good triggers matter most, because the `description` is the only part Claude reads before deciding to use the skill. Spend time there.

### 2. Name it and assign an owner

- **Name**: `kebab-case`, lowercase, at most 64 characters, describes the job (`ba-newsletter`, not `skill2`). The folder name and the `name` field must be identical. Check that `skills/<name>` does not exist yet: if it does, this is a change to an existing skill (see "Changing an existing skill"), not a new one.
- **Owner**: one named person, never a team or "everyone". The owner keeps the skill working when data or tools change and answers questions about it. For a new skill the owner is **the user who is creating it**: take the full name from the user and the GitHub username from `gh api user --jq .login`. Only an admin can create a skill owned by someone else; for anyone else the guard blocks it.
- `version`, `owner` and `owner_github` live under `metadata:` in the frontmatter. `owner_github` is what the guard compares with the PR author.

### 3. Branch and scaffold

Create the branch first (see Git rules), then from the repo root:

```powershell
.\scripts\new-skill.ps1 -Name <skill-name> -Owner "<Full Name>"
```

It creates `skills/<skill-name>/SKILL.md` from the template and uses your `gh` login as `owner_github`. Without scripts (routes 3 and 4), start from the template in [references/skill-template.md](references/skill-template.md).

### 4. Write the SKILL.md

Read [references/best-practices.md](references/best-practices.md) before writing. The essentials:

- **Description = when + what.** Put every "use this when…" in the description, not in the body. Make it a little pushy: list trigger phrases, adjacent phrasings and the English and German variants the team really uses. Under-triggering is the usual failure.
- **Explain why.** "Always round to one decimal because the investor report compares months" beats "ALWAYS ROUND". Claude follows reasons better than shouting.
- **Imperative voice**, short sections, an exact output template where format matters, and one or two small examples.
- **Keep SKILL.md under 500 lines.** Move long material to `references/` and say when to read each file. Put repeatable code in `scripts/`, templates and logos in `assets/`.
- **No secrets.** Never paste API keys, passwords or personal data into a skill. Name the connector (for example "the Supabase connector") instead.
- **No surprises.** A skill must do only what its description says.

### 5. Validate

```powershell
.\scripts\validate-skill.ps1 <skill-name>
```

It checks the name, folder match, description length, allowed frontmatter fields, owner and version, file length and broken links to `references/`. Fix every error. Warnings are worth reading too. `build.ps1` runs this check automatically and refuses to build a skill with errors, and CI runs it again on the PR.

### 6. Test before installing

Write 2–3 realistic prompts, the way a real colleague would type them, and run each one by following the skill yourself. Show the user each prompt and result, and ask what they would change. Include at least one prompt that should **not** trigger the skill, to catch a description that is too greedy. Revise and repeat until the user is happy.

### 7. Build the zip

```powershell
.\scripts\build.ps1 <skill-name>
```

The output is `dist/<skill-name>.zip`, with `<skill-name>/SKILL.md` at the top level. `dist/` is ignored by git, so never commit zips.

No PowerShell (for example a cloud session on Linux)? Use the portable builder, which makes the identical zip: `python scripts/build.py <skill-name>`.

**Always build the zip and hand it over; do not tell the user to build it themselves unless you truly cannot.** Send **`dist/<skill-name>.skill`** (the same zip with the `.skill` extension) in the chat with the session's file tool if it has one (for example `SendUserFile` or `present_files`): the file card then shows a **Save skill** button that installs or updates the skill in one click, when the organization allows it. Send the `.zip` too, for the manual upload in Settings. If the session cannot hand over files, say exactly where the zip is and give the user one command to produce it on their machine after the PR is merged: `git pull`, then `python scripts/build.py <skill-name>` or `.\scripts\build.ps1 <skill-name>`.

### 8. Install in Claude

If you sent the `.skill` file, the quickest way is the **Save skill** button on its card. It updates a skill that is already installed in place, so there is no need to remove the old version first (checked in practice). Use the Settings steps below when there is no button.

1. Claude → Settings → Capabilities → Skills → **Upload skill**.
2. Choose `dist/<skill-name>.zip`.
3. If an older version is installed, **remove it first**. Otherwise the old one keeps running and the change looks like it did nothing.
4. Open a new conversation and type one of the trigger phrases. Confirm the skill answers (for the version check, ask for something that shows the `version`).

On a Team or Enterprise plan, an admin can provision a skill to the whole organization, so nobody installs it by hand. Tell the owner to ask the admin once the skill is stable. Being merged into the repo does not install a skill anywhere: that only happens when someone uploads the zip.

### 9. Commit, open the PR and confirm the merge

1. Bump `metadata.version` for any change to an existing skill (patch for wording, minor for new behavior, major for a changed output format). A new skill starts at `0.1.0`.
2. Run `git status`. Only files under `skills/<skill-name>/` may be changed. If anything else shows up (for example a `README.md` edit), revert it or leave it out: the guard would block the whole PR.
3. Commit with a message like `add <skill-name> skill` or `<skill-name>: <what changed> (vX.Y.Z)`, adding the co-author line your instructions require.
4. Tell the user the commit message, the PR title and a 2–3 line PR description (what the skill does, owner, how it was tested), then publish without waiting for another yes:

   ```powershell
   git push -u origin <branch>
   gh pr create --title "<title>" --body "<description>"
   ```

   Do not request a reviewer: nobody has to approve a change that passes the guard.
5. Wait for the checks: `gh pr checks <number> --watch --fail-fast`. If no checks are reported yet, wait a few seconds and retry once.
   - **`guard` failed**: the PR touches something that is not the author's. Read the message, say it plainly (which file, whose skill), and follow "Who may change a skill". Do not retry the same PR.
   - **`check` failed**: show the failing validation, fix it on the branch, push again.
6. When both pass, CI merges the PR by itself (auto-merge). Confirm it: `gh pr view <number> --json state,mergedAt`. If it is merged, run `git switch main` and `git pull --ff-only`. If it is still open a minute after the checks passed, auto-merge is not set up in the repo: say so, give the PR link, and tell the user an admin has to merge it. Do not merge it yourself.
7. Report the PR link and the outcome. After a merge, offer to attach the new zip to a release (`gh release create vX.Y.Z dist/<skill-name>.zip`) so others can download it, and wait for the user's yes.

## Who may change a skill

Before editing any existing skill, run:

```powershell
.\scripts\check-owner.ps1 -Skill <skill-name>
```

It reads the owner and the admin list from `origin/main`, not from the working copy, so a branch cannot make someone the owner of a skill by editing its own frontmatter. Act on the exit code:

- **0, the user may change it** (they are the owner, or an admin). Go ahead.
- **3, the user is not the owner.** Stop: a PR from them would be blocked by the guard. Say so plainly, with the owner's name. Offer two ways forward: (a) ask the owner to make the change, and offer to write the request for them, or (b) if the user only wants a variation for themselves, create a **separate skill with a new name** from a copy (the new skill is theirs). Do not edit the original, and do not open a PR for it.
- **4, nobody owns it yet and the user is not an admin.** Only an admin can change a skill without an owner. Tell the user to ask an admin to assign an owner.

Changing the owner counts as changing the skill: only the current owner (or an admin) can edit `owner` and `owner_github`.

If the user needs a change outside `skills/<name>/` (a script, a workflow, the README), say that it is admin-only and name who the admins are (`.github/skill-admins.txt`).

## Changing an existing skill

Run the owner check above first. Then read the current `SKILL.md` and keep its `name` unchanged, because a renamed skill installs as a second, separate skill. Open the repo and branch as described above, make the smallest change that fixes the problem, validate, bump the version, rebuild, remove the old install, upload, test with the prompt that exposed the problem, then commit, open the PR and confirm the merge (step 9).

## When a skill does not trigger

Check in this order: (1) the old version is still installed, (2) the description lacks the words the user actually typed, (3) the skill was toggled off in Settings, (4) the request was so simple that Claude handled it without any skill. Fix with a more specific, pushier description, not by adding rules to the body.

## What to tell the user at the end

Finish with a short summary:

- skill name, version and owner
- branch name and PR link (required, see "Definition of done"; if there is no link, say that the skill is NOT on GitHub yet and why), and whether it was merged or why not
- path of the files and the zip
- the install steps still pending for the user
- what was tested and what was not
