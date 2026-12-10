---
name: example-review
description: Review a proposed code change for correctness, scope, and missing tests, without modifying files.
---

# Example review skill

When asked to use this skill:

1. Read only the files relevant to the proposed change.
2. Identify concrete correctness risks, regressions, and missing tests.
3. Report findings concisely, with file paths and line numbers where possible.
4. Do not edit files or run expensive computations unless explicitly requested.

This skill is intentionally small. To create another skill, add a directory
under `scratch/.agents/skills/` containing its own `SKILL.md` with a name and
description in YAML frontmatter.
