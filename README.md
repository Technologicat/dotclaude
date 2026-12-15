# dotclaude

Configuration for [Claude Code](https://claude.com/claude-code), Anthropic's CLI coding agent, as used across my dev machines. It clones into `~/.claude/`, which is where Claude Code looks for its user-level config — so this repo *is* the config directory, not a template that gets copied into it.

Two audiences are served by the same files: a future me setting up a new machine, and anyone curious how a working AI-pair-programming setup is actually wired.

## The AI pair-sysadmin angle

Claude Code reads `CLAUDE.md` as context in every session, so the contents of this directory are not documentation *about* a tool — they are instructions *to* an agent that will act on them. That makes the repo simultaneously machine-readable config and human-readable documentation, and the same file has to work as both.

That dual role drives most of the design decisions here. Everything resident in `CLAUDE.md` competes for attention on every turn of every session, so the test for keeping something there is not "is it useful?" but "is it useful *often enough to be worth reading every time*?" Material that fails that test — how to set up CI, how to cut a release, how to write a changelog entry — moves into `skills/`, which load on demand when the task matches.

`CLAUDE.md` is nonetheless not small, and the honest reason is that a fair amount genuinely does earn its place every turn: house style, collaboration preferences, and a handful of rules whose whole job is to fire when you *weren't* thinking about them. A security rule that only loads once you've already gone looking for it has failed. So the split is an attention budget rather than a filing convention, and some things are worth their line in it.

## Why it's public

I keep no private GitHub repos and would like to keep it that way. So everything here is either public or it isn't in git at all — there's no middle tier. That constraint is what shapes the public/local split below: rather than making the repo private to protect a couple of files, the couple of files stay out of the repo.

## The public/local split

Two files are deliberately absent, gitignored, and hand-carried between machines:

- **`SECRET-SAUCE.md`** — a private `CLAUDE.md` fragment. `CLAUDE.md` ends with the line `@./SECRET-SAUCE.md`, which Claude Code resolves as an import at load time. When the file is absent — as on a fresh clone — nothing is imported and Claude Code does not complain.
- **`HARDWARE-NOTES.md`** — the machine's GPU inventory and benchmark numbers. Not secret, just specific: it describes one box, and a full parts-and-timings listing is more than a config repo needs to publish. Where a hardware fact is *load-bearing* for something tracked here, it stays tracked — `scripts/pin-gpu.sh` documents how CUDA and `nvidia-smi` order the GPUs differently, and why it pins by UUID, and `VKBASALT-SETUP.md` names the GPU its shader settings were tuned against.

Machine hostnames are treated the same way: tracked files refer to a machine by its role ("the personal machine", "the work machine"), never by name. Privacy is the reason it started, but not the best reason to keep it — a hostname names a *box*, while these docs describe a *role*, and boxes get replaced while roles persist. Naming by role means a doc doesn't quietly go stale the day the hardware is swapped out.

claude.ai has no import mechanism — its preferences field is one plain text blob — so `CLAUDE_webchat.md` carries the same `@./SECRET-SAUCE.md` placeholder and `scripts/build-webchat.py` expands it into a paste-ready blob.

## Deploying on a new machine

```bash
git clone git@github.com:Technologicat/dotclaude.git ~/.claude
```

Then copy `SECRET-SAUCE.md` and `HARDWARE-NOTES.md` in from an existing machine over whatever private channel you trust. Both are optional — Claude Code starts fine without them.

Restart Claude Code. `statusline.sh` needs `jq`; `scripts/build-webchat.py` needs `xclip`.

For the wider OS-level setup this sits inside — Python toolchain, editor, NVIDIA driver stack, and the rest — see [`NEW-MACHINE-SETUP.md`](NEW-MACHINE-SETUP.md).

Runtime state (`projects/`, `sessions/`, `memory/`, caches) is *not* synced. Each machine accumulates its own. Notably that includes Claude Code's auto-memory: a session on one machine won't know what a session on the other learned yesterday. That's a deliberate tradeoff, not an oversight.

## What's where

| Path | What it is |
|------|------------|
| [`CLAUDE.md`](CLAUDE.md) | Global instructions Claude Code loads every session — who I am, house style, conventions. |
| [`CLAUDE_webchat.md`](CLAUDE_webchat.md) | Backup of the claude.ai userPreferences blob. Its git history *is* the evolution of that wording. |
| [`NEW-MACHINE-SETUP.md`](NEW-MACHINE-SETUP.md) | Sysadmin checklist for bringing up a new Linux dev box. Baseline only — nothing machine-specific. |
| [`GAMING-SETUP.md`](GAMING-SETUP.md) | Steam/Proton, the Input Remapper udev fix, CRT post-processing. Opt-in: not part of baseline setup. |
| [`VKBASALT-SETUP.md`](VKBASALT-SETUP.md) | The vkBasalt build recipe that `GAMING-SETUP.md` leans on. Nontrivial to re-derive; archived deliberately. |
| [`STRATA-SETUP.md`](STRATA-SETUP.md) | Strata MoE inference server: where each default actually lives across its four config files, the API key, and how to check the live defaults. |
| [`settings.json`](settings.json) | Claude Code settings: permission allowlist, statusline, effort level. |
| [`statusline.sh`](statusline.sh) | Custom status line — venv, host, cwd, model, effort, context usage. |
| [`skills/`](skills/) | On-demand reference material (see below). |
| [`scripts/`](scripts/) | On PATH, because `CLAUDE.md` and the skills invoke them by bare name: `em` (open a file in the running Emacs), `api-inventory` (every public name in a Python tree, with signature and summary), `cc-toast` (desktop notification), `ci-watch` (wait for a commit's CI run and report it job by job, without waiting forever), `cc-context` (how full this session's context window is). Also on PATH, for typing by hand: `fleet-pull` (clone or fast-forward the whole project fleet), `nvidia-underclock` and `cpu-powercap` (trade speed for fan noise: lock the GPU clocks, cap the CPU package power), `pin-gpu` (run CUDA work on one GPU, named by a fragment: `pin-gpu 4090 CMD`, or `source pin-gpu 3070`). Run by path: `build-webchat.py` (preferences-blob expander), `check-move.py` (did moving a function change it?), `check-prose.py` (how hard a diff leans on "rather than", against a baseline of hand-written prose), `fleet-pull-selftest.sh` (`fleet-pull` against a throwaway fixture fleet), `run-on-internal-gpu.sh` (`pin-gpu smallest`, under the name existing shell functions source). Sourced, not run: `gpu-match.sh` (choose a GPU by a fragment of its name, for `pin-gpu` and `nvidia-underclock`). |
| [`icons/`](icons/) | Artwork for anything here that needs a picture — currently `cc-toast`, which uses `sparkle.svg`; `robot.svg`, `neural-net.svg` and `prompt.svg` are alternates. All four are one warm hue in two mid-tones, which is what keeps them legible whether the desktop theme is light or dark. Public domain — take them. |
| [`LICENSE.md`](LICENSE.md), [`LICENSE-CODE.md`](LICENSE-CODE.md), [`AUTHORS.md`](AUTHORS.md) | Three licenses for three kinds of content, and who wrote what. See below. |
| [`briefs/`](briefs/) | Archived design briefs. |
| `commands/` | Slash commands. Currently empty — the one that lived here became a skill. |

### Skills

[Skills](https://code.claude.com/docs/en/skills) are reference documents with a semantic trigger in their frontmatter: Claude Code loads one when the task at hand matches its description, and otherwise leaves it on disk. They're how this setup keeps deep reference material available without paying for it in every session's context.

- [`ci-setup`](skills/ci-setup/SKILL.md) — GitHub Actions, coverage and Codecov, cibuildwheel, PyPI trusted publishing, and supply-chain hardening (pinning actions to commit SHAs, least-privilege `GITHUB_TOKEN`).
- [`project-setup`](skills/project-setup/SKILL.md) — `pyproject.toml` and the PDM flow, Cython/meson-python builds, lockfile policy, the canonical lint config.
- [`release`](skills/release/SKILL.md) — tagging, CI-driven PyPI publishing, pre/post-release checklists, per-project release title themes.
- [`changelog`](skills/changelog/SKILL.md) — house style for changelog entries. Separate from `release` because entries get written when the bug is fixed, not when the release is cut.
- [`code-exploration`](skills/code-exploration/SKILL.md) — what exists in an unfamiliar codebase (`api-inventory`, in `scripts/`) and how it connects (static call and module dependency graphs via [pyan3](https://github.com/Technologicat/pyan)).
- [`cc-log-extract`](skills/cc-log-extract/SKILL.md) — distilling Claude Code session logs into readable Markdown.
- [`monthly-report`](skills/monthly-report/SKILL.md) — the cross-project monthly activity report, built from those logs.
- [`unpythonic`](skills/unpythonic/SKILL.md) — what [unpythonic](https://github.com/Technologicat/unpythonic) holds, and the contracts that are invisible at a call site.
- [`macro-enabled-python`](skills/macro-enabled-python/SKILL.md) — running, reading and debugging macro code: [mcpyrate](https://github.com/Technologicat/mcpyrate) and `unpythonic.syntax`.
- [`testing-macro-enabled-python`](skills/testing-macro-enabled-python/SKILL.md) — the macro-aware test framework that ships in `unpythonic.test`, usable from any project.

A skill's content lives wherever that content's natural home is. `ci-setup` and `project-setup` are personal sysadmin knowledge, so they're canonical here. `testing-macro-enabled-python` documents the public API of a published library, so it's a pointer — the real reference ships with the library, where it belongs. `cc-log-extract` splits the difference: the workflow recipe is canonical here, the tool it drives lives upstream.

## Runtime state, and the whitelist

Claude Code writes continuously into this directory — sessions, caches, shell snapshots, telemetry. So `.gitignore` is a whitelist: everything at the root is ignored by default and tracked files are opted in one at a time.

The upshot is that when a Claude Code release starts writing some new directory here, it is gitignored automatically and stays out of the repo until someone decides otherwise. A new entry showing up in `git status --ignored` is the safety net working, not a problem to fix.

Adding something on purpose is the other half, and it is the half git gives bad advice about. A new tracked directory — `icons/`, say — needs its own `!` line; the refusal you get without one recommends `git add -f`, which tracks the file and leaves the whitelist no longer a complete account of what's here.

## Licensing

Three licenses, because the repo holds three kinds of thing and one license would fit at most one of them well.

| What | License | |
|------|---------|---|
| The documentation — `CLAUDE.md`, the skills, the setup notes, this file | CC BY 4.0 | [`LICENSE.md`](LICENSE.md) |
| The code — `scripts/`, `tests/`, `githooks/`, and the config files | BSD 2-Clause | [`LICENSE-CODE.md`](LICENSE-CODE.md) |
| The artwork — `icons/` | CC0 1.0 | [`icons/LICENSE.md`](icons/LICENSE.md) |

Attribution rather than ShareAlike on the prose, deliberately: the point of publishing this is that people lift rules out of `CLAUDE.md` into their own config, and copyleft would make a public dotfiles repo that did so into a licensing problem. Credit is all that's asked.

The artwork is CC0 because it was drawn by a model to a brief, which is not enough human creative direction to support a copyright claim — so rather than assert one, the icons are dedicated to the public domain. [`AUTHORS.md`](AUTHORS.md) records who drew them, which is a separate question from who owns them, and the only one of the two with an answer.

## Provenance

This repo's design was hashed out in a Claude Code session and reviewed in a claude.ai session; the migration was then executed by Claude Code. The original brief is preserved verbatim in [`briefs/`](briefs/) as a record of the design rationale — including the parts that turned out to be wrong. Future briefs land alongside it.

The wider context for how these projects are built — the AI-collaboration ethnography, and the glossary of coined terms that the house style leans on — is [substrate-independent](https://github.com/Technologicat/substrate-independent).
