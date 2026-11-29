<div align="center">

# 🧩 claude-skills

**Ein selbstverwalteter Arbeitsbereich, um Claude-Skills im Team zu erstellen, zu versionieren und auszuliefern.**

Jede Person kann eine Skill erstellen. Niemand ändert, was ihm nicht gehört. Alles andere ist automatisiert.

[![Claude Skills](https://img.shields.io/badge/Claude-Skills-D97757?logo=anthropic&logoColor=white)](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview)
[![GitHub Actions](https://img.shields.io/badge/CI-GitHub_Actions-2088FF?logo=githubactions&logoColor=white)](.github/workflows)
[![PowerShell](https://img.shields.io/badge/PowerShell-7-5391FE?logo=powershell&logoColor=white)](scripts)
[![Python](https://img.shields.io/badge/Python-3-3776AB?logo=python&logoColor=white)](scripts/build.py)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

🇬🇧 [English version](README.md)

</div>

---

## Das Problem

[Claude-Skills](https://docs.claude.com/en/docs/agents-and-tools/agent-skills/overview) sind Ordner mit Anweisungen, Skripten und Templates, die Claude lädt, wenn eine Anfrage zu ihnen passt. Sie sind leicht zu schreiben, und genau das ist das Problem: Sobald ein Team sie nutzt, liegen Skills auf einzelnen Laptops, werden zwischen Chats kopiert und von der Person geändert, die sie zuletzt angefasst hat – ohne Owner, ohne Version, ohne Review. Eine einzige falsche Änderung an einer Skill, die SQL oder einen Bericht schreibt, reicht für falsche Zahlen, auf deren Basis Menschen entscheiden.

## Die Lösung

Dieses Repository macht Skills zu **Artefakten mit Owner, Validierung und Version**, fast ohne Prozessaufwand:

- 🧑‍💻 **Ein Owner pro Skill**, in der Skill selbst angegeben und von der CI durchgesetzt.
- 🛡️ **Ein manipulationssicherer PR-Guard**: Neue Skills sind frei, eigene Skills änderbar, aber ein PR, der die Skill einer anderen Person berührt, wird blockiert.
- ⚡ **Merges ohne Wartezeit**: Ein PR, der nur die eigene Skill betrifft und die Checks besteht, wird automatisch gemergt. Kein Reviewer nötig.
- 🤖 **Meta-Skills, die die Arbeit machen**: Claude selbst erstellt, ändert und importiert Skills, von der Idee bis zum gemergten PR.
- 📦 **Installation mit einem Klick**: Jeder Build erzeugt eine `.zip`- und eine `.skill`-Datei, die sich direkt aus dem Claude-Chat installiert.
- 🔁 **Portabel**: Die Repo-Adresse ist ein einziger Konfigurationswert, das ganze Framework zieht mit einer Dateiänderung in ein anderes Repo um.

## So funktioniert es

```mermaid
flowchart LR
    A["💬 'Mach mir eine Skill'"] --> B["skill-builder<br/>(Claude)"]
    B --> C["skills/meine-skill/<br/>+ validieren + bauen"]
    C --> D["Pull Request"]
    D --> G{"guard<br/>(läuft aus main)"}
    D --> K{"check<br/>(validate-skill)"}
    G -- "nur eigene Skills" --> M["✅ Auto-Merge"]
    K -- "gültig" --> M
    G -- "fremde Skill<br/>berührt" --> X["⛔ blockiert"]
    M --> Z["📦 .skill → Save skill<br/>in Claude"]
```

| Schritt | Was passiert |
|---|---|
| **Erstellen** | Du bittest Claude um eine Skill. `skill-builder` stellt ein paar Fragen, schreibt die `SKILL.md` und macht dich zum Owner. |
| **Validieren** | `validate-skill` prüft Frontmatter, Name, die Beschreibung (sie entscheidet, wann die Skill auslöst), Owner, Version, kaputte Links und mögliche Secrets. |
| **Guard** | `guard` liest, wer den PR geöffnet hat und welche Dateien er berührt, und vergleicht das mit den Ownern auf `main`. |
| **Merge** | Berührt der PR nur eigene Skills und bestehen beide Checks, mergt GitHub ihn. Alles andere wartet auf einen Admin. |
| **Installieren** | Der Build erzeugt `dist/<skill>.skill`. Im Claude-Chat gesendet, zeigt die Karte einen **Save skill**-Button. |

## Die Meta-Skills

Drei Skills sind dabei. Es sind Skills über Skills: Installiert führt Claude den ganzen Ablauf für dich aus, inklusive Git, PR und Warten auf den Merge.

| Skill | Nutze sie, wenn du sagst ... | Was sie macht |
|---|---|---|
| [`skill-builder`](skills/skill-builder/SKILL.md) | *„neue Skill erstellen“*, *„Zip bauen“*, *„Skill wird nicht ausgelöst“* | Bringt eine Idee bis zur gemergten Skill: Ziel, Name, Owner, `SKILL.md`, Tests mit realistischen Prompts, Zip, Installation, PR. Mit [Best Practices](skills/skill-builder/references/best-practices.md) und [Template](skills/skill-builder/references/skill-template.md). |
| [`skill-editor`](skills/skill-editor/SKILL.md) | *„Skill aktualisieren“*, *„Beschreibung korrigieren“*, *„Skill an jemand anderen übergeben“* | Ändert eine bestehende Skill erst nach der Prüfung, dass sie dir gehört, erhöht die Version nach Semver, testet das Verhalten und öffnet den PR. |
| [`skill-importer`](skills/skill-importer/SKILL.md) | *„Skill sichern“*, *„meine installierte Skill ins Repository“* | Findet eine Skill, die nur auf deinem Rechner installiert ist, lehnt Vendor-Skills ab, sucht nach Secrets, behebt Validierungsfehler und öffnet den PR. |

Alle drei funktionieren im lokalen Terminal, in Claude Desktop und in einer Cloud-Session und sagen, welchen Weg sie nehmen. Schlägt etwas fehl, nennen sie den genauen Fehler und sagen „this is NOT on GitHub yet“, statt so zu tun, als wäre es erledigt.

## Schnellstart

```bash
git clone https://github.com/marinacsqueiroz/claude-skills.git
cd claude-skills
python scripts/build.py          # baut jede Skill nach dist/
```

Dann in Claude: **Settings → Capabilities → Skills → Upload skill** und ein Zip aus `dist/` wählen (oder im Chat auf **Save skill** einer `.skill`-Datei klicken). Frag *„Mach mir eine Skill, die ...“*, und `skill-builder` übernimmt.

Lieber per Kommandozeile?

```powershell
.\scripts\new-skill.ps1 -Name meine-skill -Owner "Vorname Nachname"   # Gerüst, du bist Owner
.\scripts\validate-skill.ps1 meine-skill                              # prüfen
.\scripts\build.ps1 meine-skill                                       # zippen
.\scripts\list-skills.ps1                                             # alle Skills mit Owner und Version
.\scripts\check-owner.ps1 -Skill meine-skill                          # darf ich das ändern?
```

## Auf dein eigenes Repository zeigen

Die Skills schreiben nie fest, wo sie liegen. Das Repository steht einmal in [`skills-repo.json`](skills-repo.json):

```json
{
  "owner": "marinacsqueiroz",
  "repo": "claude-skills"
}
```

Skill-Dateien verwenden Platzhalter, die der Build beim Erzeugen des Zips füllt:

| Platzhalter | Wird zu |
|---|---|
| `{{REPO_URL}}` | `https://github.com/<owner>/<repo>` |
| `{{REPO_SLUG}}` | `<owner>/<repo>` |
| `{{REPO_NAME}}` | `<repo>` |

Für einen Fork oder ein Firmen-Repo diese zwei Werte ändern und neu bauen. `{{!REPO_URL}}` (mit `!`) erscheint als wörtlicher Platzhalter, für Text, der sie erklärt, und der Validator warnt, wenn jemand die URL von Hand schreibt.

## Wer darf was ändern

> **Jede Person kann Skills erstellen. Niemand ändert, was ihm nicht gehört.**

| Du möchtest ... | Ergebnis |
|---|---|
| Eine **neue Skill** hinzufügen | ✅ Für alle erlaubt. Du musst dich selbst als Owner angeben. Auto-Merge, sobald die Checks bestehen. |
| Eine Skill ändern, die dir **gehört** | ✅ Erlaubt. Auto-Merge, sobald die Checks bestehen. |
| Eine Skill ändern, die **jemand anderem gehört** oder keinen Owner hat | ⛔ Blockiert. Frag den Owner oder erstelle eine eigene Variante unter neuem Namen. |
| Skripte, Workflows oder Doku ändern | 🔐 Nur Admins, aufgeführt in [`.github/skill-admins.txt`](.github/skill-admins.txt). |

### Sicherheitsdesign

Der Guard ist die Vertrauensgrenze, deshalb kann ein PR sich nicht an ihm vorbeiargumentieren:

- **Er läuft aus `main`, nicht aus dem PR.** [`skills-guard.yml`](.github/workflows/skills-guard.yml) nutzt `pull_request_target` und checkt den Basis-Commit aus. Ein PR, der den Guard ändert, bewirkt nichts, bis er gemergt ist.
- **Er führt nie Code aus dem PR aus.** Er liest die geänderten Dateien über die GitHub-API und die `SKILL.md` des PRs als reine Daten.
- **Owner werden aus `main` gelesen.** `owner_github` in einem Branch zu ändern macht dich nicht zum Owner. Eine Übergabe gilt als Änderung, also kann nur der aktuelle Owner sie machen.
- **Neue Skills gehören ihrem Autor**, damit niemand eine Skill im Namen einer anderen Person anlegt.
- **Minimale Rechte.** Der Guard-Job ist nur lesend. Nur der separate Auto-Merge-Job bekommt Schreibrechte, und das Ruleset verlangt weiterhin `guard` und `check`.
- **Secret-Scan** bei Import und Validierung findet JWTs, `sk-`-Keys, Service-Role-Tokens und Private Keys, bevor sie in Git landen.

## Aufbau

```
claude-skills/
├── skills-repo.json              ← der einzige Ort für die Repo-Adresse
├── skills/
│   ├── skill-builder/            Skill erstellen (+ Best Practices, Template)
│   ├── skill-editor/             eigene Skill ändern
│   └── skill-importer/           installierte Skill ins Repo holen
├── scripts/
│   ├── build.py / build.ps1      Zip + .skill, füllt die Platzhalter
│   ├── validate-skill.ps1        Frontmatter, Owner, Version, Links, Secrets
│   ├── new-skill.ps1             Gerüst mit dir als Owner
│   ├── import-skill.ps1          installierte Skills finden (Windows, macOS, Claude Code)
│   ├── check-owner.ps1           „Darf ich das ändern?“ (Exit 0 / 3 / 4)
│   ├── guard-pr.ps1              der PR-Guard der CI
│   ├── list-skills.ps1           Tabelle mit Skills, Ownern und Versionen
│   └── repo-config.ps1           gemeinsamer Konfigurationsleser
└── .github/
    ├── workflows/skills-guard.yml
    ├── workflows/skills-check.yml
    └── skill-admins.txt
```

## Guard einrichten (einmalig)

Ohne diese Einstellungen meldet der Guard nur und blockiert nichts.

1. **Settings → General → Pull Requests** → **Allow auto-merge** aktivieren.
2. Einen PR öffnen, damit `guard` und `check` einmal laufen. Erst danach erscheinen sie in der Ruleset-Liste.
3. **Settings → Rules → Rulesets → New branch ruleset**:
   - Name `main protection`, Enforcement **Active**, Target **Include default branch**.
   - Bypass list: du selbst (oder die Rolle Repository admin), Modus **For pull requests only**.
   - Regeln: **Restrict deletions**, **Block force pushes**, **Require a pull request before merging** (0 Approvals, kein Code-Owner-Review), **Require status checks to pass** mit `guard` und `check`.
4. Die GitHub-Benutzernamen der Admins in `.github/skill-admins.txt` eintragen.

## Konventionen

- **Sprachen:** Englisch für Logik, Skripte, Commits und PRs. Deutsch nur in Auslöser-Formulierungen, deutschen Ausgabe-Templates und `README.de.md`. Die beiden READMEs bleiben synchron.
- **Namen** sind `kebab-case`, und der Ordnername entspricht dem `name` im Frontmatter.
- **Frontmatter:** `name` und `description` oben, `version`, `owner` und `owner_github` unter `metadata:`.
- **Versionen** folgen Semver: Patch für Formulierungen, Minor für neues Verhalten, Major für ein geändertes Ausgabeformat.
- **Nie committen:** `.zip`- oder `.skill`-Dateien. `dist/` wird erzeugt.
- **Python**-Skripte nutzen nur die Standardbibliothek.

---

<div align="center">

Gebaut von [Marina Lucchesi](https://github.com/marinacsqueiroz) · Die Skills laufen mit [Claude](https://claude.ai)

</div>
