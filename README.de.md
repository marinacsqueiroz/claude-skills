# claude-skills

🇬🇧 [English version](README.md)

Ein Repository, um Claude-Skills zu erstellen, zu versionieren und zu teilen: Jede Skill hat einen Owner, und ein GitHub-Guard verhindert, dass jemand ändert, was ihm nicht gehört.

Eine Skill ist ein Ordner mit einer `SKILL.md`-Datei (und optional Skripten, Templates und Referenzen). Im Claude-Chat wird sie automatisch aktiviert, wenn eine Anfrage zur `description` in der `SKILL.md` passt. Ein Befehl ist nicht nötig.

## Auf dein Repository zeigen

Skills und Skripte nennen das Repository nie direkt. Sie lesen es aus **`skills-repo.json`** im Repo-Root:

```json
{
  "owner": "marinacsqueiroz",
  "repo": "claude-skills"
}
```

Um das Framework in einem anderen Repository zu nutzen (Fork, Firmen-Repo), diese zwei Werte ändern und die Zips neu bauen. Sonst muss nichts geändert werden.

In Skill-Dateien steht das Repository als Platzhalter, den der Build beim Erzeugen des Zips ersetzt:

| Platzhalter | Wird zu |
|---|---|
| `{{REPO_URL}}` | `https://github.com/<owner>/<repo>` |
| `{{REPO_SLUG}}` | `<owner>/<repo>` |
| `{{REPO_NAME}}` | `<repo>` |

`{{!REPO_URL}}` (mit `!`) schreiben, wo der Text den Platzhalter selbst statt seines Werts zeigen soll, zum Beispiel in einer Regel, die die Platzhalter erklärt. `validate-skill.ps1` warnt, wenn eine Skill die Repo-URL von Hand schreibt.

## Skills

Die Skills liegen in [`skills/`](skills). Mit Owner und Version auflisten:

```powershell
.\scripts\list-skills.ps1
```

| Skill | Was sie macht |
|---|---|
| `skill-builder` | Begleitet dich von der Idee zur neuen Skill: Name, Owner, `SKILL.md`, Validierung, Zip, Installation, PR. |
| `skill-editor` | Ändert eine bestehende Skill, aber erst nach der Prüfung, dass du ihr Owner bist. Validiert, erhöht die Version, baut neu und öffnet den PR. |
| `skill-importer` | Kopiert eine Skill, die nur in deinem Claude installiert ist, ins Repo, bereinigt sie für die Validierung, sucht nach Secrets und öffnet den PR. |

Jede Skill beschreibt in ihrer `SKILL.md` selbst, wann sie auslöst, welche Voraussetzungen sie hat und was sie ausgibt. Die Übersicht wird absichtlich aus den `SKILL.md`-Dateien erzeugt: Jede Person kann eine Skill hinzufügen, ohne eine gemeinsame Datei zu bearbeiten.

**Owner** ist eine einzelne Person, nie ein Team. Der Owner steht in `metadata.owner` (Name) und `metadata.owner_github` (GitHub-Benutzername) in der `SKILL.md`. Der Owner hält die Skill funktionsfähig, wenn sich Daten oder Tools ändern, und beantwortet Fragen.

## Wer darf was ändern

**Jede Person kann Skills erstellen. Niemand ändert, was ihm nicht gehört.**

| Du möchtest ... | Ergebnis |
|---|---|
| Eine **neue Skill** hinzufügen (`skills/<neuer-name>/`) | Für alle erlaubt. Du wirst Owner, und der PR wird automatisch gemergt, sobald die Checks bestehen. |
| Eine Skill ändern, die dir **gehört** | Erlaubt. Wird automatisch gemergt, sobald die Checks bestehen. |
| Eine Skill ändern, die **jemand anderem gehört** oder keinen Owner hat | Blockiert. Frage den Owner oder erstelle eine eigene Skill mit neuem Namen. |
| Skripte, Workflows, Doku oder Einstellungen ändern (alles außerhalb von `skills/<name>/`) | Nur Admins, aufgeführt in `.github/skill-admins.txt`. |

So funktioniert es:

- Der Owner ist `metadata.owner_github` in der `SKILL.md`. Eine neue Skill muss ihren Ersteller als Owner angeben, damit niemand eine Skill im Namen einer anderen Person anlegen kann.
- `.github/workflows/skills-guard.yml` führt bei jedem PR `scripts/guard-pr.ps1` aus. Der Workflow nutzt `pull_request_target` und läuft damit in der Version aus `main`: Ein PR kann seinen eigenen Guard nicht ändern. Er liest die geänderten Dateien über die GitHub-API und führt nie Code aus dem PR aus.
- `.github/workflows/skills-check.yml` validiert die Skills (`scripts/validate-skill.ps1`).
- Ein PR, der nur `skills/` berührt und `guard` und `check` besteht, wird automatisch gemergt (GitHub Auto-Merge). Andere PRs warten auf einen Admin.
- `scripts/check-owner.ps1 -Skill <name>` zeigt, wem eine Skill gehört und ob du das bist. Der Owner wird aus `main` gelesen.
- Einen Owner-Wechsel zu ändern gilt als Änderung der Skill: Das kann nur der aktuelle Owner (oder ein Admin).
- Gemergt heißt nicht installiert: Eine Skill kommt erst in Claude an, wenn jemand ihr Zip hochlädt (siehe „Installieren“).

**Einmalige Einrichtung in GitHub (Repo-Admin).** Ohne sie meldet der Guard nur und blockiert nichts.

1. Settings → General → Pull Requests → **Allow auto-merge** aktivieren.
2. Zuerst den PR mergen, der die beiden Workflows hinzufügt (oder sie direkt auf `main` pushen). Die Checks `guard` und `check` erscheinen in der Liste des Rulesets erst, nachdem sie einmal gelaufen sind.
3. Settings → Rules → Rulesets → New branch ruleset:
   - Name `main protection`, Enforcement **Active**, Target branches **Include default branch**.
   - Bypass list: dich selbst eintragen (oder die Rolle Repository admin), Modus **For pull requests only**.
   - Regeln: **Restrict deletions**, **Block force pushes**, **Require a pull request before merging** (Required approvals `0`, **Require review from Code Owners** nicht aktivieren) und **Require status checks to pass** mit `guard` und `check` aktivieren.
4. Die GitHub-Benutzernamen der Admins in `.github/skill-admins.txt` eintragen.

## Neue Skill erstellen

Am einfachsten fragst du in Claude die Skill `skill-builder`. Sie begleitet dich von der Idee bis zum installierten Zip und öffnet den PR für dich. Per Kommandozeile:

```powershell
.\scripts\new-skill.ps1 -Name meine-skill -Owner "Vorname Nachname" -OwnerGithub github-benutzername
.\scripts\validate-skill.ps1 meine-skill
.\scripts\build.ps1 meine-skill
```

Danach einen PR öffnen, der nur `skills/meine-skill/` enthält. Bestehen die Checks, wird er automatisch gemergt.

Um eine Skill zu übernehmen, die nur in deiner Claude-Installation existiert, nutze die Skill `skill-importer` oder führe `.\scripts\import-skill.ps1 -List` aus.

## Installieren (Claude-Chat)

1. Das Zip der Skill erzeugen (siehe unten) oder unter Releases herunterladen.
2. **Claude → Settings → Capabilities → Skills → Upload skill** öffnen und das `.zip` hochladen. Sendet dein Chat eine `.skill`-Datei, kannst du stattdessen in ihrer Dateikarte auf **Save skill** klicken.
3. Ist bereits eine ältere Version installiert, zuerst entfernen, sonst testest du die alte Version.
4. Im Chat etwas fragen, das zur `description` der Skill passt.

Immer das Zip aus `dist/` installieren, nie den rohen Ordner `skills/<name>`: Nur im Zip sind die Platzhalter ersetzt.

## Eine Skill ändern

```powershell
git clone https://github.com/marinacsqueiroz/claude-skills.git
cd claude-skills
git checkout -b skill/meine-aenderung
```

1. Owner prüfen: `.\scripts\check-owner.ps1 -Skill <name>`. Bist du es nicht, hör auf: Frage den Owner oder erstelle eine eigene Skill.
2. Dateien in `skills/<name>/` bearbeiten. `SKILL.md` ändert das Verhalten; `scripts/`, `templates/` und `schema/` ändern Code und Layout.
3. `metadata.version` im Frontmatter der `SKILL.md` erhöhen.
4. Zip erzeugen: `.\scripts\build.ps1 <name>` oder auf jedem System `python scripts/build.py <name>` (ohne PowerShell). Die Datei liegt danach in `dist/<name>.zip`. Ohne Argument werden alle Skills gebaut.
5. Das Zip in Claude neu installieren und testen.
6. PR öffnen. Bei deiner eigenen Skill wird er automatisch gemergt, sobald die Checks bestehen. Danach das neue Zip unter Releases veröffentlichen.

## Struktur

```
claude-skills/
├── skills-repo.json           Owner und Repo, auf die die Skills zeigen
├── skills/
│   ├── skill-builder/
│   ├── skill-editor/
│   ├── skill-importer/
│   └── <ein Ordner pro Skill>
├── scripts/                   build (.ps1/.py), validate, new, import, list, check-owner, guard-pr, repo-config
├── .github/                   Workflows (guard, check) und skill-admins.txt
└── dist/                      generiert, nicht in Git
```

## Konventionen

- **Sprachen:** nur Englisch und Deutsch. Skill-Logik, Skripte, Commit-Nachrichten und PRs sind auf Englisch. Deutsch steht in Auslöser-Formulierungen in der `description`, in Ausgabe-Templates für deutsche Ergebnisse (z. B. `references/de.md`) und in `README.de.md`. `README.md` und `README.de.md` müssen synchron bleiben.
- Skill-Namen sind `kebab-case`, und der Ordnername entspricht dem `name` im Frontmatter.
- Jede `SKILL.md` hat `name` und `description` oben sowie `version`, `owner` und `owner_github` unter `metadata:`. Andere Felder auf oberster Ebene können beim Upload abgelehnt werden. Die `description` entscheidet, wann die Skill auslöst – sorgfältig formulieren.
- Die Repo-URL nie von Hand in eine Skill schreiben: die Platzhalter oben verwenden.
- `scripts/validate-skill.ps1` prüft das alles, und `build.ps1` führt die Prüfung vor dem Zip-Build aus.
- Niemals `.zip`- oder `.skill`-Dateien committen. Sie werden von `build.ps1` / `build.py` erzeugt.
- Python-Skripte nutzen Python 3 ohne Abhängigkeiten außer `jsonschema`.
