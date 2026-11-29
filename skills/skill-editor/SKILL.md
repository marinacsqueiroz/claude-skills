---
name: skill-editor
description: Edits a skill that already exists in the {{REPO_NAME}} repo — its SKILL.md, description, references, scripts, templates, schema, assets, version or owner — but only after checking that the user is the owner named in that skill. Then it validates the change, rebuilds the zip, opens the pull request and confirms the merge. Use this skill whenever the user wants to change, fix, update, extend, trim, rename a file in, or remove something from an existing skill, even if they only say "update skill X", "fix the description of X", "add a reference to X", "change the template in X", "bump the version", "hand the skill over to someone", or in German "Skill ändern", "Skill aktualisieren", "Skill anpassen", "Beschreibung korrigieren", "Skill an jemand anderen übergeben".
metadata:
  version: 0.2.0
  owner: Marina Lucchesi
  owner_github: marinacsqueiroz
---

# Skill Editor

Changes a skill that already exists, safely: it can touch everything inside the skill's folder, but only for the person the skill itself names as its owner. The companion `skill-builder` creates new skills; this one maintains them.

Talk to the user in the language they write in (English or German). Write repo files, commit messages and PR text in English. German appears only in trigger phrases in a `description` and in output templates for German deliverables (`references/de.md`).

## The rule of the repo

**Nobody changes what is not theirs.** A GitHub check (`guard`) enforces it on every pull request:

- An existing skill may be changed only by its owner: the `metadata.owner_github` in its `SKILL.md` **on `main`**. A skill with no owner can be changed only by an admin (`.github/skill-admins.txt`). Admins may change anything.
- A PR that touches anything outside `skills/<name>/` (scripts, workflows, `README.md`, settings) is blocked unless the author is an admin.
- A PR that passes `guard` and `check` and stays inside `skills/` is merged automatically, so nobody waits for a review.

The owner is read from `main`, not from the user's working copy, so editing the frontmatter in a branch cannot make anyone the owner.

## Work in the repo

Find out how you can reach the repo, trying these in order and using the first that works:

1. **A local clone is open.** `git rev-parse --show-toplevel` and `git remote get-url origin` point to `github.com/{{REPO_SLUG}}`.
2. **No clone, but `git` exists.** Test that git can reach the repo: `git ls-remote {{REPO_URL}}.git`. If it answers, clone it (ask where to put it, suggest `~/{{REPO_NAME}}`). Git can be authorized even when `gh` is not, so a failing `gh auth status` or an invalid `GH_TOKEN` is not a reason to stop: carry on with `git` and see the cloud-session note below for opening the PR. Only if `git ls-remote` fails too, ask the user to run `gh auth login` or to reconnect GitHub in Claude.
3. **A GitHub connector, no shell.** Read the skill's `SKILL.md` from `main` through the connector and compare its `owner_github` with the user's GitHub username. If you cannot confirm who the user is, stop: do not edit on a guess. Scripts will not run, so apply the checklist in the `skill-builder` skill by hand and say validation was manual.
4. **None of the above.** Do not pretend to edit. Show the proposed changes as text and say they are not in the repo.

**In a cloud session** (web or remote chat), `gh` often has an invalid or missing `GH_TOKEN`. That is not a reason to stop. The repo is granted to the session itself: if `{{REPO_NAME}}` is not attached yet, attach it with the session's repo tool (`add_repo`, for `{{REPO_SLUG}}`) and work in the clone it gives you. `git push` uses the session's own credentials, so it does not need `gh`. Open the PR with a GitHub tool of the session if there is one; otherwise push and give the one-click link `{{REPO_URL}}/compare/main...<branch>?expand=1`, and say that the PR is not open yet. If `pwsh` is not installed in the session, the `.ps1` scripts will not run: do the checks by hand and say validation was manual. Without a working `gh` you cannot watch the checks: once the PR is open, tell the user that it merges by itself when `guard` and `check` pass and that they can follow it on the PR page. A session token can also expire during a long session: if `gh` worked earlier and now answers "invalid token", say so plainly and ask the user to start a new session rather than guessing.

Say in one line which route you are using.

## Workflow

### 1. Find the skill and understand the change

List what exists with `.\scripts\list-skills.ps1`. If the name is ambiguous, show the candidates and ask. If no skill matches, this is a new skill: hand over to `skill-builder`.

Read the current `SKILL.md` completely, plus any file the change will touch. Ask what is wrong or what should be different, and what a good result looks like, only if the request does not already say. Skills are read by Claude at run time, so a vague edit can quietly change behavior: know exactly what you are changing and why before you touch it.

### 2. Check the owner

```powershell
.\scripts\check-owner.ps1 -Skill <skill-name>
```

It prints the owner (from `main`), who the user is, and the result. Act on the exit code:

- **0, the user is the owner (or an admin).** Go ahead.
- **3, the user is not the owner.** Stop. A PR from them would be blocked, and editing around that is not allowed. Say whose skill it is, then offer: (a) ask the owner to make the change, and offer to write the request with the exact edit; or (b) if they want their own variation, copy the skill under a **new name** with `skill-builder`, which makes them its owner.
- **4, nobody owns it and the user is not an admin.** Stop and tell them to ask an admin to assign an owner.

### 3. Branch

```powershell
git switch main; git pull --ff-only; git switch -c skill/<skill-name>-<short-change>
```

Never work on `main`.

### 4. Make the change

Everything inside `skills/<skill-name>/` is open to you: `SKILL.md` body and description, `references/`, `scripts/`, `templates/`, `schema/`, `assets/`, `examples/`. You may add, edit, move and delete files there. Keep these in mind:

- **Smallest change that does the job.** Do not rewrite sections that work.
- **Keep the `name` unchanged.** A renamed skill installs as a second, separate skill. If the user really wants a new name, that is a new skill.
- **Explain why** next to any rule you add, instead of shouting it. Claude follows reasons better than capital letters.
- **Description = when + what**, a little pushy, with English and German trigger phrases. If you change what the skill does, update the description too, or it will trigger wrongly.
- **Keep `SKILL.md` under 500 lines.** Move long material to `references/` and link it with a note on when to read it.
- **Moving or deleting a file:** search the skill for references to it first and fix or remove them, so no link breaks.
- **Frontmatter:** only `name`, `description`, `license`, `allowed-tools`, `metadata`, `compatibility` at the top. Put `version`, `owner` and `owner_github` under `metadata:`.
- **Repo placeholders:** keep `{{!REPO_URL}}`, `{{!REPO_SLUG}}` and `{{!REPO_NAME}}` as they are, and use them instead of writing the repository URL. The build replaces them with the values in `skills-repo.json`.
- **No secrets or personal data** in any file. Name the connector instead.
- **Outside the folder is off limits.** If the change needs an edit to `README.md`, a script in `scripts/` or a workflow, tell the user it is admin-only and do not touch it.

**Handing the skill to someone else** (changing `owner` and `owner_github`): this gives away the right to change it, and the previous owner loses it once merged. Ask for the new owner's full name and GitHub username, say plainly what will happen, and get an explicit yes before committing. Only the current owner or an admin can do this.

### 5. Version

Bump `metadata.version`: patch for wording or typos, minor for new behavior or new files, major for a changed output format that people may depend on. If the skill has no version, add one (`1.0.0` for a skill already in daily use).

### 6. Validate and test the behavior

```powershell
.\scripts\validate-skill.ps1 <skill-name>
```

Fix every error and read the warnings. Then test the behavior, not just the syntax: write 1–2 realistic prompts the way a colleague would type them, one for the thing you just changed and one that checks nothing else broke, run them by following the edited skill yourself, and show the user the prompts and the results. Revise until they are happy.

### 7. Build the zip

```powershell
.\scripts\build.ps1 <skill-name>
```

No PowerShell (for example a cloud session on Linux)? Use `python scripts/build.py <skill-name>`, which makes the identical zip. **Always build the zip and hand it over**: send `dist/<skill-name>.skill` (the same zip with the `.skill` extension) in the chat with the session's file tool if it has one (for example `SendUserFile` or `present_files`), so its card shows a **Save skill** button that installs or updates the skill in one click when the organization allows it, and send the `.zip` too; if the session cannot hand over files, say exactly where the zip is and give the user one command to produce it on their machine after the PR is merged (`git pull`, then `python scripts/build.py <skill-name>` or `.\scripts\build.ps1 <skill-name>`). The output is `dist/<skill-name>.zip` (not in git). To use the new version in Claude: Settings → Capabilities → Skills, **remove the old version first**, then upload the zip (or click **Save skill** on the `.skill` card). Otherwise the old one keeps running and the change looks like it did nothing. Merging into the repo does not install anything. **Save skill** on the `.skill` card is the quicker way: it updates the installed skill in place, with no need to remove the old version first (checked in practice).

### 8. Commit, open the PR and confirm the merge

1. Run `git status`. Only files under `skills/<skill-name>/` may be changed. Revert anything else.
2. Commit with `<skill-name>: <what changed> (vX.Y.Z)`, adding the co-author line your instructions require.
3. Tell the user the commit message, PR title and a 2–3 line description (what changed, why, how it was tested), then publish without asking again, because the request to edit is the authorization:

   ```powershell
   git push -u origin <branch>
   gh pr create --title "<title>" --body "<description>"
   ```

   Do not request a reviewer: nobody has to approve a change that passes the guard.
4. Wait for the checks: `gh pr checks <number> --watch --fail-fast` (if none are reported yet, wait a few seconds and retry once).
   - `guard` failed: the PR touches something that is not the author's. Read its message, tell the user plainly which file or skill, and do not retry the same PR.
   - `check` failed: fix the validation error on the branch and push again.
5. When both pass, CI merges the PR by itself. Confirm with `gh pr view <number> --json state,mergedAt`. If merged, run `git switch main` and `git pull --ff-only`. If it is still open a minute after the checks passed, auto-merge is not working: say so, give the link, and tell the user an admin has to merge it.

**Never merge a PR yourself and never work around a block**: no `gh pr merge`, no `--admin`, no force-push, no editing the guard or the ruleset.

## Definition of done

The edit is finished only when the PR exists on GitHub and you have given the user its link, and you have reported whether it merged. If the push or PR fails (not logged in to `gh`, no write access, no network), say so in the first line with the exact error and "this is NOT on GitHub yet", then fix it or give the exact commands. Never describe a local commit as done.

## What to tell the user at the end

- skill name, old and new version, owner
- what changed and why, in two lines
- branch, PR link, and whether it was merged or why not
- the zip path and the reinstall steps still pending for the user
- what was tested and what was not
