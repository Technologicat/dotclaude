---
name: project-setup
description: Reference for setting up a new Python project in the fleet, or modernizing an existing one — pyproject.toml and the PDM flow, Cython/meson-python editable install, lockfile policy, PEP 639 license metadata, the shared dev-dependency baseline, and the canonical ruff/cython-lint/flake8 configuration. Use when creating a new project, switching build system, adding or tuning lint config, or auditing an existing project's packaging metadata.
---

# Project setup

General reference for Python project setup and build-system modernization.
Covers pure-Python projects, Cython/meson-python projects, the shared dev
dependency baseline, and the canonical lint/style configuration.

Sibling skill: `ci-setup` covers CI workflow snippets, coverage, Codecov,
Dependabot, supply-chain hardening, and PyPI trusted-publisher setup. Lint
*configuration* lives here because it's a dev-setup concern first and a CI
concern second; `ci-setup` cross-references back.

**The working reference is `chandra`.** For a new pure-Python project, read its
`pyproject.toml`, `.github/workflows/` and `.gitignore` alongside this skill —
it carries the whole shape, publishing and coverage included, in a form that has
actually run. Prefer it over any frozen example, including a previous one of
ours: a project nobody changes has nothing forcing its config to stay current,
and `arxiv-api-search` had drifted (a stale badge, a missing `build-dist` job)
while still being cited here as the reference. What this skill is for is the
*why* behind chandra's choices, and the cases chandra does not cover — Cython
and meson-python most of all, where `pylu` is the smallest live example.

---

## Pure Python (PDM)

Standard flow:

    pdm config venv.in_project true       # once, globally; harmless to repeat
    pdm use 3.14                          # or whichever Python version is current
    pdm install                           # creates .venv, installs dev deps

Per-project CLAUDE.md should note the target Python version and any
project-specific setup (editable entry points, pre-commit hooks, etc.).

**Lay the code out as a package from the first commit**, `<project>/` with an
`__init__.py` and relative imports between its modules, even for a project that
starts as a few scripts or isn't meant to be distributed yet. The maintainer does
this by habit, which is why it went unsaid. A project that starts with loose
top-level modules installs them top-level the day it gets a console script, where
generic names (`ledger`, `expand`) can collide in a shared environment, and turning
it into a package afterwards means touching every import, and every copy of a
module that other parts of the project carry. (Live case, grimoire, 2026-11-27: its
shared modules began as a flat `lib/`, and became a package only after three ports
had copies of them.)

---

## Cython / meson-python

Extra steps on top of the pure-Python flow, because meson-python's editable
install has a landmine.

### The recipe

    pdm config venv.in_project true
    pdm use 3.14                                                # or whichever version is current
    pdm install                                                 # dev deps into .venv
    pdm run python -m pip install --no-build-isolation -e .     # editable install

### Required dev deps (Cython-specific)

`[dependency-groups].dev` in `pyproject.toml` must include these three,
*in addition to* the shared baseline below:

    "meson-python>=0.16",
    "meson",
    "ninja",

These are *not* enough as PEP 517 `build-system.requires`. They must be
in the venv itself.

### Why `--no-build-isolation`

meson-python's editable loader rebuilds the extension on import. At
install time it captures `self._build_cmd`, which points at the `ninja`
binary available *during that install*.

- `pdm install` alone runs the build backend in a throwaway PEP 517 overlay
  (`/tmp/pdm-build-env-XXXX-overlay/bin/ninja`) that gets torn down afterwards.
  Result: first import after a `.pyx` edit fails with `FileNotFoundError: .../ninja`.
- `pip install --no-build-isolation -e .` reuses the venv directly, so the
  loader records stable `.venv/bin/...` paths.

Having meson+ninja in the venv itself (not just `build-system.requires`)
is what makes this work.

### PATH note

The editable loader needs `meson` and `ninja` on `PATH`. If rebuild errors
occur: `export PATH="$(pwd)/.venv/bin:$PATH"` — or just wrap commands in
`pdm run`.

### Rebuild workflow

After modifying `.pyx`/`.pxd` files, the next import auto-rebuilds the
extension. No manual reinstall needed.

Old CLAUDE.md files that say "re-run `pdm install` to rebuild" are wrong —
`pdm install` sees the lockfile as synced and does nothing.

### Canonical wording for per-project README.md

Copy into the "Development setup" section:

> ```bash
> git clone <repo-url>
> cd <project>
> pdm install                              # creates venv, installs dev deps
> pip install --no-build-isolation -e .    # editable install (needs venv activated)
> ```
>
> The `--no-build-isolation` flag is required for editable installs with
> meson-python — the on-import rebuild mechanism needs build dependencies
> (Cython, NumPy, meson, ninja) to remain available in the environment,
> not just in a throwaway build-time overlay.
>
> **PATH note:** The meson-python editable loader needs `meson` and `ninja`
> on `PATH`. If you get rebuild errors, ensure the venv's `bin/` is on the path:
>
> ```bash
> export PATH="$(pwd)/.venv/bin:$PATH"
> ```
>
> **Note on editable installs:** After modifying `.pyx` or `.pxd` files, the
> next import auto-rebuilds the Cython extension — no manual reinstall step
> needed. For a clean non-editable build, use `pip install .` and reinstall
> after changes.

### Canonical wording for per-project CLAUDE.md

Copy into the "Build and Development" section:

> ```bash
> pdm config venv.in_project true
> pdm use 3.14                                                # or whichever version is current
> pdm install                                                 # dev deps into .venv
> pdm run python -m pip install --no-build-isolation -e .     # editable install
> ```
>
> Prefix commands with `pdm run` if the venv is not active.
>
> **Why `--no-build-isolation`:** meson-python's editable loader rebuilds
> the extension on import, so it needs `meson`, `ninja`, and Cython to
> remain available in the venv — not just in a throwaway PEP 517 overlay.
> PDM's default `pdm install` runs the backend in an isolated overlay whose
> `ninja` path gets burned into the loader and then disappears, causing
> `FileNotFoundError: .../ninja` on import. The `pip install --no-build-isolation -e .`
> form reuses the venv directly and produces a loader with stable paths.
>
> **PATH note:** The editable loader needs `meson` and `ninja` on `PATH`.
> If you get rebuild errors: `export PATH="$(pwd)/.venv/bin:$PATH"` (or just
> use `pdm run`).
>
> **Editable installs:** After modifying `.pyx` or `.pxd` files, the next
> import auto-rebuilds the extension — no manual reinstall needed.
> Alternatively, for a clean non-editable build, use `pip install .` and
> reinstall after changes.

### Recommended meson.build globals for new Cython projects

Two one-liners that cost nothing and disarm future landmines. Place after
the `project(...)` call in the top-level `meson.build`:

    add_project_arguments('-D_USE_MATH_DEFINES', language: 'c')
    add_project_arguments('-X', 'language_level=3str', language: 'cython')

**`_USE_MATH_DEFINES`:** no-op on Linux/macOS; on MSVC it makes `<math.h>`
expose `M_PI` and friends. Defensive even if no current code uses them —
the failure mode is a cryptic Windows-only build break when a future
`cdef` helper uses a math constant.

**`language_level=3str`:** replaces per-file `# cython: language_level = 3`
directives so new `.pyx`/`.pxd` files can't silently fall back to Cython's
default.

Note: in Cython ≥ 3.0, `3str` and `3` are functionally identical —
`Cython/Compiler/Main.py` literally has `if level == '3str': level = 3`.
The `3str` name is preserved as the canonical Cython-3 form (it's what
Cython's own "directive not set" warnings suggest) and self-documents
that the choice was made explicitly for Python-3 semantics. Prefer it
for new projects; `3` in existing code is equally correct, so don't
churn over it.

### Compiler flags

**Don't hardcode architecture-specific flags** (`-march=native`, `-msse`,
`-msse2`, `-mfma`, `-mfpmath=sse`, etc.) in `meson.build` or anywhere else
in the build system. Meson's `buildtype=release` gives `-O2`, which is
correct for distributed wheels — a wheel built with `-march=native` on a
machine with AVX-512 would crash on any CPU without it.

Users building from source who want architecture tuning can set `CFLAGS`
themselves:

    CFLAGS="-march=native" pip install --no-build-isolation .

**One flag is enough: `-march=native`.** The old `-msse -msse2 -mfma -mfpmath=sse`
incantation is cargo-cult from the mid-2010s and all four flags are either
no-ops or redundant on modern x86_64:

- `-msse`, `-msse2`: part of the x86_64 architectural baseline. Every
  x86_64 CPU has them; GCC enables them unconditionally on x86_64.
- `-mfpmath=sse`: GCC's default on x86_64 is already `sse`.
- `-mfma`: implied by `-march=native` on any CPU that actually has FMA
  (Haswell 2013 and later — essentially every live machine). On pre-Haswell
  x86_64 it would fail because the CPU doesn't have FMA at all.

So: if the README shows a CFLAGS example, use `CFLAGS="-march=native"` and
nothing else. Legacy `setup.py` files in older projects may still carry
the full incantation — strip it down when modernizing.

---

## License metadata (PEP 639)

New projects declare their license the PEP 639 way from the start — an SPDX
expression plus a glob of the license file(s) — *not* the deprecated
`License ::` trove classifiers. This emits Metadata-Version 2.4
(`License-Expression` / `License-File`), which is the current standard.

In `[project]`:

    license = "BSD-2-Clause"            # an SPDX expression, quoted string (NOT {text = ...})
    license-files = ["LICENSE.md"]      # glob(s); whatever the repo's license file is actually named

And **remove** any `License :: ...` line from `[project].classifiers` — the SPDX
expression supersedes it, and the two together trip a setuptools/twine warning.

Notes:
- The SPDX string is an *expression*, so compound licenses work
  (`"GPL-2.0-or-later"`, `"MIT OR Apache-2.0"`). Verify the exact identifier
  against the actual `LICENSE`/`LICENSE.md` text — e.g. a 2-clause BSD file is
  `BSD-2-Clause`, not a bare `BSD`. Validate with
  `python -c "from packaging.licenses import canonicalize_license_expression as c; print(c('BSD-2-Clause'))"`.
- `license-files` points at the file(s) on disk; the path is relative to the
  project root and globs are allowed (`["LICENSE*"]`).
- **Backend support:** pdm-backend supports PEP 639 (leave it unpinned → latest).
  meson-python needs **>= 0.17** for `license-files`; bump the
  `build-system.requires` pin if a Cython project is older than that.
- Don't repeat the license in module docstrings — the project-level
  `LICENSE`/`LICENSE.md` is the single source of truth.

The whole fleet was migrated to this on 2026-06-10; this is the reference form
for anything new.

---

## Shared dev dependency baseline

> **Adding a dependency here may not be enough.** Whether CI picks it up depends on how
> that project's CI installs: a `pdm install` job reads `[dependency-groups].dev` directly
> and needs nothing further, but a **raw-pip job** (every Cython/meson-python project, and
> Raven) installs an explicit list, and will not see what you added here. The dep must go
> in *both* places, and nothing checks that it did — the test fails on push, in a workflow
> you weren't editing. See the `ci-setup` skill, "How does CI install dependencies?".

Both pure-Python and Cython projects should have this in
`[dependency-groups].dev` in `pyproject.toml`:

    [dependency-groups]
    dev = [
        # Test
        "pytest>=8.0",
        "coverage",                # `coverage run -m runtests` / `coverage xml` for CI's coverage workflow
        "pip",                     # ensures `python -m pip` works in the venv

        # Linters (for local checks — CI also installs them separately)
        "ruff>=0.14.0",
        "flake8",                  # Emacs flycheck
        "autopep8",                # autoformat on save (Emacs)

        # Editor tooling (jedi-based IDE features in Emacs)
        "jedi>=0.19.2",
        "epc",                     # Emacs ↔ Python RPC
        "importmagic",             # auto-import suggestions

        # Release and CI-workflow tooling
        "build",                   # `python -m build --sdist` for pre-release sanity checks, matching the CI sdist job
        "pyyaml>=6.0.3",           # validate .github/workflows/*.yml from the dev venv without a separate pip install

        # Diagnostics
        "py-spy",                  # sampling profiler; attaches to a *running* process, no instrumentation
    ]

**`py-spy` earns its place on the "is it hung or is it working?" question**, which cProfile cannot
answer because it has to be in the process from the start. `py-spy dump --pid <pid>` prints a stack per
thread of an already-running program, and `py-spy top --pid <pid>` gives a live profile — so a batch job
that has gone quiet can be interrogated where it stands instead of being killed and re-run under a
profiler, which is often the one thing that will not reproduce it.

**It needs ptrace permission, and the default on Ubuntu denies it.** With
`kernel.yama.ptrace_scope = 1`, py-spy can only attach to its own descendants and otherwise reports
`Permission Denied`. Either run it under `sudo env "PATH=$PATH" py-spy ...`, or lift the restriction for
the session:

    sudo sysctl -w kernel.yama.ptrace_scope=0     # resets at reboot

Before reaching for it, note what needs no permissions at all and often settles the question: a process
holding file descriptors on its inputs (`ls -l /proc/<pid>/fd`) and a climbing `read_bytes` in
`/proc/<pid>/io` is doing I/O, not spinning. That is a *liveness* check rather than a *where* answer, so
it is complementary — but it costs one command and no privileges.

**Why the editor tooling is per-project, not global.** With `venv.in_project true`,
Emacs (pyvenv / anaconda-mode) selects each project's `.venv` interpreter when you
open a file in that project, and flycheck/company then invoke tools through *that*
Python. So the editor-side tools must live in each project's venv, not just in a
global install:

- `flake8` — flycheck's linter (`flycheck-python-flake8-executable` resolves to the
  venv's `python3`);
- `autopep8` — format-on-save;
- `jedi` — completion, go-to-definition, eldoc;
- `epc` — the Emacs↔Python RPC bridge jedi/anaconda use;
- `importmagic` — auto-import suggestions.

They're in the dev baseline (rather than installed once globally) precisely so that
opening any fleet project in Emacs yields a working IDE with no per-project fiddling.
(`pip` is listed for the same reason: a guaranteed `python -m pip` inside the venv.)

**`pdm add` rewrites `[dependency-groups]` and drops every comment in it.** The table above is heavily
commented for a reason — the `pytest-cov` note is what stops someone "fixing" Raven's CI to use
`pdm install` — and a single `pdm add -dG dev <pkg>` silently deletes all of it while the diff looks like
an ordinary one-line addition. Either edit the table by hand, or check `git diff pyproject.toml` after
and restore what went missing. (Observed on PDM 2.26, adding `py-spy` to Raven: one line added, ten
deleted. Again on PDM 2.28, adding `pycodestyle` to pyan.)

**A lock moves for one reason at a time: an edit, or an upgrade.**

- **After a dependency edit** — a package added or removed, a floor changed — relock with
  `pdm lock --update-reuse`. A plain `pdm lock` re-resolves every package and takes whatever is newest,
  so a one-line dependency change arrives with a lockfile full of unrelated upgrades. `--update-reuse`
  keeps every existing pin and resolves only what changed. (pyan, 2026-10-06: plain `pdm lock` moved
  `build` 1.4.3 → 1.6.1 among a thousand changed lines; `--update-reuse` changed only the content hash,
  `pycodestyle` being locked already as a transitive dependency.)
  - **Except after a `requires-python` change.** `--update-reuse` keeps the lock's *targets* too, and
    those are written from `requires-python` when the lock is first made. Lowering the floor afterwards
    leaves the lock targeting only the old range, and `pdm install` on the newly allowed Python refuses:
    `None of the lock targets matches the current env … No compatible lock target found`. Relock with
    `pdm lock --python ">=3.10"` (the new range), and check `[[metadata.targets]]` in the lock. A
    plain-pip venv never reads the lock, so it will not reproduce this; only a PDM install on that
    Python will. (spiritlevel, 2026-12-17: floor lowered from 3.11 to 3.10 after the first lock, and the
    3.10 CI job was the first to notice.)
- **Upgrading the tree is an act of its own**: a plain `pdm lock`, on purpose, as a pass with its own
  test run, and never folded into a commit that does something else. Small and frequent beats large and
  rare — the total breakage is about the same either way, but a batch of a week's upstream releases is
  a short list to bisect when something does break. Where Dependabot already forces a test run per weekly
  batch, the full re-lock rides on that run at no extra cost; Raven's `CLAUDE.md` has that loop, under
  "Dependency versions: CI moves first".

Both halves serve attribution, which lands in one of two places:

- **Where the lock is committed**, in the diff: the review of a one-line change should not have to wade
  through a thousand lines of upgrades, and an upgrade pass's diff doubles as its bisection list.
- **Where it is not** — libraries, and Raven while its lock is gitignored — in the environment: after a
  relock that mixed the two, a break in the local run cannot be pinned on the edit or on the upgrades.

Cython projects add on top:

    "Cython>=3.0",
    "cython-lint",
    "meson-python>=0.16",
    "meson",
    "ninja",

---

## When `pdm lock` stalls, or finishes with ancient versions

**A PDM lock holds one version of each package for every Python in its targets**, and the targets default to
`requires-python`. pip resolves for the one interpreter in front of it; PDM resolves for the whole range at once. So
a dependency whose own `requires_python` does not cover the project's whole range cannot be locked at that release,
and PDM looks for an older one. Three shapes, the first one silent:

- **A ceiling in a dependency, none in the project.** spaCy 3.8.21 (and its thinc and blis) declare `<3.16`; a
  project with `>=3.11` asks the lock to cover 3.16 and later too, which only releases predating the ceiling fit.
  The lock *finishes*, with spaCy 3.8.2 and, through its thinc, numpy 2.0.2, and nothing says why. Fix: give the
  project the same ceiling, with a comment naming whose it is, so it moves when theirs does.
  - **Our own `mcpyrate` and `unpythonic` declare such ceilings**, being AST users tested against a known set of
    Pythons. Any PDM project depending on them without a ceiling of its own meets this.
- **A hole in a dependency.** Every torchvision release declares `!=3.14.1,>=3.10`, so no release fits a range
  containing 3.14.1, and PDM backtracks through all of them: stopped after 41 minutes (Kokkoro, 2026-12-20).
  `requires-python` is the wrong place to exclude one patch release of the interpreter from the whole project;
  exclude it from the *lock's* targets instead, `pdm lock --python ">=3.11,<3.16,!=3.14.1"`.
- **A floor rising inside the range.** numpy 2.5 needs 3.12, so a lock that also covers 3.11 holds numpy 2.4 for
  every Python, and 2.4 has no 3.15 wheels: the install builds numpy from source on the newest Python. Fix: lock the
  range in parts, each resolved on its own, in one lockfile:

      pdm lock --python "==3.11.*"
      pdm lock --python ">=3.12,<3.16,!=3.14.1" --append

  That lock finished in 135 seconds (Kokkoro, 2026-12-20), against the stall above. Where the lock is not committed,
  the recipe belongs in the README's setup instructions, since every contributor's first `pdm install` would otherwise
  make its own lock and stall.

**Diagnose from the verbose log**, `pdm lock -v > lock.log 2>&1`, while it runs or after stopping it:

- **The backtracking package dominates the log.** In the torchvision case 3001 of 10040 lines named it, walking back
  through releases as `Adding requirement numpy(from torchvision 0.15.1)`, `0.15.2`, …
- **The silent case shows as `PackageWarning: Skipping numpy@2.5.5 because it requires Python>=3.12 but the lock
  targets to work with Python<3.16,>=3.11`.** These are printed for a few releases per package, not for every one,
  so count them by package (`grep -o "Skipping [A-Za-z0-9_.-]*@" lock.log | sort | uniq -c`) rather than reading
  the totals as the size of the problem.
- **Then check the result, not just that it finished:** `[[metadata.targets]]` in the lock, and the versions of the
  packages that matter against their latest releases. A lock that finished with a two-year-old spaCy is the first
  shape above.

---

## Lockfile policy

Whether to commit `pdm.lock` depends on what the project *is*, not what build
system it uses:

- **Libraries — don't commit.** End users install the library as a dependency
  in *their* environment, so the library's lockfile is irrelevant to their
  build. CI fresh-resolves every run against the declared dep floors in
  `pyproject.toml`, which is a feature: it catches upstream breakage against
  declared compatibility ranges early — exactly what a library author wants
  to know. Add `pdm.lock` to `.gitignore`.

- **Apps — commit.** Apps get deployed; reproducible builds matter. Commit
  `pdm.lock` alongside `pyproject.toml`. Make sure `pdm.lock` is *not* in
  `.gitignore` (PDM's default `.gitignore` templates sometimes include it,
  and uv-based legacy setups typically gitignore `uv.lock` too — remove both
  lines when converting).

**Dual-use (library + CLI)** projects — pyan3, chandra — count as
apps for lockfile purposes. The library-consumer case is unaffected by the
presence of a committed lockfile: consumers never see it, their resolver
works from the `pyproject.toml` declared deps. The CLI/contributor side
benefits from reproducible dev environments, so the tiebreaker goes to
"commit".

### Don't keep a fleet classification list here

A per-project list of who commits a lockfile is a cached copy of a fact that each
repo already answers authoritatively, and it rots. (There *was* one here, dated
2026-04-15; by mid-July it disagreed with reality for three of the eight projects
it named, and omitted a fourth entirely — worse than useless, because someone would
have "fixed" a repo to match it.)

Ask the repo instead:

```bash
git ls-files pdm.lock          # tracked → this project commits its lockfile
grep -n 'lock' .gitignore      # ignored → it doesn't
```

Then classify by what the project *is* — library, app, or dual-use — per the rule
above. If the repo disagrees with the rule, that's a finding to raise, not a
classification to record.

---

## Lint and style configuration

### Two-pass ruff in CI

CI runs ruff twice — once as a blocking check that ignores one rule, and
once as an advisory pass that checks only that rule:

    - name: Lint Python with ruff
      run: ruff check . --ignore SIM103
    - name: Lint advisories (non-blocking)
      run: ruff check . --select SIM103 || true

**Why:** `SIM103` (return-condition-directly) is useful advice but its
autofix damages multi-guard patterns where the nested `if` carries semantic
meaning separate from the outer guard. Running it as an advisory shows the
hints without failing the build.

If more rules go into the advisory bucket in the future, both steps should
grow in parallel (blocking pass adds `--ignore RULE`, advisory pass adds
`--select RULE`).

### cython-lint in CI (non-blocking)

    - name: Lint Cython
      run: cython-lint pylu/dgesv.pyx pylu/dgesv.pxd || true

Currently advisory-only because the tool has a known false positive on
relative cimports (`from . cimport dgesv` flagged as "imported but unused"
when the cimport is precisely what brings the `_c` functions into scope).

### Ruff config (canonical form)

Lives in each project's `pyproject.toml` under `[tool.ruff]`. Canonical
form — copy and adjust `target-version`:

    [tool.ruff]
    line-length = 130              # canonical default; bump per-project if clearly needed
    target-version = "py311"       # adjust per project — match requires-python floor
    exclude = [
        ".git",
        "__pycache__",
        "build",
        "dist",
        ".venv",
        "00_stuff",                # local non-tracked scratch area
    ]

    [tool.ruff.lint]
    select = ["E", "W", "F", "SIM"]
    ignore = [
        # pycodestyle
        "E203",   # whitespace before ':' — needed for slice alignment
        "E265",   # block comment should start with '# ' — commented-out code, markers
        "E301",   # expected 1 blank line — blank lines are semantic paragraph breaks
        "E302",   # expected 2 blank lines before def — same
        "E305",   # expected 2 blank lines after end — same
        "E306",   # expected blank line before nested def — same
        "E402",   # module level import not at top — conditional/deferred imports
        "E501",   # line too long — advisory, not enforced
        "E731",   # lambda assignment — closures are idiomatic in this codebase
        # flake8-simplify
        "SIM102",  # collapsible if — nested ifs often represent distinct semantic guards
        # Note: SIM103 (return condition directly) is intentionally NOT ignored here.
        # It is enabled as an advisory — CI runs it in a non-failing second pass.
        "SIM105",  # contextlib.suppress — try/except/pass is more flexible and explicit
        "SIM108",  # ternary instead of if/else — often less readable, no real gain
        "SIM114",  # combine if branches — match-casing style; autofix would damage semantics
        "SIM117",  # combine with statements — nesting shows parent/child relationships
        "SIM118",  # in-dict-keys — explicit .keys() marks the variable as a dictlike
        "SIM300",  # yoda conditions — natural reading order preferred
        "SIM910",  # dict.get with None default — explicit None documents programmer intent
    ]

    [tool.ruff.lint.per-file-ignores]
    "__init__.py" = ["F401", "F403"]  # re-exports via star-import

`per-file-ignores` is limited to `__init__.py`'s re-export pattern (PEP 8
`__all__` + `from submodule import *`). All other suppressions go at the
use site with `# noqa: CODE -- reason` (see `~/.claude/CLAUDE.md` rules).

**Line length:** 130 is the canonical default. Some projects may need
more (pydgq uses 200 because of long symbolic expressions in the numerics
code) — decide per project, but default to 130.

**Exclude note:** if a project has directories containing version-specific
syntax that would cause parse errors on older Pythons (e.g. a
`tests/test_code_312/` directory using 3.12+ `type` statements), add them
to `exclude` in `[tool.ruff]` *and* to the `exclude` line in any flake8
config. Both linters parse all files in their scope by default.

**Continuation-line indentation is checked by `pycodestyle`, not ruff.** Ruff has none of the `E12x`
rules, and `ruff format` would rewrite the fleet against the house style, so CI runs a check-only
`pycodestyle` step selecting the codes this config enforces (`E121`–`E125`, `E128`, `E129`, `E131`), with a
canary that proves the step still runs. The step, the code list and the canary are in the `ci-setup` skill
under "Continuation-line indentation"; which projects have it yet is tracked in the `~/.claude` repo's
`TODO_DEFERRED.md`.

### Cython-lint config

Lives in `pyproject.toml` under `[tool.cython-lint]`. Canonical form
(currently identical in pylu and pydgq — the only two projects using it):

    [tool.cython-lint]
    max-line-length = 200
    ignore = ["E115", "E201", "E202", "E221", "E231", "E302", "W293", "W391"]

### Flake8 (legacy, Emacs flycheck)

Flake8 is kept around as an advisory linter for Emacs flycheck integration.
Not used in CI (ruff is the CI linter).

**Active config is the global `~/.config/flake8`** — the single source of truth
flycheck reads, shared across all projects and edited in one place. CI does not
use flake8 at all; `[tool.ruff]` in each `pyproject.toml` is the enforced linter.
The authoritative file is `~/.spacemacs.d/flake8`, version-controlled with the Spacemacs
config and public at
[Technologicat/spacemacs.d/flake8](https://github.com/Technologicat/spacemacs.d/blob/master/flake8) — that repo *is* the archive, so no separate
dotfiles copy is needed. It is symlinked as `~/.config/flake8`. (autopep8's
`~/.config/pep8` is a separate whitelist, `~/.spacemacs.d/pep8`, since autopep8 ignores `# noqa`.) flycheck is pointed at the absolute path via `flycheck-flake8rc` in
`~/.spacemacs.d/init.el`.

**From the command line, pass it explicitly: `flake8 --config ~/.config/flake8 <paths>`.**
flake8 6.0 does not pick up `~/.config/flake8` by itself, so a bare `flake8` runs with
pycodestyle's defaults — 79 columns and the blank-line rules — and buries the few warnings
that matter under thousands the global config ignores. Nothing says the config was skipped;
the output just looks like a codebase in bad shape. (Verified 2026-09-16: 12 warnings on one
unpythonic module bare, none with `--config`.)

**Don't commit a per-project flake8 config.** The global is the only copy.

Some projects used to carry a `flake8rc` — a snapshot of the global, meant to make
the style travel with the repo. All of them were removed (2026-07-13), because
nothing read them: CI lints with ruff, and flycheck reads `~/.config/flake8` by
absolute path rather than the project copy. They had also all drifted from the
global, so they documented a ruleset nobody used. A wrong copy is worse than a
pointer. (Raven had already dropped its own when it adopted ruff, `89c76af`.)

**If you ever do add one back, do not name it `.flake8`, `setup.cfg` or `tox.ini`.**
flake8 auto-discovers those, so a project-level copy would silently *override* the
global on every `flake8 .` — and a copy that has drifted (they all do) means linting
against a stale ruleset without any indication. The old `flake8rc` name was safe
precisely because flake8 doesn't auto-discover it, which was luck rather than
design.

**Reference excerpt — not the source of truth.** The live config is
`~/.spacemacs.d/flake8` (public repo, cloned by `NEW-MACHINE-SETUP.md`, symlinked to
`~/.config/flake8`); recover it from there, not from here. This copy is reproduced so
the *ignore list is legible at the point of use* — which rules the house style
deliberately permits is a thing you need in front of you when reasoning about lint
config, and it's what makes it obvious that e.g. `E126`/`E127` must stay unselected
by any new formatting gate. Being a copy, it can drift: if it disagrees with
`~/.spacemacs.d/flake8`, the repo wins, and this block is what needs updating.

    [flake8]
    # ignore silly style items
    ignore =
        # too complex (mcgabe)
        C901,
        # overhanging indent
        E126,
        # continuation line over-indented for visual indent
        E127,
        # block comment should start with #
        E265,
        # expected 1 blank line, found 0
        E301,
        # expected 2 blank lines before def
        E302,
        # expected 2 blank lines after def
        E305,
        # expected blank line before nested def
        E306,
        # module level import not at top of file (can cause problems when autopep8 applies it without thinking)
        E402,
        # line too long >79 chars
        E501,
        # multiple statements on one line (def)
        E704,
        # do not assign a lambda expression, use a def (because autopep8 applies it blindly)
        E731,
        # whitespace before ':' (false positive on alignment and slices; Black/Ruff agree)
        E203,
        # `global x` as intent marker (reading, not assigning)
        F824,
        # line break before binary operator (PEP 8 recommends Knuth's style, i.e. break before)
        W503,
        # line break after binary operator
        W504
    exclude = .git,.venv,__pycache__,docs/source/conf.py,old,build,dist,node_modules,instance,00_stuff,00_old

**Rule-overlap note:** The flake8 ignore list and the ruff ignore list are
deliberately close but not identical — flake8 has legacy rules like `C901`
(mccabe complexity), `E126`/`E127` (continuation indent), `E704` (multiple
statements), `W503`/`W504` (line break around binary operators) that ruff
doesn't expose the same way. When the house style evolves, update both
configs in parallel.
