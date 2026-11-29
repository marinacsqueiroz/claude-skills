---
name: skill-importer
description: Copies a skill that is already installed in the user's Claude into the {{REPO_NAME}} repository, cleans it up so it passes validation, and opens a pull request. Use this skill whenever the user wants to save, back up, version, import or "put it in the repo" a skill they have installed or built in Claude — even if they only say "this skill isn't in the repository", "I want to version skill X", "save my skill to GitHub", "import the skill from my Claude", or in German "Skill ins Repo übernehmen", "Skill sichern", "Skill versionieren", "meine installierte Skill ins Repository".
metadata:
  version: 0.9.0
  owner: Marina Lucchesi
  owner_github: marinacsqueiroz
---

# Skill Importer

Takes a skill that lives only on someone's machine (installed in Claude Desktop, Claude Code or a plugin) and brings it into `{{REPO_NAME}}` as an owned, versioned skill. Without this step the installed copy is the only copy: a reinstall, a new laptop or a colleague's change can silently lose it.

Talk to the user in the language they write in (English or German). Write repo files, commit messages and PR text in English. An imported skill keeps its own language: do not translate its body, but make sure its `description` has English and German trigger phrases.

## The rule of the repo

**Everyone can add skills. Nobody changes what is not theirs.** A GitHub check (`guard`) enforces it on every PR:

- A **new skill** is allowed for anyone, and its `metadata.owner_github` must be the GitHub username of whoever opens the PR. So the person importing a skill becomes its owner. Only an admin (`.github/skill-admins.txt`) can import a skill on behalf of someone else.
- An **existing skill** in the repo can be changed only by its owner (or an admin).
- A PR that touches anything outside `skills/<name>/` (README, scripts, workflows) is blocked unless the author is an admin. Never edit those files here.

A PR that passes the checks and stays inside `skills/` is merged automatically by CI.

## Requirements

Importing needs access to **two places on the user's own machine**. The `skill-builder` needs only the first one, which is why it can work in a session where this skill cannot:

1. **The repo clone** of `github.com/{{REPO_SLUG}}`, with write access.
2. **The installed skill**, a folder that lives outside the repo. Do not guess its path: it depends on where the skill was installed.
   - Claude Desktop on Windows: `%APPDATA%\Claude\local-agent-mode-sessions\skills-plugin\<id>\<id>\skills\<name>`
   - Claude Desktop on macOS: `~/Library/Application Support/Claude/local-agent-mode-sessions/skills-plugin/<id>/<id>/skills/<name>`
   - Claude Code: `~/.claude/skills/<name>`, and plugins under `~/.claude/plugins/cache/`

`scripts/import-skill.ps1` searches all of these, so use it instead of looking by hand. A session that only sees the folders the user added (a chat or Cowork session with "+ → Add folder") cannot reach the installed-skills folder on its own.

Before step 1, find out what you can reach, and say it in one line:

- **Repo:** reach it exactly the way `skill-builder` does, trying these in order and using the first that works: (1) a local clone is open: `git rev-parse --show-toplevel` and `git remote get-url origin` point to `github.com/{{REPO_SLUG}}`; (2) no clone, but `git` exists: test `git ls-remote {{REPO_URL}}.git`, and if it answers ask where to put the clone and run `git clone {{REPO_URL}}.git`; a failing `gh auth status` or an invalid `GH_TOKEN` is not a reason to stop, because git can be authorized when `gh` is not, so carry on with `git` and only if `git ls-remote` fails too ask the user to run `gh auth login` or to reconnect GitHub in Claude; (3) a GitHub connector is available: use it; (4) none of these. The two skills must get the same access in the same session, so do not add requirements the builder does not have, such as a separate token.
- **Installed skills:** run `.\scripts\import-skill.ps1 -List` from the repo root.

Then act on what you found, and never stop at "I have no access" without offering the next step:

- **Both work:** continue with step 1.
- **The repo works but the installed skills are not reachable** (the list is empty or the command is blocked): first read the skill through this session (see "Reading the skill without file access" below). If that is not enough, ask the user to run these two commands in a terminal in the repo folder, and continue from step 4 once the folder `skills/<name>` exists:

  ```powershell
  .\scripts\import-skill.ps1 -List
  .\scripts\import-skill.ps1 -Name <skill-name>
  ```

  Or ask them to add the installed-skills folder to the session (`+ → Add folder`), using the path for their system from the list above.
- **The repo is not reachable by shell** (a plain chat): first report every route you tried with its exact error (for example the output of `gh auth status`), never just "no access", so the user can compare it with the route `skill-builder` printed in its first line. Then reach the repo the way `skill-builder` does, through a folder added to the session or through a GitHub connector. With a connector, create the branch, write the files and open the PR through it. The PowerShell scripts will not run there, so apply the checks by hand (frontmatter fields, name equals folder, description under 1024 characters, no `<` or `>`, no secrets) and say that validation was manual. If you have neither a folder nor a connector, say exactly what is missing and tell the user to add the repo folder, or to open the Claude Desktop **Code** session with it.

- **`gh` has no valid token, but `git push` works** (git uses its own stored credentials): push the branch with `git push -u origin <branch>`, then give the user the one-click link `{{REPO_URL}}/compare/main...<branch>?expand=1` to open the PR, and state that the PR is not open yet. If a GitHub connector is available, open the PR through it instead.

- **Cloud session** (web or remote chat; `gh auth status` says the `GH_TOKEN` is invalid, or the repo is not in the session): this is the same situation `skill-builder` handles, and it is not a reason to stop. First try `git ls-remote {{REPO_URL}}.git`: if it answers, clone the repo and carry on with `git`. If git cannot reach it, attach the repo with the session's repo tool (`add_repo`, for `{{REPO_SLUG}}`) and work in the clone it gives you. Push with `git push`, which uses the session's own credentials and does not need `gh`. Open the PR with a GitHub tool of the session if there is one, otherwise use the compare link from the previous bullet. The user's own disk is **not visible** from a cloud session, so `import-skill.ps1 -List` finds nothing there: go straight to "Reading the skill without file access". If `pwsh` is not installed, do the validation by hand and say so.

### Reading the skill without file access

An installed skill is also available inside the session that lists it, even when you cannot browse the disk. Use it:

1. Load the skill with the Skill tool (its name is in the session's skill list). The result contains its full `SKILL.md` and, usually, its base directory.
2. Try to read the other files (`references/`, `scripts/`, `assets/`, `templates/`) from that base directory. Read whatever is reachable.
3. Write what you read into `skills/<name>/` in the repo, keeping the same structure.
4. Be exact about completeness. If some files could not be read, say which ones, and say that the import is partial: only the `SKILL.md` and the files you could read are in the PR. Never claim a full import you did not do, and offer the terminal route (`.\scripts\import-skill.ps1 -Name <skill-name>`) to copy the rest.

This route cannot tell you whether the user edited the installed copy after the session loaded it, and it does not check for Anthropic vendor files such as a `LICENSE.txt` in the folder. Do the vendor check on the name (step 2) and look at every file you copy for secrets (step 4).

## Workflow

### 1. Find the skill

Run from the repo root:

```powershell
.\scripts\import-skill.ps1 -List
```

It lists installed skills (Claude Desktop, `~/.claude/skills`, plugins), the newest modified date, how many copies exist and a `Vendor` flag. Several copies of the same skill can exist because Claude keeps one per session; the script uses the most recent, which is the one the user most likely edited last. Show the user the match for the name they gave and confirm before importing, especially if there are several copies with different dates.

If the user has a `.zip` or `.skill` file instead, use `-From <path>`.

### 2. Check that the skill is theirs to import

Skills flagged `Anthropic (do not import)`, or that ship a `LICENSE.txt`, belong to Anthropic or another vendor (for example `docx`, `pdf`, `pptx`, `xlsx`, `skill-creator`). Do not copy them into the repo: the license may not allow redistribution, and they update on their own. Tell the user, and offer to import only their own skills instead. If the user insists, explain that the script needs `-Force` and that an admin has to approve it.

### 3. Branch and import

Follow the git rules at the end of this file, then:

```powershell
git switch main; git pull --ff-only; git switch -c skill/import-<skill-name>
.\scripts\import-skill.ps1 -Name <skill-name>
```

If `skills/<skill-name>` already exists in the repo, you would be changing an existing skill. Run `.\scripts\check-owner.ps1 -Skill <skill-name>` first:

- **Exit 0** (the user is the owner or an admin): the script stops on an existing skill. Show the user what differs (`git diff --no-index` between the repo folder and the installed one, or a summary), explain that overwriting replaces the repo version with the installed one, and rerun with `-Force` only after they agree. Git keeps the old version in history.
- **Exit 3 or 4** (not the owner, or the skill has no owner and the user is not an admin): stop. A PR from them would be blocked. Tell them whose skill it is and offer to import the installed copy under a **different name** (rename the folder and the `name` field, so it installs as a separate skill that is theirs), or to ask the owner to make the change.

### 4. Look for secrets and sensitive data

The script prints possible secrets (JWT-like strings, `sk-` keys, `service_role`, passwords, private keys). Open each flagged line. For a real secret: remove it from the file, replace it with the name of the connector or an environment variable, and tell the user to **rotate that key**, because anything that has been in a skill file may already have been shared. Also look for personal data and customer names in examples. The repo is private, but it will be shared with the whole team.

### 5. Make it pass validation

```powershell
.\scripts\validate-skill.ps1 <skill-name>
```

Fix every error. Typical fixes for imported skills:

- A top-level field outside `name`, `description`, `license`, `allowed-tools`, `metadata`, `compatibility` (for example `version`): move it under `metadata:`.
- `name` different from the folder name: keep the `name` the skill already uses in Claude, and rename the folder to match. A changed `name` would install as a second skill.
- Description over 1024 characters or containing `<` or `>`: shorten it, keeping the trigger phrases.
- Broken links to `references/`: copy the missing file or fix the path.

If the imported skill names this repository by its URL, replace it with the placeholders `{{!REPO_URL}}`, `{{!REPO_SLUG}}` or `{{!REPO_NAME}}` (see "Repo placeholders" in `skill-builder`).

Change as little as possible. The goal is a faithful copy that passes validation, not a rewrite. Offer a separate pass with the `skill-builder` skill for improvements.

### 6. Set owner and version

For a new skill, the owner is the user: add `metadata.owner` (their full name) and `metadata.owner_github` (from `gh api user --jq .login`), because the guard compares it with the PR author. Keep an existing `metadata.owner` and `owner_github` only when the user is that owner or an admin. Add `metadata.version` if it is missing: start at `1.0.0` for something already in daily use, `0.1.0` otherwise. Make sure the `## Prerequisites` section (Supabase connector, other skills) is there so people know what the skill needs.

### 7. Build and compare

```powershell
.\scripts\build.ps1 <skill-name>
```

No PowerShell (for example a cloud session on Linux)? Use `python scripts/build.py <skill-name>`, which makes the identical zip. **Build the zip as part of every import, without being asked, and hand it over**: send `dist/<skill-name>.skill` (the same zip with the `.skill` extension) in the chat with the session's file tool if it has one (for example `SendUserFile` or `present_files`), so its card shows a **Save skill** button that installs or updates the skill in one click when the organization allows it, and send the `.zip` too; if the session cannot hand over files, say exactly where the zip is and give the user one command to produce it on their machine after the PR is merged (`git pull`, then `python scripts/build.py <skill-name>` or `.\scripts\build.ps1 <skill-name>`). The zip in `dist/` should install the same behavior the user has today. If they want proof, ask them to remove the installed copy, upload this zip (or click **Save skill** on the `.skill` card) and run one of their usual prompts.

### 8. Commit, open the PR and confirm the merge

Run `git status`: only `skills/<skill-name>/` may be changed. Revert anything else. Commit with `import <skill-name> skill from installed copy`, adding the co-author line your instructions require. Tell the user the commit message, the PR title and a short description (what the skill is, owner, anything changed during import, any secret found and rotated), then publish without waiting for another yes:

```powershell
git push -u origin skill/import-<skill-name>
gh pr create --title "<title>" --body "<description>"
```

Do not request a reviewer: nobody has to approve a change that passes the guard. Then wait for the checks and the automatic merge:

```powershell
gh pr checks <number> --watch --fail-fast
gh pr view <number> --json state,mergedAt
```

- If `guard` fails, read its message, tell the user plainly which file or skill is not theirs, and do not retry the same PR.
- If `check` fails, fix the validation error on the branch and push again.
- When both pass, CI merges the PR by itself. If it is merged, run `git switch main` and `git pull --ff-only`. If it is still open a minute after the checks passed, auto-merge is not set up in the repo: say so, give the PR link and tell the user an admin has to merge it.

## Git rules

- Work on a branch, never on `main`. Stage only `skills/<skill-name>/`. Never `git add -A` blindly and never commit `dist/`, `.zip` or `.skill` files.
- **Never merge a PR yourself and never work around a block**: no `gh pr merge`, no `--admin`, no force-push, no editing the guard or the ruleset.
- **Publishing to GitHub is part of the job.** The request to import a skill is the authorization to push the branch and open the PR as soon as validation passes; do not ask again. Hold back only if the user says to keep it local, or while a possible secret is still unresolved (step 4).
- The task is done only when the PR exists and you have given the user its link. Never report a local commit as done. If the push or PR fails, say so in the first line with the exact error and "this is NOT on GitHub yet", then fix it or give the exact commands to finish.

## What to tell the user at the end

- which installed copy was imported (path and date) and how many copies existed
- what was changed to pass validation
- secrets or sensitive data found, and what still needs rotating
- owner, version, branch and PR link, and whether it was merged or why not
- skills skipped because they belong to Anthropic
