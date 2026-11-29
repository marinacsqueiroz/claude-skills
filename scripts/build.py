#!/usr/bin/env python3
"""Builds dist/<skill>.zip, ready to upload in Claude -> Settings -> Capabilities -> Skills.

Same output as scripts/build.ps1, but it runs on any system with Python 3 and no extra
packages (for example a cloud session without PowerShell).

Usage:
    python scripts/build.py              # every skill
    python scripts/build.py teste        # one or more skills

The zip keeps the skill folder at its root (<name>/SKILL.md), uses "/" in every path and
leaves out .claude/, *.zip and *.skill files. It does a quick sanity check only; the full
validation is scripts/validate-skill.ps1 (also run by CI on every pull request).

Text files in the zip get their repo placeholders replaced with the values in
skills-repo.json at the repo root (change that file to point the skills at another repo):
    {{REPO_URL}}  -> https://github.com/<owner>/<repo>
    {{REPO_SLUG}} -> <owner>/<repo>
    {{REPO_NAME}} -> <repo>
Write {{!REPO_URL}} to get a literal {{REPO_URL}} in the zip (for text that explains them).
"""
import json
import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKILLS = ROOT / "skills"
DIST = ROOT / "dist"
CONFIG = ROOT / "skills-repo.json"
TEXT_SUFFIXES = {".md", ".txt", ".json", ".yml", ".yaml", ".py", ".ps1", ".sh", ".html", ".htm",
                 ".css", ".js", ".csv", ".sql", ".toml", ".xml", ".svg"}


def placeholders() -> dict:
    """Read skills-repo.json and return {placeholder: value}."""
    cfg = json.loads(CONFIG.read_text(encoding="utf-8"))
    owner, repo = cfg["owner"].strip(), cfg["repo"].strip()
    if not owner or not repo:
        raise SystemExit("skills-repo.json needs non-empty 'owner' and 'repo'")
    return {
        "{{REPO_URL}}": f"https://github.com/{owner}/{repo}",
        "{{REPO_SLUG}}": f"{owner}/{repo}",
        "{{REPO_NAME}}": repo,
    }


def expand(text: str, values: dict) -> str:
    for key, value in values.items():
        text = text.replace(key, value)
    # {{!NAME}} is the escaped form: it ends up in the zip as a literal {{NAME}}.
    return text.replace("{{!", "{{")


def quick_check(name: str, src: Path) -> list:
    """Return a list of blocking problems (empty list = ok)."""
    skill_md = src / "SKILL.md"
    if not skill_md.is_file():
        return [f"skills/{name} has no SKILL.md"]
    lines = skill_md.read_text(encoding="utf-8", errors="replace").splitlines()
    if not lines or lines[0].strip() != "---":
        return ["SKILL.md must start with --- (frontmatter)"]
    front = []
    for line in lines[1:]:
        if line.strip() == "---":
            break
        front.append(line)
    else:
        return ["frontmatter is not closed with ---"]
    found = next((re.match(r"name\s*:\s*(.+?)\s*$", l) for l in front if re.match(r"name\s*:", l)), None)
    if not found:
        return ["missing name field"]
    fm_name = found.group(1).strip("\"'")
    if fm_name != name:
        return [f"name '{fm_name}' differs from the folder name '{name}'"]
    return []


def build(name: str, values: dict) -> Path:
    src = SKILLS / name
    problems = quick_check(name, src)
    if problems:
        raise SystemExit(f"skills/{name}: " + "; ".join(problems))

    DIST.mkdir(exist_ok=True)
    out = DIST / f"{name}.zip"
    if out.exists():
        out.unlink()

    count = 0
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as zf:
        for path in sorted(src.rglob("*")):
            rel = path.relative_to(src)
            if not path.is_file() or ".claude" in rel.parts or path.suffix in (".zip", ".skill"):
                continue
            arc = f"{name}/{rel.as_posix()}"
            if path.suffix.lower() in TEXT_SUFFIXES:
                zf.writestr(arc, expand(path.read_text(encoding="utf-8"), values))
            else:
                zf.write(path, arc)
            count += 1
    print(f"OK  {out}  ({count} files, {out.stat().st_size} bytes)")

    # The same zip with the .skill extension: when sent in a Claude chat, its file card shows a
    # "Save skill" button that installs or updates the skill in one click (if the organization allows it).
    skill_file = out.with_suffix(".skill")
    skill_file.write_bytes(out.read_bytes())
    print(f"OK  {skill_file}")
    return out


def main(argv: list) -> int:
    names = argv or sorted(p.name for p in SKILLS.iterdir() if p.is_dir())
    values = placeholders()
    print(f"Repo: {values['{{REPO_URL}}']}  (from skills-repo.json)")
    for name in names:
        build(name, values)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
