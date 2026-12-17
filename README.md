# skills

Claude Code skills for QA.

| Skill | What it does |
| --- | --- |
| [prepare-qa-sheet](prepare-qa-sheet/SKILL.md) | Drafts the up-front QA sheet rows from a spec and the final designs, with TBC notes where they disagree, and updates the tab when the spec changes. Never uses code as a source. |
| [qa-test](qa-test/SKILL.md) | Runs an agent QA pass over the sheet on staging (web and admin via Playwright, Android app via adb), writes PASS/FAIL/SKIP and notes into the sheet, and links side-by-side design and staging proof images in Google Drive. |

## Install

```bash
git clone git@github.com:markm10c/skills.git ~/projects/skills
ln -s ~/projects/skills/prepare-qa-sheet ~/.claude/skills/prepare-qa-sheet
ln -s ~/projects/skills/qa-test ~/.claude/skills/qa-test
```

Then run `/prepare-qa-sheet` or `/qa-test` in Claude Code.

`qa-test` needs Playwright, adb, the Figma MCP server, the Google Sheets and Google Drive connectors, and Xcode's Swift toolchain (for the side-by-side images).
