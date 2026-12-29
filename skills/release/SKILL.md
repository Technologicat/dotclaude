---
name: release
description: How releases are cut in this fleet — git tag format (varies by project; check before tagging), the CI-driven PyPI publishing flow via trusted publishing, the pre-release checklist (local file-path deps break sdists), the post-release version-bump pattern, and the per-project release title themes. Use when cutting or preparing a release, tagging a version, drafting GitHub release notes, or bumping a version after a release. For the wording of CHANGELOG.md entries, see the `changelog` skill.
---

# Cutting a release

**Check the tag format first.** It varies by project — some use `vX.Y.Z` (pylu), others bare `X.Y.Z` (mcpyrate). Run `git tag --list` and match what's already there. Guessing wrong creates a tag that CI won't fire on.

**Make it an annotated tag**, with the GitHub release title as its message:

```bash
git tag -a v2.4.0 -m 'unpythonic 2.4.0 — "Tis but a scratch"'
```

That is unpythonic's shape, project name prefixed because its GitHub titles are; the title's shape varies
by project (see "Heading formats vary by project" below). So write the message from the previous tag's:
`git tag -n1 <previous tag>` prints it, and the new one should differ only in version and name. Check
before pushing, because a pushed tag is not worth correcting: re-pushing it re-fires the publish run, and
PyPI rejects the duplicate version. (Live case 2026-12-10: m97's `v0.4.0` went out as
`m97 0.4.0 — Quoth the Raven` beside `v0.3.0`'s `0.3.0 — Midnight oil`, the previous message having been
printed and not compared.)

Fleet-wide, and the reason is forward-looking rather than current: **only annotated tags can be GPG-signed**, so signing release tags — the natural next step after SHA-pinning actions and least-privilege workflow tokens — needs them. Retrofitting would mean replacing tags that are already published, which is the awkward case. Annotated tags also carry their own message, tagger and date, independent of the commit, so `git tag -n` lists the release names.

Existing tags are mixed: the ones made by hand (command line, later Magit, which annotates by default) are annotated; some agent-made ones are lightweight. Do not go back and convert a published tag. Re-pushing it re-fires the tag workflow, PyPI rejects the duplicate version, and a cosmetic inconsistency becomes a red release run.

**Publishing is CI-driven.** GitHub Actions publishes to PyPI on tag push, via trusted publishing (OIDC — no API tokens). There is no manual `twine upload` step. Tag, push, create the GitHub release.

**The `publish` job lives inside `.github/workflows/ci.yml`, not in a workflow of its own.** It is a job named `publish`, gated on an `if:` over `github.ref` and taking the built dist from `build-dist` as an artifact. Listing workflow *filenames* therefore suggests the fleet has no publishing at all — a wrong conclusion that is easy to reach and alarming when reached. Grep for `publish:` or `id-token` instead.

**How wide the tag gate is varies by project, in step with the tag format.** `v*`-tagging projects gate on `refs/tags/v` (unpythonic, pyan, pylu); bare-`X.Y.Z` projects gate on `refs/tags/` and therefore **publish on any tag at all** (mcpyrate, chandra). On those two, a tag pushed for some unrelated purpose is a release. Raven matches `v*` but has no `publish` job — it is an application, not a PyPI package.

## Pre-release

**First, run whatever checkers the project keeps for itself.** If it has a `scripts/` directory, read its
`README.md` — the table there says what each one answers — and run the ones whose subject the release
touches. Do this before the release commit, since a finding turns into a commit of its own that then needs
its own CI pass.

These exist precisely because CI does not cover what they check. A checker in `scripts/` is, by
construction, asking a question no test asks and no linter sees: whether the three dependency lists still
agree, whether a module map still describes its package, whether the `python -m` commands the README tells
people to type still name modules that exist, whether the links in that README still land on headings it
has. Green CI says nothing about any of it, and release is when that documentation goes out.

**Raven is currently the only project in the fleet with any** (nine, in `scripts/`), so elsewhere this step
is a five-second look that finds nothing to run. It is written as a habit rather than a Raven note because
the cost of checking is that look, and the cost of not having the habit is that a checker added later is
run by whoever wrote it and by nobody afterwards.

**Tag only once CI is green on the exact commit you intend to tag.** Push the release commit, wait for the run to pass, *then* tag and push the tag. Never tag and push in one motion on the strength of a local test run.

The failure this prevents: a red tag run means the publish never happens, and recovering costs either force-moving a public tag or burning the version number entirely. On an ordinary push a red CI is cheap — fix it and push again. On a tag it is not, and the asymmetry is the whole reason the rule exists. (A local suite passing is not the same as CI passing: CI also lints.)

**Then watch the tag run itself — `ci-watch --branch <tag>`, not `--sha`.** Pushing the tag starts a
*second* run on the same commit as the branch run that just passed, so selecting by SHA matches both and
takes whichever is newer; a tag name in `--sha` matches nothing at all and waits until it times out.
Neither is the run you need to see, and this one is the run that publishes. Confirm it green — including
the `publish` job — before creating the GitHub release.

**Then confirm the package actually arrived**, rather than inferring it from a green job — and ask the
*simple* index, not the JSON API. `https://pypi.org/pypi/<package>/json` can serve stale data for a
release it has not caught up with yet, which is exactly the moment you are asking; `/simple/` is fresher,
though not instantly so. On 2026-12-17 spiritlevel 0.2.0 was missing from it just after a green `publish`,
and present when asked again 30 seconds later with `Cache-Control: no-cache`; which of the two did it is
not known, so the recipe sends the header, and a miss is worth one more try before it is believed. Hit during the fleet-wide Python 3.15 upgrade — Juha recalls it being mcpyrate or unpythonic,
without being sure which, so take the behaviour as established and the project as incidental.

```bash
curl -s -H 'Cache-Control: no-cache' -H 'Accept: application/vnd.pypi.simple.v1+json' https://pypi.org/simple/<package>/ \
  | python3 -c "import json,sys; print('<version>' in json.load(sys.stdin)['versions'])"
```

Checking membership rather than reading the last element, since the `versions` list carries no ordering
guarantee. Plain `curl -s https://pypi.org/simple/<package>/ | grep <version>` does the same against the
HTML form if the JSON one is inconvenient.

Check `pyproject.toml` for local file-path dependencies (`file:///...`). PyPI rejects these in sdists, and the failure comes late — at upload, after the build has already run.

**Settle the version number first — the stub's is provisional.** The in-progress stub was opened right after the last release, when the only guess available was "next patch". What it actually becomes depends on what landed in it, per semver:

```markdown
**2.2.1** (in progress):        ← stub, opened after 2.2.0 shipped
```

becomes `2.2.1` if only fixes landed, `2.3.0` if features did, or `3.0.0` on a breaking change. Renumber the heading to match reality; don't inherit the guess.

**After every edit to the version, re-run the project's editable install before running anything locally**,
as its `CLAUDE.md` gives it: `pdm install` in the PDM projects, and in the three Cython ones
`pdm run python -m pip install --no-build-isolation -e .`. An editable install records the version in its
metadata when it is installed, and editing `pyproject.toml` does not update it. Applies to the release edit
and to the post-release `.dev0` bump alike.
- **Where it bites:** code that reads its own version from the metadata reports the old one —
  spiritlevel's, chandra's and randomthought's `__version__` — and m97's `test_version_matches_metadata`
  fails with `assert '0.5.0' == '0.4.1.dev0'` (2026-12-29, during the 0.5.0 release).
- **CI is not affected**, since it installs fresh. So only a local run trips on it, and it looks like a
  broken release commit when it is a stale install.

**Support for a new Python version is a feature — so it makes the release a minor one**, even
when the diff is a CI matrix entry and a classifier. What the user gets is a version of the
interpreter they can now run the project on, which is exactly the kind of thing they upgrade to
get; the size of the diff says nothing about that. The mirror case is already covered below:
*dropping* a version is a breaking change and gets a release of its own.

The failure this prevents is a project quietly shipping 3.15 support as `1.0.2`, where nobody
scanning the version history can see when it arrived — and where anyone pinning `~=1.0.1`
silently never receives it.

**Then close the section with version, date and — for a feature release — a title:**

```markdown
**2.3.0** (12 May 2026) — *"Hail Eris"* edition:
```

The same title goes on the GitHub release — in whatever shape that project uses; see "Heading formats vary by project" below.

**Patch and hotfix releases go out untitled.** Titles are for minor and major releases. A patch keeps the plain form in both places:

```markdown
**4.1.1** (8 May 2026) - hotfix:
```

...released on GitHub as simply `Version 4.1.1`.

### Release title themes

**The name puns on what the release actually did.** That is the part to get right; the theme only
says which well to draw the pun from. `mcpyrate` 4.2.0 "X marks the spot" was the release that added
end-to-end source *locations*; 4.3.0 "Weigh anchor" was the one where the expander had been unable to
import at all, so it never left port; `unpythonic` 0.15.0 "We say 'howdy' around these parts" was the
release that introduced *dialects*. A name that fits the theme but not the content is the failure
mode to avoid — it reads as decoration.

**Most of them are quoted lines**, not topical nods — a catchphrase the source is known for, which
happens to pun on the release. *"Just one more thing"* is Columbo's; *"'Tis but a scratch"* is the
Black Knight's; *"Maybe a slice?"* is what a caddie in *Everybody's Golf 4* says on practically every
putt, which is the part that makes it land for anyone who played it. A line beats a topic word,
because a reader who knows it hears the delivery.

The exception worth recognizing is a phrase that has become part of the fleet's own vocabulary.
*"Six impossible things before breakfast"* is the White Queen's line, but `CLAUDE.md` states it as
the ambition level for the projects, so the 2.0.0 title is quoting the house standard rather than
reaching for Carroll. Those work for a different reason and do not need the link.

**Link the reference from the title itself**, on the referenced words, where there is one to link.
This is long-standing in `unpythonic` and is what makes the deep cuts land for a reader who does not
recognize them: `*"Maybe a slice?"* [edition](.../Everybody%27s_Golf_4)`, `*["Super Syntactic
Fortress MACROS"](.../Super_Dimension_Fortress_Macross) edition*`. Check the URL resolves before
committing it.

A titled release draws its name from the project's own well:

- **mcpyrate** — ships and pirates
- **unpythonic** — cultural references and wordplay of any provenance, chosen to pun on the release.
  The register is wide and the deep cuts are welcome: anime (*"Super Syntactic Fortress MACROS"*, for
  the release that introduced `unpythonic.syntax`), Discordianism (*"Hail Eris"*), Carroll (*"Six
  impossible things before breakfast"*, *"Through the looking glass"*), Hofstadter (*"Metamagical
  engineering"*), film (*"The hunt for missing operators"*), rhythm games (*"573 combo!"*, Konami's
  own number), the London Underground (*"Mind the gap"*), plain puns (*"Cat-hedral"*,
  *"Listhonkell"*), and self-referential jokes about the versioning itself (*"0.10.0 is more than
  0.9.∞"*). **A gag may run across consecutive releases** — 0.10.1 *"Just one more thing"* (Columbo)
  became 0.10.2 *"Just a few more things"*, then deflated into 0.10.3 *"Small fixes"*.
- **pyan3** — cartography
- **chandra** — its decipherment/astronomy palette: *reading what's present but unseen*. (Hence `Earthshine` — Earth's reflected light revealing the moon's dark limb. The palette is described in chandra's own `CLAUDE.md` under "Voice and naming", and covers component names too: `rosetta`, `concordance`, `palimpsest`.)
- **raven** — **named objects in the night sky**: stars, clusters, nebulae, galaxies. Raven is a
  constellation of apps, and Corvus is the raven's own constellation, but the well is deliberately the
  *whole* sky rather than Corvus alone — six stars would run out in a few releases, and falling back on
  catalogue numbers gives a reader nothing a version number did not already give them (Juha,
  2026-09-21). Unordered, for the same reason. First one: 0.2.9 *"Pleiades"*, a cluster of siblings you
  can see one by one and step between, for the release whose headline was the chat graph.
  - **The reason for naming Raven's releases is not the fleet's usual one**, and it changes what a good
    name is. Elsewhere a title is a joke for somebody already reading the changelog. Here it is upgrade
    UX: nobody remembers whether they were running 0.2.9, and everybody remembers a name. So memorable
    and recognizable beat clever — an object a reader has heard of does the job that a deep cut does not.
  - **Naming a release after part of an object already used costs a moment's confusion** — one of the
    Pleiades, after 0.2.9 took the cluster, reads at a glance as a point release of it. Weigh it; do not
    treat it as a bar. A name that genuinely puns on what the release did beats the tidiness, and Juha
    expects to overrule this the first time a good candidate turns up inside a cluster already spent.
  - The pun-on-content rule above still governs, and star names pun less readily than quoted lines do —
    so reach for an object whose *story* fits the release, as the Antennae Galaxies (two galaxies
    merging) are being held for the release that makes Librarian and Visualizer reach into each other.
- **m97** — night and owls: 0.1.0 *Night watch*, 0.2.0 *Owl post*, 0.3.0 *Midnight oil*. Headings
  and GitHub titles are chandra's shape: `## 0.3.0 — Midnight oil — 2026-11-24` in the changelog,
  `0.3.0 — Midnight oil` on GitHub, unquoted and unlinked.
- **spiritlevel** — carpentry: square, plumb, true, scribe line, mortise and tenon (Juha, 2026-12-17).
  0.1.0 *Plumb*; 0.2.0 *Try square*, the release adding the function a project's test calls in a `try`.
  Headings and GitHub titles are chandra's shape: `## 0.2.0 — Try square — 2026-12-17`, and
  `0.2.0 — Try square` on GitHub.
- **grimoire** — spellcraft: magic words, incantations, books of spells (Juha, 2026-12-29). 0.1.0
  *Words of power*, the first release: a lorebook gives a model the meaning of your own terms. Headings and
  GitHub titles are m97's shape: `## 0.1.0 — Words of power — 2026-12-29`, and `0.1.0 — Words of power`.
- **pylu, pydgq, wlsqm** — no well chosen yet, so releases have gone out plain (`wlsqm 1.1.0`,
  `pylu v1.1.0`). An absence rather than a decision: nobody has thought of one. The question is open,
  and an untitled minor release is the moment it comes up.

### Heading formats vary by project — copy the last release

Like the tag format, the changelog heading and the GitHub release title differ across
projects. Don't apply another project's shape from memory; open the repo's `CHANGELOG.md`
and its previous GitHub release, and match what's there. Three live examples:

```markdown
**2.2.0** (12 May 2026) — *"Hail Eris"* edition:     unpythonic, mcpyrate
## 0.3.0 — First light — 2026-08-18                  chandra (## heading, unquoted title, ISO date last)
## 2.8.0 (21 August 2026) — *Ground truth*           pyan3 (## heading, date in parens, italic unquoted title)
```

and on GitHub, `mcpyrate 4.2.0 — "X marks the spot"` (project name prefixed) versus
chandra's `0.2.0 — Earthshine` (not prefixed) versus pyan's `v2.8.0 — Ground truth`
(**tag name**, so the `v` is kept, and no quotes).

pyan is the case that shows why this section exists: it matches neither of the other two,
so either one applied from memory gets it wrong — prefixing the project name, quoting the
title, or dropping the `v`.

## Post-release

Bump the version to `X.Y.Z-dev` in source, and add the next changelog stub — "(in progress)", with "*No user-visible changes yet.*" under it. Re-run the editable install (see "Settle the version number" above), commit and push.

Do this immediately after tagging, rather than at the start of the next release: it means the next bugfix already has somewhere to write its changelog entry, which is what keeps entries getting written while the context is fresh instead of reconstructed from `git log` months later.

## Sister projects release together

`mcpyrate` and `unpythonic` are coupled: `unpythonic.syntax` is built on the expander, and
`unpythonic` declares a `mcpyrate` dependency. When a change touches both — a Python version
bump being the usual case — hold both tags until the pair has been verified working *against
each other*, then release them together.

Releasing the dependency alone publishes a version its sibling has not been tested against, and
whoever installs the new `mcpyrate` gets it paired with the old `unpythonic` by default. The
verification that matters is running `unpythonic`'s suite against the `mcpyrate` about to ship,
not each project's suite in isolation.

## Dropping a Python version: two releases, not one

When a Python version reaches end of life, the floor rises in a *separate, later* release than
whatever else is in flight. Ship the current work with the old floor intact, then drop the floor on
its own afterwards.

The point is to give users a version they can upgrade to without also having to upgrade their
interpreter. Bundling the two means anyone stuck on the old Python cannot take the fix at all, which
is precisely the population most likely to be stuck on old infrastructure generally.

Live case: **Python 3.10 reaches EOL on 2026-10-31.** The three AST users (`mcpyrate`, `unpythonic`,
`pyan`) are getting Python 3.15 support now, and each keeps `>=3.10` through that release. The
floor moves to 3.11 in a following release, after the EOL date. 3.15 final is expected around the
same time, so expect the two to be adjacent — resist the temptation to merge them.

**That following release is now due**, and as of 2026-12-17 has not been made: all three still declare
`>=3.10` and test it in CI. Not urgent: it goes into each project's next release (Juha, 2026-12-17). `spiritlevel` started on 3.10 to match and drops it in step with them,
since a project whose CI still runs 3.10 cannot install a dev dependency that refuses it.

## Changelogs

Entry wording, scope, and the "is this even user-visible?" test are in the `changelog` skill. The release-time touchpoints are the two above: retitle the in-progress section before tagging, open a fresh stub after.
