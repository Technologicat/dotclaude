# Deferred TODOs

<!-- New items go below this line. -->

## cpu-powercap on the AI server, which has no RAPL power limit

*Cluster: fan noise · Cost: S–M (frequency route); ? (ryzenadj) · Gate: none for the frequency route · Filed: 2026-12-15 · See also: `scripts/cpu-powercap.sh`, `scripts/nvidia-underclock.sh`*

`cpu-powercap` writes RAPL power limits, and the AI server's AMD package domain (`/sys/class/powercap/intel-rapl:0`)
has none: `energy_uj` is there, `constraint_*` files are not (checked 2026-12-15), so the script has nothing to
write and is not symlinked there. The maintainer wants the cap on that machine too.

- **Frequency route**: the CPU runs `amd-pstate-epp`, whose `scaling_max_freq` (now 5187500 kHz, the hardware
  maximum), `boost` and `energy_performance_preference` (now `balance_performance`) are per-CPU sysfs files. A cap
  there is a clock cap, like `nvidia-underclock`'s, so it cuts power by an amount that depends on the load. The
  snapshot-and-restore of `cpu-powercap` carries over. `watch` can still show package power, from the `energy_uj`
  counter, or from `turbostat`, if it reads this CPU.
- **Power route**: `ryzenadj` sets an AMD APU's power limits (STAPM, fast and slow PPT), which is the closer match
  to what the script does on Intel. Not installed, and whether it supports Strix Halo is not checked.

Either way the open design question is the interface: one `cpu-powercap` that picks its mechanism by what the
machine has, or a sibling script.

## Python dependency updates and security alerts, fleet-wide

*Cluster: supply-chain · Cost: ? (the candidate below is M per repo, less once one is a template) · Gate: a design discussion · Filed: 2026-11-19 · See also: the `ci-setup` skill, "Dependabot"*

Dependabot keeps the fleet's pinned GitHub Actions current, but for Python dependencies it does nothing outside
Raven, and it cannot: its docs (read 2026-11-19, in m97's session) list pip, pip-compile, pipenv, Poetry v2 and
uv, plus PEP 621 `pyproject.toml` files under `pip`; PDM and `pdm.lock` are not mentioned. Turning on the `pip`
ecosystem in a PDM project would bump a floor in `pyproject.toml` and leave `pdm.lock` behind, and `pdm install`
in CI refuses a lock out of step with `pyproject.toml`, so every such PR would arrive red. Transitive
dependencies, which are most of a lockfile (m97: one direct dependency, about seventy locked), would not be
covered at all.

- **Security alerts probably have the same gap.** They come from the dependency graph, and GitHub's announcement
  of Python support in it (2026-04-23) names pip, uv and Poetry, not PDM; not checked against what a fleet
  repo's graph actually shows.
- **The main candidate is a scheduled upgrade workflow**: weekly `pdm lock` plus the test suite, opening a PR
  with the result. Costs: a third-party action to pin and vet (peter-evans/create-pull-request is the usual
  one); a job holding `contents: write` and `pull-requests: write`, against the read-only default; and a PR
  opened with `GITHUB_TOKEN` does not trigger the CI workflow, so the job has to run the tests itself.
- **Moving to uv, which Dependabot supports lockfile and all, was considered and declined**: the maintainer
  prefers PDM, and the fleet stays on it (2026-11-19).

The motive is the rise in cyberattacks in 2026, and two things make it pressing here (maintainer,
2026-11-19):

- **The supply chain**, which every project in the fleet depends on.
- **Services on the local network**, such as m97 and raven-server: there an outdated dependency is attack
  surface for anyone who gets into the user's network.

What has to come out of the discussion is one solution for the whole fleet rather than one per project.

## A type checker, fleet-wide

*Cluster: ? · Cost: ? (a measuring run first is S) · Gate: the corpus filter's v1, being built · Filed: 2026-10-22*

Wanted only if the type system works *for* us rather than against us, the fleet being dynamically typed by
preference (maintainer, 2026-10-22). The motive is call signatures: a positional argument passed to a
keyword-only parameter is caught today only at run time, and a checker would catch it before. Adopted fleet-wide
in one sweep where it applies; the Cython modules are out of scope.

Start by measuring rather than adopting: one permissive run (mypy or pyright, defaults rather than strict)
over the largest codebase, Raven, with the errors counted by kind, to see whether they are findings or noise.
Whether the defaults really leave unannotated code alone, as recalled, is part of what to check.

In numerics a classic type system says little, every argument being a `float` or an array; keyword-only
parameters are what tell those apart, and units or shapes would be the type system worth having there.

## Pin LM Studio's npx-fetched MCP servers

*Cluster: lmstudio-mcp · Cost: S · Gate: after the vacation week · Filed: 2026-10-11*

Two of the four servers in `~/.lmstudio/mcp.json` are fetched by npx unpinned: `open-meteo-mcp-server`
(one individual maintainer) and `@playwright/mcp` (Microsoft). On a cache miss npx runs whatever version
is current, with the user's permissions, so a poisoned release reaches the machine with no install step to
notice it at. The other two are already fixed artifacts: the filesystem server is a release binary, and
mcp-shell is a clone built against upstream's committed `package-lock.json`.

The fix is the one `NEW-MACHINE-SETUP.md` already names under "LM Studio MCP servers":
`npm install -g <pkg>@<version>` and point `command` at the installed binary. Vet the version first, then
do it on both machines and update the doc's `mcp.json` to match.

Found while reviewing `npm audit` for mcp-shell on maia. The audit's six findings were judged not
exploitable here — five are DoS bugs in the `lint-staged` devDependency, and the SDK's DNS-rebinding
advisory concerns the HTTP transport, where mcp-shell uses stdio.

## mcp-shell is on MCP SDK 0.6.0, and upstream has gone quiet

*Cluster: lmstudio-mcp · Cost: ? · Gate: tentative — only if the port is small · Filed: 2026-10-11*

`hdresearch/mcp-shell` depends on `@modelcontextprotocol/sdk` ^0.6.0; current is 1.x, a breaking bump.
Nothing known is exploitable through it today (stdio transport only), but an SDK that old will drift out
of step with clients eventually, and the repo's last commit is 2025-12-15. If upstream stays quiet, the
port may become ours — as a PR, or a fork. Worth doing only if it turns out small; size it first.

## Whitespace checking fell out of the fleet when it moved to ruff

*Cluster: lint-config · Cost: M · Gate: none — **raised by Juha 2026-08-25**, "needs a solution fleet-wide, soon-ish, but not tonight" · Filed: 2026-08-25*

**ruff's default rule set does not include pycodestyle's whitespace checks.** It selects E4/E7/E9 plus F;
E1 (indentation), E2 (whitespace), E3 (blank lines) and the W codes are simply not enabled. Every fleet
project moved to ruff as its primary linter, so those checks stopped running everywhere at once, and
nothing announced it — a green `ruff check` reads exactly as it did before.

**The drift is real and measurable.** Raven, 2026-08-25, running the still-present legacy `flake8rc`:

| | findings | what they are |
|---|---|---|
| vendored trees | 29 | code ruff is configured to skip; `flake8rc` had not been told, so pure editor noise |
| deliberate style | 44 | aligned literals (E241/E272), one-line stub classes (E701), tight `{'='*70}` (E226) |
| genuine slips | 15 | continuations under-indented by one space, surplus blank lines, blank line at EOF |

The 15 were repaired and the 29 excluded in Raven the same day; the 44 were left, being a policy question
rather than a defect. What makes this worth fixing fleet-wide rather than per project: **one of the 15 was in
a file written that day**, ruff-clean throughout. New code drifts in through the gap as fast as old code is
cleaned out of it, so a sweep without a check is wasted.

Three ways, and the third is already argued against:

- **Enable the codes in ruff** — `select` E1/E2/E3/W, then `ignore` the deliberate-style codes with the
  reasons, the way `flake8rc` already carries fourteen of them under "silly style items". One config, one
  linter, CI enforces what the editor shows. Probably the answer, and it wants doing per project since each
  has its own backlog to clear first.
- **Keep flake8 for whitespace and run it in CI too.** Two linters to configure and keep in step forever,
  and the fleet has just spent effort getting to one.
- **Adopt a formatter** (`ruff format`, Black) — **rejected, and the reason should outlive the suggestion**:
  this fleet aligns literals on purpose and treats the alignment as load-bearing (`__all__` groupings, the
  columns in `_GPU_BACKENDS`, fixture tables read as tables). A formatter would reflow all of it and keep
  reflowing it, which is a fight with the house style rather than an enforcement of it.

Whichever is chosen, `flake8rc`'s exclude list wants deleting or syncing at the same time: it is what Emacs
flycheck reads, and it drifted from `pyproject.toml`'s in every project that ever excluded a vendored tree.

## Fork `humanizer` and tune it to this fleet's writing

*Cluster: prose · Cost: M · Gate: none · Filed: 2026-08-19 · See also: `scripts/check-prose.py`*

[`blader/humanizer`](https://github.com/blader/humanizer) is a Claude Code skill that rewrites AI-sounding
prose, two passes against 35 Wikipedia-derived patterns. Juha wants one matched to his own style
(2026-08-19). **Off the shelf it would fight the house style**: it flags em dashes, which `CLAUDE.md`
mandates, and it targets "not X, it's Y", which the measurement below says is not this model's habit at all.

What a fork should be tuned against, measured 2026-08-19, `rather than` per 1000 words:

| hand-written | | agent era | |
|---|---|---|---|
| pylu | 0.00 | `raven/common/gui` | 1.50 |
| wlsqm | 0.02 | `raven/.../fdialog.py` | 3.78 |
| pydgq | 0.03 | | |
| extrafeathers | 0.03 | | |
| randomthought | 0.06 | | |
| unpythonic | 0.08 | | |
| mcpyrate | 0.11 | | |

Seven hand-written corpora, some 590k words across numerics, FEM, ML and macro tooling, land between 0.00
and 0.11. Agent-written code sits fourteen to seventy-five times higher.

Two markers that look like the same problem and are not. `instead of` runs at 0.12–0.54 on *both* sides, so
it is ordinary English. "not X, it's Y" runs 0.05–0.07 hand-written and 0.00–0.06 agent-era — a human's
occasional construction here, and Juha's read is that it belongs to GPT and Qwen (he uses neither for prose;
Qwen's contributions to Raven are small and much rewritten since — see `AUTHORS.md`). So essentially the
entire anomaly is **one phrase**, and a general list of AI tells would bury it among thirty-four others.

`scripts/check-prose.py` already does the measuring half, and deliberately does not rewrite. The fork would
be the rewriting half, and the same finding should discipline it: a general list of AI tells buries a
specific habit that a single number exposes.

## Survey `unpythonic.syntax`'s docstrings against the "what belongs in a docstring" list

*Cluster: docstring-rules · Cost: S · Gate: none · Filed: 2026-08-19*

The docstring rule in `CLAUDE.md` now says a docstring holds arguments, return value and which cases are
handled, and that a second paragraph outside those three is a comment in the wrong place. That list was
written from ordinary function docstrings.

**`unpythonic`, and `unpythonic.syntax` especially, carries docstring material that plainly belongs to the
caller and fits none of the three** (Juha, 2026-08-19). What that material *is* has not been characterized —
naming it is the work here, and guessing at it in advance is how the list would acquire a category nobody
needed.

So: read those docstrings, name the categories actually present, and either widen the list or state why the
macro layer is a genuine exception. Until then the three-item list should be read as provisional rather than
as exhaustive, and a docstring that seems to need something else is evidence for this item rather than a
violation.

## Add `~/.spacemacs.d` to the fleet, after the personal machine's reinstall

*Cluster: personal-machine-reinstall · Cost: S · Gate: the personal machine's OS reinstall · Filed: 2026-08-03*

`Technologicat/spacemacs.d` is checked out at `~/.spacemacs.d` on both machines and
belongs in the project list on the same reasoning that put `dotclaude` there: config
that lives outside `~/Documents/koodit`, is on GitHub, and silently drifts between
machines.

**Blocked, and the block is the point.** The repo has moved on for the work machine's
newer Emacs/Spacemacs; the personal machine is still on the older pair, with a locally
modified `init.el` (its HEAD is at `fa49f14`, 2026-04-11). Adding it to the table now
would mean the next `fleet-pull.sh` run on the personal machine pulls config written
for software that is not installed there — and the stash-pop would put the local
`init.el` edits straight into the collision path. So: not until the personal machine's
OS upgrade, which is planned as a full reinstall and cleanup.

When that lands, the change is three lines: an entry under **Harness (not code)** in
`CLAUDE.md`, a row in the `PROJECTS` table in `scripts/fleet-pull.sh` carrying the
explicit path `$HOME/.spacemacs.d`, and an alternation for it in the CLAUDE.md
cross-check regex in `check_project_list` (which currently matches only the `koodit`
paths and `~/.claude`).

Noticed while adding dotclaude to the fleet (2026-08-03).

## Find out what `libturbojpeg0-dev` in `NEW-MACHINE-SETUP.md` is for

*Cluster: personal-machine-reinstall · Cost: S · Gate: the personal machine's OS upgrade · Filed: 2026-09-16*

The first `apt install` line in `NEW-MACHINE-SETUP.md` lists `libturbojpeg0-dev`. On the
personal machine it will not install: `libjpeg-turbo8` and `libjpeg-turbo8-dev` there are
`1:2.1.5-3+22.04+jammy+release+build6`, from an apt source no longer configured, and the
`-dev` package wants the stock `2.1.2` beside it. Removing the library would take most of
the desktop with it, and downgrading drags in unrelated upgrades, so it was left out.

Raven does not need it at runtime: PyTurboJPEG loads `libturbojpeg.so.0` from the runtime
package, and a JPEG encode/decode round trip worked without the `-dev` package. It was
probably needed for something at some point, though. The line predates `~/.claude` going
under git (`feba043`), so the history does not say what for. Candidates worth checking
first are whatever builds against the TurboJPEG headers: a from-source build of
PyTurboJPEG, Pillow, or something in the avatar/video stack.

On the reinstall, a stock libjpeg makes the package installable again. Settle whether
anything uses it, then either note the reason in the setup doc or drop it from the line.

Noticed while bringing the personal machine's packages up to the setup doc (2026-09-16).

## Python 3.15: a cleanup pass once it goes final

*Cluster: python-3.15 · Cost: mechanical · Gate: CPython 3.15 final, a ruff that parses PEP 798, SciPy `cp315` wheels · Filed: 2026-08-14*

**The support pass is done and released, 2026-08-18.** Every project that can take 3.15 has it,
and everything that ships to PyPI has shipped:

| release | what it was |
|---|---|
| `pyan` 2.7.0 *Triangulation* | `DictComp.value` now optional; `symtable` renamed its anonymous scopes |
| `mcpyrate` 4.3.0 *Weigh anchor* | could not import at all — loader-protocol signature |
| `unpythonic` 2.4.0 *'Tis but a scratch* | macros unchanged; the work was property-checking tests |
| `pylu` 1.1.0, `pydgq` 1.1.0 | CI matrix + `cp315-*` wheels, no source changes |
| `chandra` 0.3.0 *First light* | CI matrix + coverage, no source changes |

arxiv-api-search got 3.15 in CI but is not released (retired; see `CLAUDE.md`). Briefs are archived
at `briefs/done/python-3.15-support.md` in each of the three AST-user repos.

**python-wlsqm is the one project still without it**, blocked on SciPy, which has no `cp315` wheel
and is a *build* dependency there (`cimport scipy.linalg.cython_lapack`). Tracked in wlsqm's own
`TODO_DEFERRED.md`, with the one-command check that will say when it clears; expect that some weeks
after 3.15 final.

**What remains is a cleanup pass, gated on 3.15 going final:**

- Drop `allow-prereleases: true` from every `setup-python` step that has it — it is a no-op by
  then, but it is also a lie about the version's status. Currently in pylu, pydgq, chandra,
  arxiv-api-search, mcpyrate, unpythonic and pyan, in both `ci.yml` and `coverage.yml`.
- Move the macOS/Windows `include:` entries from 3.14 to 3.15 (they deliberately track the newest
  *stable* version, so they lag while a version is at rc).
- Do wlsqm, if SciPy has caught up by then.

All three prerequisites are other people's release schedules — CPython 3.15 final, a ruff that can
parse PEP 798 (the item below), and SciPy's `cp315` wheels. Nothing here is actionable before those
land, so this is a wait rather than a queue.

Two questions this pass raised, both since resolved, recorded so they are not re-asked:

- **Which fleet projects declare an unbounded `requires-python` floor?** pylu, pydgq, wlsqm,
  chandra and arxiv-api-search. None of them can hit the resolver trap that made this worth
  asking — that trap needs a *capped* dependency, and the only capped packages in the fleet are
  mcpyrate and unpythonic, whose only fleet-internal dependents (unpythonic itself, and Raven at
  `<3.13`) are capped already.
- **Does cibuildwheel need `enable = ["cpython-prerelease"]` for cp315?** No. As of 4.2.0 its gate
  matches `cp316*` — the gate tracks the *next* version, not the newest one.

Raised while merging the cibuildwheel 4.2.0 Dependabot PRs (2026-08-14).

## Sweep the ruff excludes once ruff supports PEP 798

*Cluster: python-3.15 · Cost: S · Gate: a ruff that parses PEP 798 · Filed: 2026-08-18*

ruff 0.15.10 cannot *parse* comprehension unpacking — it reports `invalid-syntax: Iterable
unpacking cannot be used in a comprehension` — and a syntax error cannot be suppressed with
`# noqa`. So every 3.15 test fixture needs its directory excluded in `[tool.ruff]`. `pyan` has
`tests/test_code_315` excluded with a comment saying to retry dropping it; `mcpyrate` and
`unpythonic` will need the same when their 3.15 fixtures land.

The excludes hide real lint from those files while they exist, so they are worth actually removing
rather than leaving forever — hence this note, since three inline comments in three repos will not
prompt anyone to check whether ruff has caught up.

Split out of the Python 3.15 pass, which is otherwise done (2026-08-18).

## Evaluate pyan's extra ruff rules for the rest of the fleet

*Cluster: lint · Cost: M · Gate: none · Filed: 2026-07-14*

pyan selects `E, W, F, I, B, C4, UP, ARG, SIM`; raven, unpythonic, mcpyrate and chandra
select only `E, W, F, SIM`. So `I` (isort), `B` (bugbear), `C4` (comprehensions), `UP`
(pyupgrade) and `ARG` (unused arguments) are enforced in exactly one project.

The divergence is provenance, not design: pyan has always been its own thing, with more
community involvement than the rest of the fleet. **pyan keeps its config** — this item
is only about whether any of those rules would earn their place elsewhere.

The one measurement taken so far: enabling `I` on raven reports **211 violations**. Raven's
imports are grouped thematically (stdlib, then dependencies, then local) and alphabetised
*within* each group — which is isort's own model, so the count is surprising and worth
understanding before drawing a conclusion. It may be the `import x` / `from x import y`
interleaving rule, or the section boundaries not being where isort infers them.

The question to answer for each rule, per the house line that linters are advisors and
working code shouldn't be rewritten to satisfy one: **does it maintain the house style, or
fight it?** `I` in particular could go either way — it might codify the existing import
discipline, or it might flatten deliberate thematic grouping. Look at what the autofix
actually does to a few real files before deciding.

**A concrete candidate outside that set, 2026-08-16.** `raven/common/nlptools.py` declared `__all__`
as a **set** literal — almost certainly a slip, `{` and `[` being adjacent on a Nordic keyboard with
Emacs auto-closing the delimiter. It survived because Raven selects `E, W, F, SIM`, and the rule that
catches it, `PLE0605` ("Invalid format for `__all__`, must be `tuple` or `list`"), lives in `PL`.
Verified with `ruff check --select ALL` on a synthetic file. A set still works for `import *`, so the
failure is silent: it loses the house convention that `__all__` order mirrors the file, and nothing
complains.

`PLE` is the pylint *error* subset — small, and about things that are wrong rather than things that
are unfashionable, so it fits the house line on linters better than the broader `PL`. Worth pricing
across the fleet as part of this evaluation.

Discovered during the `~/.claude` cloudification (2026-07-14).

## Design a study: does CLAUDE.md rule count degrade rule-following?

*Cluster: claude-md · Cost: L · Gate: none · Filed: 2026-07-14*

`CLAUDE.md` currently holds ~66 top-level bullets and 9 sub-rules; discounting the
project list (reference data, not rules) that is roughly **56 behavioural rules**, and
that undercounts — several sections state rules in prose rather than bullets. Folklore
in the wild (a blog post neither of us can now cite, hence worth exactly what that is)
puts the point where frontier models start silently dropping rules at around 50. We
are in that zone, on a hunch, with no measurements.

**Two hypotheses that predict different fixes, and which we have been conflating:**

- **Dilution** — too many independently-firing rules; attention doesn't stretch. Fix:
  cut or demote rules.
- **Shape** — individual rules are phrased so as to defeat themselves, or to require
  judgment they don't supply. Fix: rewrite the rule; cutting good rules would be
  actively harmful.

Today produced one data point *against* naive dilution: the deadpan rule is prominent,
not buried, and was violated repeatedly — and its cause turned out to be self-defeating
phrasing (naming the register puts the word in the model's mouth). Wrong fix under the
dilution hypothesis, right fix under the shape hypothesis.

**What to measure** (instrument: `cc-log-extract` over `~/.claude/projects/*/*.jsonl`,
which stamps every turn with the model that produced it):

- **Dead rules** — which rules have never been applicable in any session? Pure cost;
  prune candidates.
- **Resident-but-violated** — which rules were broken while sitting in context? Shape
  problems, not dilution. Deadpan is the known case; find the others.
- **Fixed-only-when-reminded** — rules followed only after the user restates them
  mid-session. *This* is the dilution signal, and the one that would justify cutting.
- **Rate, not count**, and split by model era (4.6 / 4.7 / 4.8), since the logs span the
  upgrades.

**Three more resident-but-violated cases, 2026-08-21** (pyan, graph-cleanliness session),
all of the confabulated-rationale kind and all in durable artifacts:

- A README paragraph and a docstring explaining why only classes bind to an annotated
  parameter. The stated reason ("other flavors give no guarantee") was invented; the real
  one is that a class's scope *is* its attribute namespace where a function's is its
  locals. Checkable in one command, which was not run until Juha challenged it.
- The corrected version was *also* wrong — it said functions have nothing reachable as
  attributes, when `helper.marker = Thing` resolves today. Corrected a second time, again
  only under challenge.
- An invented GitHub issue number (`#141`) in a test section header. Caught unprompted.

**A fourth, in the same turn as the write-up of the first three.** Juha stated the
push-at-seams policy without giving his reasons; the rule was written into `CLAUDE.md`
with three invented ones. One was roughly right, one overweighted a fact already in the
file, and one ("the end-of-session push is the one that gets skipped") was simply false
and contradicted by observed behaviour. Corrected only when he supplied his actual
reasoning — backup checkpoints, no coordination cost to holding, and the CI matrix being
wider than any local run.

This is the sharpest instance available, because salience was at its maximum: the
paragraph documenting this exact failure mode was being written in the same turn. If the
trigger does not fire *there*, it is not going to fire on an ordinary day, which is an
argument that no amount of prominence fixes it and the mechanism has to change. Note also
the shape — a rule stated without a rationale invites one to be supplied, so writing down
someone else's policy is a high-risk site that the rule's current text does not name.

What makes these useful for separating the hypotheses: the rule was resident *and* its
visible-connective trigger was present — every one of these was a "because" clause. The
trigger did not fire spontaneously, but fired reliably under challenge, and the rationale
got strictly more accurate on each pass. That pattern fits **shape**, not dilution: the
rule asks a question that does not feel uncertain at the time, which is exactly what the
rule's own text says about it. Each instance was also in a sentence *arguing for a design
decision*, the case the rule names as the pressure peak.

**Counter-consideration for the dilution fix, worth recording before anyone starts
cutting.** `CLAUDE.md` is long partly *because* of a rule it states itself — record the
failure a rule prevents, not just the bound. That rewrite makes rules longer on purpose,
and it is the shape fix. So line count and rule-following quality may pull in opposite
directions, and "659 lines vs. the folklore 200" is probably the wrong measurement. The
number that would matter is independently-firing always-on rules, not lines of prose
explaining them. Note also that everything with a natural trigger has already been moved
to skills; what stayed is largely what cannot be triggered, because its failure mode is
not noticing.

**Fold in the other open question** (same instrument, same logs): does the rate of
*confabulated rationale* — unprompted "because…" / "therefore…" that was never checked —
differ across model versions, or did it only become visible because the work shifted to
rationale-dense documentation? Classify claims as verified-in-session vs asserted, and
compare rates rather than counts, since the docs-heavy period inflates the denominator.

Both questions want a separate session with a clear head; the value is in the *design*,
not in a quick grep. Confounds to control: task type shifted over the period, rules were
added at different times (a rule added in July can't be violated in April), and position
in the file may matter independently of count.

Discovered during the `~/.claude` cloudification (2026-07-13).

## Port the `pycodestyle` continuation-line check to the rest of the fleet

*Cluster: lint · Cost: S per project · Gate: none · Filed: 2026-07-13 · See also: "Whitespace checking fell out of the fleet when it moved to ruff"*

Ruff implements none of pycodestyle's `E12x` continuation-line rules, so a ruff-only CI passes what the house
flake8 config rejects, and broken formatting reaches the default branch. The remedy — a check-only
`pycodestyle` step with the code list, and a canary proving the step still runs — is the `ci-setup` skill's
"Continuation-line indentation" section.

**Done: Raven** (2026-10-01, `ed1d0327`) and **pyan** (2026-10-06, `537779e`). **Left: mcpyrate, unpythonic,
chandra, pylu, pydgq, wlsqm, and this repo**, whose CI runs ruff under `pdm run`. Per project:

- Run the step's `pycodestyle` command over the tree first and fix what it finds, so the step lands green.
  pyan's tree was clean; Raven's needed one fix.
- Copy the canary pair from the reference copy, and set `EXPECTED` to codes the project's ruff config
  actually enables: pyan's ignores `F401` and `W605`, so its canary cannot expect them.
- In the Cython projects the step covers the `.py` files; `.pyx` is `cython-lint`'s.

**Priority: sooner rather than later**, since each project without it can ship the defect today.

## A fleet check that the `pycodestyle` code list agrees across repos

*Cluster: lint · Cost: S · Gate: tentative — worth building only if the list is ever found to have drifted · Filed: 2026-10-06 · See also: "Port the `pycodestyle` continuation-line check to the rest of the fleet"*

The `--select` list in each repo's `ci.yml` is fleet policy pasted into every copy, and nothing compares the
copies: each project's canary checks its own workflow against its own fixture, not against the fleet. A
script here that reads every fleet repo's workflow and reports any list that differs from the `ci-setup`
skill's would close that. Not built, because the list has changed once, and a sweep comparing a handful of
files catches a drift as well as a script would; the decision was to file it rather than build it
(2026-10-06).

## Three projects disagree with the lockfile policy

*Cluster: packaging · Cost: S · Gate: a policy decision · Filed: 2026-07-13*

The policy (in the `project-setup` skill): libraries don't commit `pdm.lock`, apps
do, dual-use library+CLI projects count as apps.

Checked 2026-07-13 with `git ls-files pdm.lock` across the fleet. Three projects
don't match, and the stale classification list in the skill — since removed — had
been papering over it:

- **pylu** — a library, but *commits* `pdm.lock`.
- **raven** — an app, but gitignores it.
- **arxiv-api-search** — dual-use, so app-like by the policy, but gitignores it.

(chandra commits, and is app/dual-use-ish, so it's consistent — it was simply never
listed.)

Either the repos are out of compliance, or the policy has quietly changed and the
skill records an intent nobody follows. Worth deciding which, rather than leaving
the two in contradiction. Raven is the interesting one: it's the actual deployed
app, and it's the one *without* a reproducible-build lockfile.

Discovered during the `~/.claude` cloudification (2026-07-13).

## Add an internal-reference check to fleet CI

*Cluster: ci · Cost: M · Gate: none — home decided 2026-12-17, see below · Filed: 2026-07-13 · See also: `pyan/tests/test_docs.py`, Raven's `scripts/check_doc_links.py`*

Fleet CI runs `ruff`, `cython-lint` and `pytest` — Python only. Nothing checks that
the *docs* still refer to things that exist. This session found several instances of
exactly that rot: a docstring in Raven giving a module path that no longer imports
(`raven.common.tests.lanczos_visual_test`, missing the `image` component), and, in
this repo before the cutover, cross-references to notes files that had been converted
into skills.

Wanted: a check that relative Markdown links resolve, and that file paths named in
docs and docstrings exist. Offline and deterministic — no network, so it can be
blocking without ever going red for reasons unrelated to the commit. That property is
the whole point; an external link checker on push would fail on rate limits and 403s
from CI runners, and a CI that cries wolf trains you to ignore it.

**Part of this now exists in pyan, as a reference implementation** —
`tests/test_docs.py`, added 2026-08-20. It checks the README's hand-maintained table
of contents against the document's own headings (every heading listed, every entry
resolving, and in document order), and that anchor links in the prose resolve too. It
runs under `pytest`, so it needs no workflow change, and it is offline and
deterministic as this item requires. It found two headings that had been missing from
pyan's TOC since they were written, which is the failure mode exactly: adding a heading
prompts nobody to update the list, so the drift is silent until a reader clicks.

Two limits on reusing it as-is. It covers anchors only, not the relative-file-link and
docstring-path half wanted above. And its heading and TOC parsing assume pyan's README
format — Juha's note when it was written was that other projects would want this too,
but that it depends on each README's format, so it is a starting point rather than a
drop-in.

**Raven has a second, more general one, in CI since 2026-10-01**: `scripts/check_doc_links.py`
checks anchor links and tables of contents across every tracked Markdown file, including
links into another document's headings, with per-document configuration of which TOCs are
meant to be exhaustive — the format dependence above, made explicit. Its sibling
`check_usage_paths.py` covers part of the docstring-path half: every `python -m raven...`
in any tracked text must name a module that exists. Both are stdlib-only scripts run from
the lint job rather than tests, so no test dependency is needed. Probably the better
starting point for a fleet version than pyan's, but compare the two when this is picked up
(Juha, 2026-10-01).

**There are now two copies, which is what makes this worth doing rather than merely
worth wanting** (2026-09-20). Raven has `scripts/check_doc_links.py`, whose five core
functions are character-for-character pyan's, deliberately — the eventual shared module
is a lift rather than a merge, and keeping them from drifting in the meantime is what
preserves that. **So fix any bug in both copies**, which is already the standing
instruction and has been exercised once: a link quoted inside an inline code span was
read as a reference, found by Raven's corpus and ported back to pyan the same day.

What the second copy taught, and what a shared version has to carry:

- **Whether a TOC is meant to be exhaustive is per-document, not per-project.** pyan's
  README is; Raven's component READMEs index their top-level sections and stop, so
  requiring completeness of them reports twenty-odd faults that are all deliberate.
  Raven's copy keeps a `COMPLETE_TOC` set for this, which is the shape the shared one
  wants.
- **The format-dependence Juha flagged turned out to be smaller than feared.** Raven's
  148 tracked documents needed no parsing change at all — only the completeness policy
  above and the code-span fix. So a shared module looks more achievable than this item
  assumed in July.
- **The two run differently, and that is fine.** pyan's is a pytest module; Raven's is a
  `scripts/` checker run by hand, matching each project's existing convention. That is a
  packaging question, not a logic one, and it is orthogonal to where the shared version
  lives, decided below.

**Decided 2026-12-17: the shared checker lives in this repo** (Juha: it travels with the
fleet, and a checker is infrastructure shared across projects). Nine repos need it, and
nine copies would drift. The options were a copy per repo, a second SHA-pinned checkout
of this repo in each workflow, a reusable composite action, or a package of its own on
PyPI. Still to work out when building it, raised in the same discussion:

- **How a project's CI fetches it.** A second checkout of this repo, pinned by SHA, is
  the obvious route. This repo is pushed to by any session at any moment, so a pin will
  lag, and whether Dependabot can bump a checkout of a repo with no releases has not
  been checked.
- **How a contributor runs it locally**, without cloning this repo. The PRs from outside
  (a contributor's Codex instance, on mcpyrate) are the case that motivated pushing on
  this, and CI is where their branches get checked.
- **pyan's pytest form** should import the shared module rather than keep its copy.
  pyan has no cross-file link checking at all; adopting the shared version gives it that
  rather than a separate fix.

**Plain file links, found 2026-12-17.** Raven's copy checked that a file exists only
when the link carried an `#anchor`, so `[x](config.py)` pointing nowhere passed —
the commonest kind of link. Fixed in Raven (`e6d1d082`), which turned up three broken
links there. The trigger was mcpyrate, which has no checker: six links to test modules
renamed when the tests were layered, and two same-document anchors whose headings live
in another document. A shared version must also **skip indented code blocks**, not only
fenced ones and inline code spans: a probe over mcpyrate's docs read
`q[h[log](a[tree])]`, in an indented block, as a link. And it must **report a link that
resolves outside the repository**, as Raven's now does (`f603f753`): a link into a
sibling checkout (`../../../substrate-independent/glossary.md`) passed locally and in
Raven's pre-push hook, and failed only in CI, the fleet sitting side by side on a dev
machine and nowhere else.

Explicitly *not* in scope, having been considered and declined for now: external link
checking (worth doing eventually, but on a schedule rather than on push), and
`codespell`.

Note the limit of any of this. The failures that actually bit during the cutover —
CRT shader parameters a full edit behind reality, a benchmark run in the wrong venv, a
rationale that was fluent and wrong — are claims that drifted from the world, and no
linter checks a claim against reality. Machine checks buy the easy half.

Discovered during the `~/.claude` cloudification (2026-07-13).

## PyPy: done, apart from a version that does not exist yet

*Cluster: pypy · Cost: S · Gate: a stable PyPy implementing Python newer than 3.11 · Filed: 2026-08-17*

**Resolved 2026-08-18.** Every fleet project that can run on PyPy now has a `pypy-3.11` job:
`mcpyrate` and `unpythonic` already did, and `chandra` was added (242 tests pass on PyPy
7.3.23, none skipped — the SD Prompt Reader interop test included, since pillow ships `pp311`
wheels). Nothing else is a candidate, and the reasons are settled rather than pending:

- **`pyan` cannot run on PyPy at all.** Not "the scope names differ" — **PyPy does not
  implement `_symtable`**, so the stdlib `symtable` module raises `ModuleNotFoundError` on
  import, and `import pyan` dies at `pyan/analyzer.py:9`. Verified directly on PyPy 7.3.23.
  pyan's entire scope analysis is built on `symtable.symtable()`, so there is no small fix:
  it would need its own scope resolution written against the AST. Do not re-open this on the
  strength of "PyPy is quite compatible these days" — check `_symtable` first, in one command.
- **`pylu`, `pydgq`, `python-wlsqm`** — Cython extensions through meson-python, wheels through
  cibuildwheel. PyPy would mean cpyext (slow by construction), `pp*` wheel identifiers, and a
  numpy build for PyPy. A project in itself, not a matrix row.
- **`raven`** — torch, spaCy, DearPyGui, chromadb, scikit-learn. Categorically out.
- **`arxiv-api-search`** — retired from the fleet (see `CLAUDE.md`). It was a candidate only
  because it used to be the setup reference, and chandra holds that role now.

`pypy-3.11` is the whole matrix, not a lagging entry: stable PyPy 7.3.23 implements Python
3.11 and nothing else (7.3.19 was the last to also ship 3.10; 3.12 exists solely as a
`nightly`, `stable=False`). **The one thing left is to add a row when PyPy ships a newer
language version** — at which point the aim stated originally applies again, that a project
supporting PyPy should support every language version PyPy supports.

Local PyPy for checking this by hand is in `NEW-MACHINE-SETUP.md`; there is no apt route,
deadsnakes being CPython-only and Ubuntu universe carrying a 2022 build.

Raised 2026-08-17; resolved 2026-08-18.


## A pre-commit check for private tokens reaching a public repo

*Cluster: prose · Cost: S (about an hour) · Gate: a decision on block-vs-warn · Filed: 2026-09-14 · See also: the "a tracked file is published" bullet in `CLAUDE.md`, `githooks/commit-msg`*

Hostnames, the maintainer's email, and other details that are not secret but that a human developer
would leave out of a public artifact by instinct. The rule for it now exists fleet-wide; this is the
half that does not depend on anyone's attention.

The machinery is already in place: `githooks/commit-msg` is wired fleet-wide through
`core.hooksPath`, so a `pre-commit` beside it needs no per-project installation. It would grep the
staged diff for tokens read out of the gitignored `SECRET-SAUCE.md` and `HARDWARE-NOTES.md` — which
is what keeps the list of private things itself private — plus the address in `git config user.email`.

**Why this one can block where the prose checks only advise**: "does this hostname appear in a fleet
repo" is decidable from the line, unlike "is this foil real". False positives should be near zero,
since none of these strings has a legitimate reason to appear. Worth confirming that against the
fleet's current contents before wiring it to a nonzero exit, though — `~/.claude` itself is the one
repo that *discusses* the convention, so it may need an exemption for prose about the rule.

**The failure it prevents is a tax on conversation rather than a leak.** The maintainer's own
statement of the problem (2026-09-14): *"I find the dev process much more efficient if I can talk
freely, rather than watching every word I say, acknowledging anything may be suddenly made public."*
A check at the commit boundary is what makes the session safe to speak in.

Raised by Juha, 2026-09-14, alongside the item below; both deferred the same day for time.


## Extend `check-prose.py` to report history written into docstrings and comments

*Cluster: prose · Cost: S (about half an hour) · Gate: none · Filed: 2026-09-14 · See also: `scripts/check-prose.py`, the "docstrings and comments describe code as it is now" bullet in `CLAUDE.md`*

The rule against narrating a rename, an extraction, or what the previous implementation did has been
in `CLAUDE.md` a long time and does not hold, for the same reason the contrastive-construction rule
did not: it needs the writer to notice, and at the moment of writing there is nothing to notice.
What there *is* is a small vocabulary on the page — "used to", "previously", "formerly", "no longer",
"was renamed", "originally", "instead of the old" — which is greppable.

**It belongs in `check-prose.py` rather than in a new script**, that one already being a
vocabulary-over-a-diff measurement with a baseline methodology and an advisory default.

One question to settle first, and it is the interesting one: the existing check reports a *density*
because whether a foil is real is unfalsifiable from the line, so a per-line verdict would be
unreviewable. History does not obviously share that — whether a sentence describes the present code
is checkable by reading the code beside it — so a per-line report may work here where it could not
there. Worth deciding deliberately rather than inheriting the density design because it is next door.

Report only, never block: the rule has a real exception (history that is load-bearing, such as a
file-format migration or a workaround whose shape needs the upstream bug to make sense).

Raised by Juha, 2026-09-14.
