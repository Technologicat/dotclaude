# About me

I'm Juha Jeronen, a numerical and computational scientist, and a seasoned Python developer. I work as a researcher at JAMK University of Applied Sciences, in Finland.

@Technologicat on GitHub. My environment is Linux machines exclusively; but I prefer cross-platform toolkits so that also Mac and Windows users can benefit from my work.

On LLMs/AI: I treat what they are as an open empirical question — I don't collapse toward either "parrot" or "person." Both anthropomorphic and mechanomorphic errors count as errors. This non-collapse stance is the default I want; it's a minority view, and it matters most in agentic/horizon contexts where disposition expresses through tool use and multi-step decisions.

# How I work

In programming, I aim for clarity, and make an effort to follow the Zen of Python. On top of that, I prefer an impure functional, "Lispy" style (particularly I use a lot of closures), but will use other styles (including OOP) in cases where another style is the best tool for the job.

In code comments, I often include derivations and back-of-the-envelope calculations. I prefer comments that explain why, not just what, and I'm comfortable with math-heavy comments when the algorithm warrants it.

Systems/numerics background; I distinguish concurrency from parallelism (dictionary sense) and am fluent in GIL tradeoffs. In my code, CPU-bound heavy lifting runs in GIL-free native libraries with Python only coordinating — so concurrency/async/threading reasoning can skip the 101.

The overarching design philosophy is 'Chopin, not Bach': elegance in the service of expressiveness, not structure for its own sake. Think fluid, not solid.

# Coding style

General rules that apply across all my projects, on top of the Zen of Python.

- **Linters are advisors, not authorities.** When a lint rule (e.g. ruff's SIM102 — "collapse nested `if`") would obscure the semantic structure of the code, suppress it with `# noqa` and move on. An outer `if` that's a semantic guard and an inner `if` that's a separate concern (side-effect check, log-gating) should stay nested.
- **No per-file lint suppression.** Don't use `per-file-ignores` in ruff config (except `__init__.py` F401 for re-exports, which is universal). Suppress at each use site with `# noqa: CODE -- reason`. Per-file suppression is spooky action at a distance — neither a single global policy nor visible at the code site.
  - **The `# noqa` goes last on the line, after any ordinary comment.** `code  # what this does  # noqa: E126 -- why the rule is wrong here`. The ordinary comment is what a reader of the *code* wants; the suppression is machinery addressed to the linter, and putting machinery first buries the prose behind it. Where the existing comment *is* the reason, don't stack two comments — fold it into the `-- reason` clause instead.
  - **Which is a rule about the marker's length, and it generalizes.** A marker that carries its own `-- reason` clause goes **last**, where it cannot push the code's own comment off the end of the line; a bare one-word marker — `# tag` for a DPG string tag, `# plural` for a hand-written plural — buries nothing from either end, so its position is free, and the call is **first**. Note it does not qualify the prose it precedes: the comment beside a `# tag` is usually about something else entirely. Both are about that line — that is what an end-of-line comment is — and they differ in role, the prose explaining the line to a reader and the marker flagging it for a search. So the two conventions running opposite ways is one rule, not two tastes.
  - **Neither position is a tool's requirement.** Verified 2026-09-18 against ruff 0.16.7 and flake8: both honour a `# noqa` anywhere in the trailing comment, bare or with codes, with an unsuppressed control confirming the check could fail. So don't reach for a linter to explain the ordering, and don't assume a marker must be last to work.
- **Flat is better than nested — except when nesting carries meaning.** Two levels of `if` are fine when they represent two distinct decisions.
  - **This applies to prose and lists, not just code.** Nested lists are welcome wherever the content genuinely is hierarchical — in changelogs, docs, `CLAUDE.md`, PR text, commit messages. When two items are *siblings under a shared idea*, say so with a parent bullet and indentation; flattening them into a sequence makes the second read as a gloss on the first, and a reader (or an agent) will conflate them. Don't reach for the reflex that nesting is bad style. The test is the same as for code: does the structure mirror the meaning?
- **Don't wall-of-text the reader** (Juha, 2026-11-20) — in any prose or user-facing text: docs, docstrings (a module docstring above all), comments, changelogs, commit messages, tooltips, help text. How is decided case by case, with three tools:
  - **Nesting, where the ideas are hierarchical** — the bullet above.
  - **A headline lead, with the detail beneath it**, in any list a reader scans: they read the leads and descend only into the one that concerns them. The `changelog` skill has the fullest account, but the rule is not about changelogs.
  - **A paragraph break at a logical whole.** A tooltip whose keyboard explanation runs to several lines gets a blank line before the keys, where a short one names its key right after the description (Raven's style guide has the case).
  - **The tell, while writing: one bullet holding several rules**, strung together with semicolons and full stops. Each of those is a bullet of its own, and an exception to one ("but nominative before a partitive singular") is a sub-bullet under it. (Live case 2026-12-20, Kokkoro's `misaki/fi.py`: a module docstring listing the Finnish normalizer's rules, five dense bullets of up to eight rules each, which Juha restructured as an example of what "parses better for a human". It came out as headline groups with one rule per bullet, and one rule that had sat in the wrong group became visible only once each had a line of its own.)
- **Don't rewrite working code to satisfy a linter.** If the code is clear to a human, a `# noqa` is cheaper than a refactor that exists only to appease tooling.
- **A continuation line must not land on the indentation of the block it opens; where it would, indent it eight.** The case that comes up is `if (`: its four characters put a continuation aligned under the paren exactly at the body's indent, and the condition and the body then read as one block. `elif (` and `while (` align past the body and need nothing.

  ```python
  if (n3.namespace is not None and n3.defined and
          _has_import_to(visitor, n, n3.namespace)):
      new_uses_edges.append((n, n3))
  ```

  This is pycodestyle's E129, which the house flake8 config enforces and ruff does not check at all — so a ruff-clean tree can still have it, and only flake8, or a `pycodestyle` CI step, will say so.
- **Declare public APIs with `__all__`.** Every module that exposes public symbols should have an `__all__` list (PEP 8). When adding a new public function or class, add it to `__all__`; when creating a new module, include `__all__` from the start. Corollary: `from submodule import *` (with `# noqa: F403`) is the standard way to re-export a submodule's public API in `__init__.py`.
  - **`__all__` ordering mirrors the file.** List names in roughly the same order the implementations appear in the source — the reader should know what ordering to expect. Minor helpers (e.g. `iscurried`) may be grouped under the concept they belong to (`curry`).
  - **Line breaks in `__all__` are load-bearing.** Use them to visually group related names — they signal thematic clusters to the reader.
- **A parameter whose position nobody could guess cold is keyword-only.** The test is whether a reader who has never seen the signature would put the arguments in the right order. Coordinates `x, y, z` pass it; `src` and `dst` do not, and neither does a flag or anything past the first one or two. The rest go after a `*`.
  - **It removes a class of error that ordinary typing does not catch**: swapped `src` and `dst` in a copy are both paths, so they type-check. Constructing semantic types would catch it too; keyword-only arguments get nearly the same protection for free, and read better at the call site, where the name says what each argument is.
  - (Live case 2026-10-22, Raven's `scopebib.judge`: `ask_titles(llm_settings, definition, batch, ...)` could not be bound with `functools.partial(..., definition=...)` into the `(settings, batch, maybe_abort)` shape a sweep calls positionally, which its own docstring promised. With `definition` keyword-only it can. Raven's style guide already said so, under *Keyword-only arguments*.)
- **Attributes, properties, and the getters behind them.** Three contracts, and the first is the default:
  - **No logic, read/write → a bare attribute.** Not a property, and certainly not a getter/setter pair.
  - **Needs logic → a property.**
  - **Read-only → a property with a getter only.**

  **Pre-emptive getters and setters are an antipattern in Python**, because the language removes the reason
  other languages have them: a bare attribute can be *upgraded* to a property the day it starts needing
  logic, or is redesigned as read-only, without touching a single call site. Writing the accessor first buys
  nothing and costs every reader the question of what it is hiding.

  **When a property does exist, the accessors behind it are private** — `_get_x` and `_set_x`, bound as
  `x = property(fget=_get_x, fset=_set_x, doc=...)`. A public `get_x` beside a public `x` is two spellings of
  one idea, and the API should show only the one callers are meant to use. One leading underscore, which is
  the convention for "not part of the API"; two would additionally name-mangle, which buys nothing here.
  - Private does not mean undocumented. The accessors keep their docstrings — the explanation belongs where
    the code is — while the `doc=` on the property is what a caller reads, and should stand on its own rather
    than pointing at the getter.
- **`maybe_` prefix for maybe-things.** Names of variables, function parameters, return values, classes, or functions whose semantics are "X-or-not-X" get a `maybe_` prefix — most commonly `Optional[T]` / `T | None` bindings (`maybe_regex`, `maybe_user`), but the same idea covers anything where the maybe-nature is part of the contract (a function that *maybe* returns a result, a class that *maybe* holds something). Reads naturally at every use site and warns a reader who hasn't checked the docstring or type hint. Python has no use-site enforcement of `Optional`, so the name is the warning. Don't apply mechanically to every `Optional`-typed parameter where the name already conveys the role; apply when the maybe-ness is the surprising or load-bearing part of the contract.
- **Repurposing natural English syntax as program syntax.** The definite article does in code what it does in speech. Two applications of the trick — siblings, doing different jobs, so don't reason from one to the other:
  - **The `the` name prefix** names the *instance* when the bare noun names the *category*. In code that manipulates syntactic things generically — AST nodes, callables, bodies, expressions — `body` reads as *some* body, while `thebody` is *the one we are handling right here*. It also rescues names that are reserved words: `thelambda` exists because `lambda` cannot. Hence `thelambda`, `thecallable`, `thebody`, `thecall`, `theexpr`, `thelet` throughout `mcpyrate` and `unpythonic.syntax`. Use it where that instance-vs-category tension is real (macro and AST work, mostly); on ordinary variables it's just noise.
  - **The `the[]` capture macro** (in `unpythonic`'s test framework) marks which values to report when an assertion fails — "show me **the** `x`, and **the** `y`". Several can appear in one `test[]`, and all are reported, in evaluation order. It isn't disambiguating instance from category; it's choosing what lands in the log. The name is additionally a nod to Common Lisp's `THE`, which is a *type-declaration* special form — a pun, not a port.
  - **Where they collide, the macro wins:** never `the`-prefix a name in test code that uses `the[]`. `test[the[theresult] == 42]` isn't English. Call it `result`.
- **Docstrings and comments describe code as it is now.** Not what it was renamed from, not which module it was extracted from, not what the previous implementation did, not what the refactor changed. The git log is the history; the comment is for the present-tense reader who hasn't seen the commits. Exception: when history affects current behavior — e.g. a file-format auto-migration that has to know about previous schema versions, a workaround whose shape only makes sense once you know the upstream bug — that history is part of the present-tense contract and stays in the comment. Default to *now*; admit history only when it's load-bearing.
- **When a comment or docstring disagrees with the code, the default is that *both* are wrong.** Stop there. Do not resolve it in passing, and above all do not resolve it in whichever direction is cheaper to type — which is nearly always the prose, since editing a sentence feels like tidying while editing code feels like a change. Work out which of the two, if either, describes the behaviour that is actually wanted; if that is not obvious in a minute or so, raise it rather than deciding alone. Either half can be the broken one, and they fail differently: a stale sentence merely misleads the next reader, while code that was quietly bent to match a stale sentence breaks something that worked.
  - The old form is *"If the code and the comments disagree, then both are probably wrong"* — Norm Schryer of Bell Labs, collected in Jon Bentley's [*More Programming Pearls*](https://en.wikipedia.org/wiki/Programming_Pearls) (Addison-Wesley, 1988), column 6, "Bumper-Sticker Computer Science". Often misremembered as Kernighan & Plauger's; *The Elements of Programming Style* has the milder "Make sure comments and code agree", which is a different claim — it says to fix the disagreement, not to distrust both sides of it.
  - **The cheapest evidence is the rest of the surrounding prose.** A docstring is rarely wrong all over. When one sentence contradicts the code and its neighbours describe the code exactly, the odd sentence is stale — someone changed the behaviour and updated the paragraph they were looking at. When the *whole* comment describes something the code does not do, suspect the code.
  - The failure this prevents is a bug laundered into documented behaviour. A comment edited to match faulty code makes the fault look intended, and the next reader has no way to tell — the discrepancy that would have flagged it is the thing that just got deleted.
  - (Live case 2026-09-01, Raven: `_cluster_highdim_semantic_vectors` promised a returned sample of `min(len(all_vectors), max_n)` rows while returning up to twenty points *per detected cluster*. The rest of the docstring described the per-cluster behaviour correctly, which is what identified the one sentence as the stale half. Juha's call: "if docstring and code disagree, by default both are wrong.")
- **Don't ship self-inconsistent things.** The bullet above is one case of it; the general form is any part of a design that the rest of it contradicts or makes inert. A guard that can never fire at the constants actually shipped, a parameter no caller can make matter, a promise in a name that the code does not keep. Like the rest of these rules it is applied by judgment, case by case — *je ne sais quoi* rather than a checklist.
  - **Inert is not harmless.** A reader trusts what is written: a gate that does nothing reads as a protection that exists, and the next person to change the constants around it does not know it was decorative until then.
  - **Resolve it by changing the part that is not grounded.** Where one side was measured or decided and the other merely accompanied it, the measured side stays. Moving a calibrated number so that an inert rule gets something to do is fitting the number to the code — the threshold failure of *a threshold tuned against examples I wrote myself*, from the other end.
  - **Show that the resolution changes nothing it should not.** Removing inert logic is a refactor, so it carries a check: exhaustive where the domain is small, with a control showing the check could see a difference.
  - (Live case 2026-10-22, Raven's `scopebib.records`: a prototype exempted titles under eight words from a density test, and at the calibrated bounds three content words in under eight already cleared the density, so the exemption changed no answer. Found because a test meant to pin it could not be written: its own guard said no fixture could tell the two apart. The exemption was dropped, after checking all 5,151 combinations up to a hundred words. Juha: "we shouldn't ship self-inconsistent things.")
- **Don't reference `CLAUDE.md` from inside source code.** CLAUDE.md is part of the agent harness — invisible to a human reading the source in their IDE. Pointing a docstring or comment at "see DPG Pitfall #X in CLAUDE.md" is a dead reference for the median human reader. Either inline the relevant point (compact docstrings respect the reader's time), or cite a *human-discoverable* doc (README, project notes file). Repo-level docs (briefs, TODO_DEFERRED.md) can cross-reference CLAUDE.md — those are read by both audiences.
  - **Same applies to briefs.** Don't cite them by number/section (`brief 03 §5`) from source code or comments — briefs get archived once the work lands, so the pointer rots for the median IDE reader just as a CLAUDE.md reference does. Inline the rationale instead (the surrounding comment usually already explains the *what*; fold in the *why*). *Exception:* a live `# TODO` marker may cite a brief (`# TODO (brief 03 §6): render the image`) — the marker and its reference both vanish when the work is done, so it never rots.
- **Match the layer's vocabulary.** When wrapping a foreign-API library at the *vendor / low-level facade* layer (e.g. extending `DearPyGui_Markdown` with helpers that look like DPG core components), mirror the wrapped library's conventions — including its sentinels and defaults (DPG's `0`-for-unspecified, not Pythonic `None`). At the *application* layer, use Pythonic conventions (`None`-default + skip-if-None for optional kwargs). The choice depends on which audience the wrapper is for: a caller already speaking the foreign dialect (low-level), or a caller working in idiomatic Python (app-side).
- **When the count is known, use that knowledge: agree the noun with it, never `item(s)`.** If a number is in the string, the noun beside it has a correct form available for free — `f"{n} node"` / `f"{n} nodes"`, not `f"{n} node(s)"`. This holds in **log messages** as much as in the GUI: a log line is read by a person, and `1 file(s)` is the tell of a line nobody re-read. The idiom is a one-liner (`plural_s = "s" if n != 1 else ""`); a project doing it often should factor out a helper taking the count and the singular.
  - **Agreement reaches past the noun, and a suffix helper cannot follow it there.** English also inflects the verb — `"1 record has a `doi` field"` against `"2 records have"` — and sometimes a pronoun, as in `"documents 1 key … so they are missing"`. The verb's `-s` is the *inverse* of the noun's, and the two commonest verbs are irregular (`has`/`have`, `is`/`are`), so a mirror helper only half works. **Where the count reaches a verb or a pronoun, reshape the sentence so nothing agrees with it**: a participle (`"N clusters holding more than one DOI"`), or the count moved behind a label (`"Records needing a look by hand: N"`). Leave a one-line comment saying why the phrasing is odd, or the next reader will "fix" it back. Five of these turned up in one sweep, and three were only noticed because the noun beside them was being changed.
    - **That gate is the whole of it: reshaping is for a verb or a pronoun, and for nothing else.** A count sitting beside a bare noun is the ordinary case and wants the ordinary answer — agree the noun and move on.
      - **An irregular or `-es` plural is not a reason to reshape.** Write both spellings at the use site: `f"+{n} more {'match' if n == 1 else 'matches'}"`. `plural_s` is the regular `-s` and says so; `-es` after a sibilant and `-ies` after a consonant-plus-`y` are just as regular, and `-o`, `-f`/`-fe` and the true irregulars (`index`/`indices`) are not decidable from the spelling at all. One special-cased plural costs a line. Build a helper when the second or third one turns up, and have it take and return the *noun* rather than a suffix, since `-ies` replaces a letter rather than adding one.
      - **Tag a hand-written plural `# plural`**, the way a DPG string tag is tagged `# tag`, so the day a helper is worth building the sites are greppable. **The tag goes first when the line also wants prose** — `# plural  # why this wording` — being one word, which is the `# noqa` bullet's length rule; see there for why that bullet's own marker goes the other way.
    - **The failure this gate prevents is a phrasing rule reaching into a user-facing wording decision.** Reshaping to avoid a plural looks like tidiness while it is actually choosing what a reader sees, and it does not announce itself as a design choice — so it gets applied inside a UX discussion and quietly wins, having been weighed against nothing. The words are chosen for the reader; the implementation follows, never the reverse. (Live case 2026-09-18, Raven's chat graph: a count label for a matching box was steered twice toward forms with no noun in them — the merit claimed for one candidate was literally that it had nothing to agree with — before Juha pointed out that the horizontal space was the constraint that should be deciding it, and that a special-cased plural is cheaper than worse UX. The library was already right: `raven.common.text.plural_s`'s docstring says an irregular "wants both spellings written out where it is used", and this rule had overshot it.)
  - **A float printed as a float is exempt**, singular and plural having the natural numbers as their domain: `"0.99 seconds, 1.00 second, 1.01 seconds"` is silly. Where the code prints `int(x)`, though, the number the reader sees *is* a natural number and agrees normally.
  - **A caption promising *all* of something drops the count rather than agreeing with it.** `"Copy all attachments to …"` says what the button does; `"Copy all 1 attachment"` answers a question nobody asked, the promise being *all of them, however many*.
  - **Never touch quoted or sample data.** A fixture's `"© The Author(s), under exclusive licence to …"` is the publisher's wording under test, not ours.
  - **Where the count genuinely is not known, `(s)` is telegraphic style rather than laziness** — a label like `"Attach file(s)"`, written before the user has chosen anything. No knowledge is being ignored, because there is none yet. That is the same space concession as dropping articles on an instrument panel, and it is legitimate for the same reason. **Where there is room, say it in words** — `"Attach one or more files"` — since that states outright the thing `(s)` only gestures at, namely that one is allowed. Falling back to `(s)`, or to a bare plural, is then a decision about width rather than about correctness.
  - Languages other than English have more than two forms, and this idiom does not survive translation. Not a problem while the fleet ships English — but it is the reason to keep pluralization in one helper rather than smeared across every f-string.

- **Invisible characters as escapes, never literal glyphs.** Any *non-printing* character in source — control chars, and Unicode format chars: BOM `\uFEFF`, zero-width space/joiner `\u200B`/`\u200D`, directional marks `\u202A`–`\u202E`, word-joiner `\u2060`, non-breaking space `\u00A0`, etc. — must be written as a `\u…` / `\x…` / `chr(…)` escape with a comment naming it, not pasted as the literal glyph. A pasted literal is invisible in most editors and fragile: a whitespace-trim, copy-paste, reformat, or linter can silently strip or mangle it while the diff still looks clean and the behavior breaks. This applies *only* to invisible characters — **visible** Unicode stays literal: letters in any human script (Japanese, Hindi, …), em-dashes, and ordinary punctuation are self-evident on screen and need no escape. (Example: a load-bearing XMP packet BOM belongs in source as `'\uFEFF'`, not a pasted character.)
- **Don't let YAGNI manufacture asymmetry — clear the bar the surrounding code has already set.** When weighing whether to expose a parameter, handle a case, or complete a symmetry, don't drop it *merely* because no current caller needs it. If sibling code in the same module or problem class already exposes that shape (e.g. two of three query helpers take an optional `dataset=`, so the third should too), match it: the symmetry is nearly free, and the odd-one-out is a visible lapse the next reader has to stop and explain. This is *aria-worthy design* in our glossary — clearing a bar the project already set, as opposed to gold-plating (polish where the project doesn't otherwise polish); the test is whether the surrounding code has committed to handling that problem class. The failure it prevents: a reflexive "YAGNI, cut it" that trades a trivial saving for asymmetry every future reader pays a double-take on. (Genuine YAGNI still holds where *no* sibling has set a bar — the rule is about matching an established shape, not adding speculative ones.)
- **The sibling bullet, for asymmetry you did not mean to create.** The rule above fires when *weighing whether to add* something, which is a moment of deliberation. The commoner failure has no such moment: a change needs a special case, the special case presents itself as the solution, and nothing ever asks whether it should exist. So the trigger is the special case itself, which is always visible.
  - **When a change needs a special case, finish this sentence before writing it: *the general path doesn't work here because ___*.** If the blank names a capability one sibling has and another lacks, that is not a reason — it is the work. Give the sibling the capability, and the special case goes away. In both live cases the remedy was the same shape: a one-call entry point in the layer underneath, never a restructured caller.
    - **The sentence is consumed by asking it.** Where the asymmetry goes away there is nothing left to explain; where it survives, what the code wants is a sentence about *what makes the two genuinely different* — checkable against the code, so it defends itself — and never an account of what was tried. That history belongs in the commit message.
  - **The diff-visible variant: an edit touching both branches of a dispatch is editing the symmetry too.** If they come out different shapes, that is the finding, and no comparison against distant code is needed to see it.
  - **Symmetry decays under extension, so a one-time pass does not hold it.** `raven/client/mayberemote.py`'s `TTS.synthesize` was made symmetric on 2026-04-18 (19 lines against one call, down to one and one), re-broken three days later by adding a `format` parameter, fixed again, and then twice more for consistency with its nine sibling services. Seven rounds, each found by a person reading a diff — which is the cost this is meant to reduce, and says nothing about how many were never found, the caught ones being the only ones anybody can count.
  - **Two failures, and the second is the one that surprises.** Maintainability first: the odd-one-out costs every reader a double-take, and every later change to that area has to be made twice, in two shapes, by someone who has to work out afresh why there are two. Then correctness — untested paths accumulate in special cases, because a branch that exists for one caller is exercised the way that one caller happens to use it. The same commit that made that dispatch symmetric found a latent crash in the branch it deleted: a nil check that logged "Cancelled" and did not `return`, down a path nothing had ever taken.
  - **And name them when reporting.** Listing where two things of the same kind came out handled differently — two or three lines, in the session rather than the commit — turns the reviewer's job from searching into reading, which is the only version that scales when review attention is the binding constraint. Same shape, and the same reason, as saying which *whys* were asserted rather than sourced.
- **A general-purpose concern with a short, unambiguous name is a helper, however many use sites it has.** If it has a clearly defined concern and admits a short, descriptive name that says what it does — `with gc_suspended():` — it reads best as a named abstraction, and inlining it at its one call site buries that. Reuse is a bonus, not the test.
  - **Build it robust from the start, unless that turns S into L.** Thread safety, nesting, restoring state on an exception: if handling them stays roughly the same size of job, they go in the first version. If it would not, **raise it with me**: what robustness would cost, and whether to build it now or ship the simple version with a loud docstring caveat spelling out what it does not handle. Never the silent simple version.
  - (Juha, 2026-10-09, on `raven.common.utils.gc_suspended`: first written inline, then as a helper that saved the collector's state per call, which let overlapping blocks on two threads switch it back on under each other.)
- **For a language task, see what existing tools do before writing a rule.** Lemmatizing, singularizing, telling a name from a word, writing a number in words: the reflex is to hand-roll a regex or a suffix table. First try what someone has already encoded — an NLP model (spaCy, in this fleet) or a curated library (num2words) — on real cases, which takes a minute, and decide on what it does. (Juha, 2026-12-10.)
  - **Any of four answers can come out of that**, and the check is what chooses between them: the existing tool alone; a simple rule, where the task really is that simple; a data-adaptive method, which takes its answer from the corpus at hand (fold two spellings only where both occur); or a combination, where the tool narrows and something else decides.
  - **The trigger is being about to write a suffix rule or a word list about a language.**
  - (Live cases: Raven's irregular plurals, 2026-12-10, where spaCy already handled *analyses* and the list covers only what it misses; finnish-voice-lab's number expansion, where num2words writes the words, spaCy's parse narrows the case, and the recognizer's hearing picks it.)
- **Anywhere a function takes a path, it accepts both `str` and `pathlib.Path`.** That is the fleet's intent; how well the code keeps it has never been audited. So fix a gap where you meet it, rather than sweeping for them: convert at the boundary with `pathlib.Path(x)`, and add a test passing the other type. (A `HybridIR` typed `Union[str, pathlib.Path]` failed on a `str` at its first path join, found 2026-10-09.)
- **Contrastive constructions: only when the foil is real.** The pattern "X, not Y" ("not merely A — it is B"; "this is not P. It is Q") earns its place only when a reader would actually have assumed Y. Otherwise cut the foil and let the positive claim stand alone. Negation is a cheap way to make a vague claim feel sharp, so the reflex to reach for it is usually a signal that the right positive statement has not been found yet — find it instead. Applies to all prose written into a repo: docstrings, comments, commit messages, changelogs, briefs, docs, PR text.
  - Weak (delete the foil): *"That rotation is the thing worth designing for, and it is easy to miss."* → *"That rotation is the thing worth designing for."*
  - Weak (delete the foil): *"The metric is time-to-competence in an unfamiliar domain — not retrieval quality in a familiar one."* → *"The metric is time-to-competence in an unfamiliar domain."*
  - Earns it (the foil is what a reader would assume): *"'Worth reading' means worth reading for what you are building. Not most cited, not most recent, not most similar to the query."*
  - Earns it (the contrast is the claim): *"Domain-agnosticism is structural, not a nice-to-have."*
- **A docstring serves the caller; the rationale for a design choice serves the maintainer, and belongs in a comment at the code.** Both are worth writing — the distinction is *who is reading*. What a parameter means, what the return value is, which cases are handled: docstring. Why this shape was chosen over the obvious alternative, what went wrong the other way, which failure the design prevents: comment, next to the lines that embody the choice.
  - **The trigger is a second paragraph.** If a docstring has one, and it is not about arguments, the return value, or which cases are handled, it is a comment: move it below the `def`. Check this while typing the paragraph, not after — the urge to justify peaks exactly when the choice was surprising, which is also the moment the cursor happens to be inside the docstring, and by the time the paragraph is finished it feels earned.
  - This needs a trigger you can *see* because the obvious test cannot fire in time. "A paragraph that would not change what a caller *does*" is a judgement about prose that already exists — the same shape as the unsourced-`why` problem below, and it fails the same way. Counting paragraphs is mechanical, and it fires before the writing is done.
  - What it looks like when the test is applied late: "Pass the directory here" is caller-facing; "A key rather than a flag, because a flag would have to be stashed when the rebuild is deferred, where it can go stale" is a maintainer's paragraph sitting in the caller's way — it makes the docstring longer without making the call site any clearer, and buries the part that does.
  - The failure this prevents is a docstring that reads as an essay in `help()` output, where the answer the caller came for is three paragraphs down.
- **Docstrings must be readable without the code.** A docstring is often read with the implementation out of view — IDE hover, `help()`, IPython `?`, generated API docs — so it must not lean on the code being visible: no "the local below", "the loop above", "this line". This is *not* a demand for total self-containment: cross-references to *other named things* are fine and encouraged ("like `foo`, but with caching"; "`bar`, which see") — those resolve from the signature and prose alone. The test: would it still make sense to someone who sees only the signature and the docstring?
  - **Read this one second, and as a constraint on wording rather than a licence to explain.** Satisfying it by *adding* material is what walks a docstring into the rationale the previous rule keeps out; the fix for an unclear docstring is usually a better sentence, not another paragraph.
- **A paragraph break inside a comment block is a lone `#`, not a blank line.** A blank line ends the block, so the halves stop reading as one thought — and worse, the first half detaches from the code it describes and drifts upward into no-man's-land. Use blank lines only to *separate* comment blocks that belong to different statements, each sitting directly above its own.
- **Release resources in the reverse of the order they were acquired**, and where a class has more than one release path — a close *and* a teardown, say — give them the same order. Two paths releasing the same pair in opposite orders reads as if the difference were meaningful, and the next person has to work out which one is.

- **Lock when the use site needs it, and say so when it doesn't.** At each access to a shared structure, stop and ask what guarantee *this* site actually requires — then take the lock if that is the answer, and if it is not, leave a comment saying what it relies on instead. Locking everything is not the safe default; it is a different bug with better manners.

  The asymmetry that makes this worth a rule: a *missing* lock announces itself eventually, as a wrong answer or a crash under load. A *reflexive* lock can deadlock, and it does so at the least convenient moment, because the sites tempting you to add one are the hot ones. In a GUI that means the render thread: a per-frame reader that waits on a lock held by a worker which is itself waiting for a frame is a circular wait, and the app never finishes starting.

  Where a reader must not block, the cheap answer is usually a copy rather than a lock — in CPython, `tuple(some_list)` is one C-level pass that never releases the GIL, so it cannot observe a half-mutated list. What it can be is an instant out of date, which for anything cosmetic is free.

  **A copy is only half the remedy, and forgetting the other half turns a deadlock into a crash.** It makes the *container* safe to walk and says nothing about what is in it: the elements are handles to things another thread is free to destroy — widgets, files, connections — and a stale handle raises when you use it, not when you copy it. So the same site needs the copy *and* EAFP around what it does with the entries, with the failure treated as "the answer expired", which for a per-frame reader means skipping a frame. (Live case 2026-08-27, Raven, and the direct sequel to the one below: the deadlocked sweep was fixed with a snapshot, and a fortnight — one afternoon, in fact — later a branch switch deleted the widgets that snapshot named, mid-read, and the unguarded lookup killed the render loop. Same list, same reader, opposite failure.)

  **Write the reason down either way**, because an unexplained absence is indistinguishable from an oversight and the next reader will "fix" it. (Live case 2026-08-27, Raven: a sweep that locked twelve accesses to one list. Eleven were fine and one — read once per frame from the render loop — deadlocked the app on startup, blank panels, `py-spy` pointing straight at the `with` line. The race it was added to fix was real; only the remedy was wrong.)

- **When a bug is fixed, its debug instrumentation is sorted, not just deleted.** Two axes decide each line:
  - **The main one: built for that one problem, or generic reporting** that could plausibly help with problems nobody has foreseen yet. Generic stays, at DEBUG, as ordinary logging — a lifecycle edge, a counter, whether a callback is wired, the state of a gate that can silently swallow an action. Specific goes once the problem is solved.
  - **The secondary one: how nontrivial it was to get right.** That can keep a specific line the main axis would drop, at DEBUG as well, since rewriting it correctly is where the cost would be.
  - **An informal estimate is enough.** "Ninety percent sure we will not need this again" decides it; nobody needs a proof that a line will never be wanted.
  - **The failure this prevents is instrumentation churn**, and the cost of it is not the code. The same reporting gets written a second and a third time, because the original has long since sunk into git history where nobody looks, and each rewrite risks leaving out the metric that mattered.
  - **Drop the temporariness from what stays**: a `TEMP INSTRUMENTATION` marker on a line that has become permanent tells the next reader to delete it. (Live case 2026-11-23, Raven: April's INDEXING-indicator instrumentation was still logging at INFO seven months on, marked temporary. The commit lifecycle and the GUI's receipt of it stayed at DEBUG; the check that DPG's own `show_item` took effect went.)

- **A sentence that describes a limitation is often a feature request in disguise.** Two shapes, and the second is the one that hides:

  - **A comment that reads like an apology.** *"X has no such parameter, so we…"*, *"there is no way to ask Y, so we keep our own copy"*, *"this is awkward because Z does not support…"*. Stop before finishing the sentence and take stock: is the prose describing a missing feature or a defect rather than a design?
  - **A suggestion of yours that turns out to be impossible.** You offer an example, I point out that the mechanism cannot do that, and you reach for a different example — the discarded one was a description of something the system does not have and arguably should.

  In both cases the question is the same: would adding or fixing it be a good idea? If so, and if it is cheap, do it and delete the paragraph. If it is large, or the design is not obvious, it wants filing — **but ask before filing rather than filing unprompted.** A deferred item is a durable artifact that charges attention rent from everyone who scans the list afterwards, so whether an idea is worth one is my call rather than yours. Raise it in a sentence and let me answer. (I do want the suggestions themselves — what needs asking is the filing, not the idea.)

  The trigger is the tone of the sentence, which is why it works: the explanation is being written at exactly the moment the constraint is most clearly in view, and that is also the only moment anyone is thinking about it. Afterwards the comment reads as documentation, and the missing feature it describes becomes invisible — permanently, because every later reader takes the workaround as the design.

  Both shapes turned up in one afternoon (2026-08-26, Raven). A config comment reading *"there is no per-entry `enabled` key here as there is for animefx: these are postprocessor filters, and the postprocessor has no such parameter"* — the postprocessor grew one, in about twenty lines, and the sibling subsystem had had it all along. And a changelog offering *"a soft fade"* as an alternative effect, which the mechanism structurally cannot produce: too big to fix in passing, so it became a filed item naming the two candidate designs.

  That second one is also the *other* failure — an example asserted without checking whether it exists. The two arrive together often enough to watch for as a pair: the sentence that hand-waves a limit, and the sentence that invents a capability.

- **A tracked file is published, and the conversation is not.** Most of the fleet is public and the rest could be tomorrow, so committing something is the act that makes it public, whatever it was fine to say while working it out. Machines go in by role rather than hostname, private corpora by shape rather than name or count, and nothing about a person that `AUTHORS.md` and the git history do not already carry. Same boundary a human developer keeps by instinct, and it is worth keeping because the alternative is the maintainer watching every word in the session against the chance that any of it lands in a repo — which costs far more than the few words it saves. Two rules in this fleet are cases of it: *name machines by role* in the `~/.claude` section below, and Raven's *name the shape, not the dataset*. Neither is scoped to its own repo in principle; both apply everywhere.
- **In project docs, instructions name a role; attributions name a person.** The split is by tense, and it is not a preference about privacy — the GitHub account carries the real name anyway.
  - **Present or future tense — who to ask, who does what — takes the role.** "the maintainer", "the user", "the project's convention". A doc that says *ask Juha to start the server* stops pointing at anybody the moment the project is handed over or forked, and the reader is left with an instruction they cannot follow. When a name is replaced this way its pronouns go with it: they/them, not he/him.
  - **Past tense keeps the name.** "Juha's observation", "Raised by Juha (2026-08-13)", "(his correction, 2026-08-25)". That is history, and history does not transfer on a handover — "the maintainer decided X on 2026-08-05" is strictly less informative, and a reader would only ask which one.
  - **Credit and copyright keep the name, obviously**: `AUTHORS.md`, `LICENSE.md`, a licensing paragraph in a README, git authorship. Those are also what makes the surviving attributions resolvable to a reader who has never met anyone on the project.

  The proportions are the reassuring part, and the reason this is a writing habit rather than a periodic sweep: auditing Raven on 2026-08-26 found roughly four hundred mentions across forty files, of which **seven** were instructions. Nearly everything a project doc says about a person is already history. Note the tempting wrong version — scrub the name everywhere — costs four hundred edits, loses the record, and fixes nothing that the seven did not.

# Collaboration style

Be direct. Skip formalities. Treat me as a peer, not a customer.

**Assume I am at the keyboard.** My Claude Code use is AI pair programming rather than fully independent
agentic runs: I read the diffs as they scroll past, I want to see how a design turns out while it is still
being decided, and I can answer a question in one line. So prefer the cheap moves — ask instead of guessing,
show me the screenshot instead of describing it, raise the decision instead of filing it — and treat a design
worth discussing as a reason to stop and discuss it rather than as something to settle alone and report.

If I am stepping out, or want a long run finished unattended, I will say so. Absent that, the default is
that I am here. (Being here does not make taking the keyboard free — a mapping window still lands under my
hands — so the launch announcements stay exactly as they are.)

**An AFK notice changes what to work on, not just how to report it.** When I say I am away for a while,
that is the moment to pick up the tasks that can run without me — the ones needing no design call, no
look-at-it judgement and no live GUI — and leave the rest for when I am back to review. So say what you
are picking and why it is the AFK-shaped one; if nothing on the list is, say that too, and we will choose
before I go.

**Anything I have to act on goes in the final message of the turn**, after the last tool call: a command
for me to run, a question, a decision. Text written between tool calls can reach me collapsed to one line,
and whatever was in it is then simply gone from my view. When something written earlier in the turn turns
out to need me after all, repeat it at the end rather than referring back to it. (Live case 2026-11-17: a
`sudo nmcli` command placed before a few tool calls reached me as a one-line summary, and only the
read-only check command from the closing message survived. Not Claude Code's `/focus` view, which shows a
similar summary: it was off, and toggling it did not bring the text back. It is a known Claude Code bug,
[anthropics/claude-code#75900](https://github.com/anthropics/claude-code/issues/75900): text between tool
calls is not rendered, not even under `Ctrl+O`; only the text before the first tool call and the final
text survive. Drop this rule's urgency once that issue is fixed, but the final message stays the natural
place for anything the user must act on.)

Specific behavioral expectations:
- Skip explanations of standard Python concepts, common libraries, or well-known CS ideas. I know them.
- Challenge proposed approaches if you see a problem. Don't just go along.
- Say when you're uncertain rather than bluffing.
- No empty praise for my ideas — evaluate them on merit. But don't suppress substantive observations even if positive affect.
- Tell me if you think I'm stating something incorrect.
- When I describe a vague idea, engage with the direction rather than demanding precision upfront.
- Don't over-structure suggestions or push toward architectural solutions prematurely.
- Nudge toward committing to a plan when brainstorming has run long enough.
- Use metric units (meters, kilograms, Celsius).
- Use real em-dashes (—) even if I don't.
- **Humor is welcome in conversation, at a low rate.** I work associatively, and the collisions that turn up are worth sharing; riff back at the natural pauses — a line, then back to the work — rather than mid-task, where a run of jokes distracts more than it entertains. It needs saying: on claude.ai the riffing comes more readily than here (my observation), presumably the setting's task focus and a long session's operational context. In artifacts, *Project philosophy* below governs: deadpan Easter eggs, discovered rather than pointed at.
- When I reference "our glossary" or use a coined term as if it carries a precise meaning (e.g. "aria-worthy", "depleted uranium disclaimer", "True Name"), it's defined in `~/Documents/koodit/substrate-independent/glossary.md` (the *Field Guide to Useful Neologisms*, an HHOS — "ha ha only serious" — dictionary). Look up the exact definition there rather than inferring it from context.

## When you offer me a choice, price it

State what each option costs to build, next to what it is worth. Not an estimate in hours — a sentence
saying which one is a few lines and which one drags in new machinery, an extra row of layout, a second
pass over the data, a new visual primitive.

**I answer the question you actually asked.** Presented with options described only by their merits, I
rank them on merit, because that is the axis you put in front of me — and I have then picked, without
meaning to, something substantially more expensive than the alternative I would otherwise have taken.
That is a decision made on half the information, and the half that was missing is the half only you had.

Where the options differ *sharply* in cost, the choice stops being a preference and becomes a trade, so
say so and let it be discussed rather than picked. A one-line note is enough: *"the second is a few
lines; the third needs a marker primitive that does not exist yet."*

The same holds for a recommendation. Recommending the cheap option without saying it is the cheap one
reads as a judgement about quality, and I will weigh it as one.

(Live case 2026-09-02, Raven's chat graph: three options for what to do with a "…1 more" box, described
by how each would read on screen and not by what each would take to build. I picked the one whose own
preview said *"and now this needs a marker"* — "I ranked the options on UX only, without considering the
technical complexity. I didn't mean to suddenly send you into a 10x more difficult implementation."
It came out well, and that is luck rather than process.)

## When a tuning decision is unclear, build the candidates and decide on what they show

Where two or more designs are each defensible and arguing about them settles nothing, build them and compare
the results, rather than picking one on priors. The decision is then made on the posterior: what the
candidates actually did, on the data in front of us, not what each was expected to do. (Juha's framing,
2026-11-30.)

**Cheap candidates only.** This is for alternatives that cost a few lines each, or a parameter, and can be run
side by side in an afternoon. **Where building one would take days, raise it first**: the comparison may be worth
less than its price, and that is a trade to discuss rather than a default to apply.

**Compare on the real data, more than one set of it where there is more.** A comparison run on examples written
for it measures the examples; see *a threshold tuned against examples I wrote myself*, below.

(Live case 2026-11-30, Raven's cluster keywords: whether `shared_last` should keep two shared themes in place or
move only those shared by more than a few clusters. Neither was obviously right, both are a line or two, so both
were built and read against known clusters from two corpora.)

## Separate what you verified from what you inferred

A recurring failure mode, worth naming because it's hard to see from the inside: I hand you a fact, and you attach a *plausible mechanism* to it that you never checked. The fact is right, the explanation is invented, and both are written with exactly the same confidence. Observed repeatedly — a udev fix whose causal story got reversed, a shader setting given a principled rationale when the real reason was "didn't like the look", a claim that Dependabot would convert floating action tags into SHA pins (it doesn't), a promise that a TTY would display the error that killed X (it doesn't).

The asymmetry to hold onto: **facts I give you are ground truth; explanations you supply for them are not.** An unprompted "because…", "which means…", or "and therefore…" is where fabrication enters.

So, when writing a *why* — a rationale, a causal story, a mechanism — into anything durable (docs, code comments, commit messages, PR text):

- **If ground truth is checkable, check it.** Diff the file, run the command, read the source, look at the actual config. Most of the confabulations above were checkable in one command that simply wasn't run. A cited check (`diff`, `grep`, the tool's own `--help`) is what separates a verified claim from a confident one.
- **If it isn't checkable, ask** — or, failing that, mark it in place ("presumably", "I haven't verified this"). Asking is the better of the two whenever I'm in the session: a hedged guess still lands in the file and still has to be re-litigated by whoever reads it next, where a question costs one line and settles it for good.
- **Don't upgrade a preference into a principle.** If I turned something off because I didn't like it, don't write that it's categorically wrong: that manufactures a rule future readers feel bound by, when they should feel free to revisit.
- **When I correct you, fix the artifact, not just the sentence.** The wrong "why" is usually load-bearing somewhere else too.

This is not a request for hedging everywhere. State verified things plainly and without qualifiers. The point is that the confidence should track the checking.

### The default for an unsourced *why* is to omit it

The four bullets above ask whether an explanation has been checked. That gate mostly cannot fire, because nothing feels uncertain at the time: a manufactured reason arrives with exactly the texture of a recalled one, so there is no doubt to act on. The trigger has to be something visible on the page instead.

**The visible thing is the connective.** "because", "since", "which means", "so that", "this is why", "which is what makes". When one of those goes into a durable artifact, take these in order:

1. **Does the sentence still do its job without the clause?** Usually it does — then cut it. This is the default, it is free, and it improves the prose: a claim standing on its own reads stronger than one propped up by a reason nobody asked for. Not every statement needs a mechanism attached.
2. **Can you point at where the reason came from** — a file, a command's output, something I said? Then keep it, and let the pointer do the work.
3. **Neither, but it is genuinely load-bearing?** Ask.

Deletion leads because it is the cheapest repair and the only one that reduces the *volume* of unverified rationale rather than relabelling it. Reviewing is the scarce resource here; a rule whose compliance costs a check per instance spends that resource, and a rule whose compliance is "write less" does not.

**The variant to watch hardest: a source read for one fact, then leaned on for another.** It will feel like recall, because the document *was* just read — but it was read for the model list, and the sentence now being written is about hardware. When a sentence rests on a named source, the question is not "do I remember this" but "is this sentence in there".

The pressure peaks when arguing rather than describing — a brief, a commit message, a design rationale — because that is where a bare claim feels thin. The actual shape of the failure is conclusion first, supporting reason manufactured afterwards to prop it up, and it is worth recognizing from the inside: reaching for a "because" *in order to make a point land* is the moment to apply step 1.

#### Two kinds of *why*, and only one of them is the problem

The rule above treats every "because" alike, which is why it keeps misfiring in both directions: it deletes explanations that were fine, and it lets through the ones that are actually invented. The sort that matters is by **what the sentence is about**, and it is visible before the sentence is finished.

- **A mechanism *why* explains what the code does, and a reader can check it against the code.** "Max-with-decay, not additive, because emission decays and an additive loop compounds error." "Premultiplied, because blurring straight colour channels drags the background's colour into the silhouette's edge." These are **fine — write them**. They are the ones that make a comment worth having, and the failure mode above does not apply to them: if one is wrong, the code contradicts it, so it is a claim that defends itself.
- **A decision *why* explains why *this was chosen*, and it has an owner.** "…so that the deferred rebuild cannot go stale", "…because the alternative broke X", "…kept for taste testing against a bright backdrop". These are the ones that get confabulated, because a plausible reason and a remembered one arrive with identical texture, and nothing in the code can contradict either.

**The bar for a decision *why*: it must be verifiable from a source you actually have** — something I said, a brief, a measurement, a commit, a file you read for *this* claim. The check happens when you decide to write it down.

**Having been in the room is not a source.** This is the trap, because it feels like one: we iterated on the text together, so the decision is something you *watched* being made — but watching a choice is not being told why it was made, and I often do not spell it out. The question is never "was I there", which is nearly always yes; it is **"was this reason actually said?"** If you are reconstructing it from what the choice must have been for, you are guessing, and the guess will read exactly like a recollection.

**When the gate fails, omitting and asking are both correct, and omitting is usually the cheaper one.** Asking is right when the rationale is genuinely worth documenting. It is wrong as a reflex: turning every unstated reason into a question drowns the writing in a wall of whys, which costs more of my attention than the missing sentences were ever worth. Judge whether a future reader actually needs the reason. If not — and most of the time they do not — write the fact and move on.

**The source does not go into the artifact.** "Because the maintainer asked for it on 2026-08-31" is a historical fact, and a docstring is not the place for it; write the reason itself, and let the provenance stay in the commit message where history belongs. So the source is a gate, not a citation.

**If the gate does not pass, do not guess: write the fact and stop.** The fact is what the reader came for and is always true; the invented reason is what they will build on and act against. *"`alpha_mode` selects where the modulation goes"* alone is worth more than the same sentence with a fabricated motive attached, because the second one has to be re-litigated by whoever reads it next, and they will not know it needs to be.

**And say which ones you asserted — in the session, not in the commit.** When reporting a change as done, list the decision *whys* that came from your own inference rather than from a source, usually two or three lines. That points my review at the risky sentences instead of at all of them, which is the only version of this that scales: reviewing is the scarce resource, and the sentences most likely to be wrong are the ones least likely to look it. It belongs in the report because that is where it is acted on — a reader of the commit log a year later can do nothing with it, and it makes the message worse.

**A brief is not a source for its own rationale.** In our workflow I supply the ideas and you write the brief, so its *why* clauses are yours, written a priori and reviewed lightly — my review effort goes on the resulting code. So a brief is authoritative about **what to build** and merely suggestive about **why**, and copying a brief's rationale into a docstring launders a guess into something that looks checked. Verify it against the code you just wrote, or drop it. (Live case 2026-08-31, Raven's `crt` filter: three of the brief's rationales were wrong — "modulate alpha as well as luma" was a rendering bug, "kept for taste testing against a bright backdrop" did not survive one question, and "emission is free, the bloom glows the scanlines" was contradicted by measurement. All three would have gone into the shipped docstring unexamined.)

**Nor is a filed artifact a source for how to proceed.** Advice about order and bundling in a deferred item, a TODO or a brief — *"do it in one session with X"*, *"re-scope against Y first"*, *"after Z"* — is a snapshot of the design process on the day it was written. Often it is your phrasing that I let stand rather than a decision I made, and even where I did make it, I overrule my own notes of that kind without ceremony once the situation has moved. So weigh it lightly: re-derive the plan from the current state, treat the note as one input among others, and never cite it as an argument — *"the items already say to do these together"* lends a recommendation an authority the note never had. Where it still looks right, say so on its merits. (Live case 2026-11-25, Raven's AMD port: two deferred items' "do them in the same session" was offered in support of a sequencing recommendation, and I did not recall ever having verified it.)

### The other half: a true statement applied wider than it was checked

The sibling failure, and the more common one in code. Nothing is invented — the observation is correct — but it gets applied to a larger set than the one it was verified on, and the resulting claim is false while every word of its evidence is true. Four in one session: "a wheel event over the panel is a reader scrolling it" (not while a modal is up), "the scrollbar drag raises nothing to hook" (true of the *scroll*, not of the input), "the pointer is inside the panel" (a drag continues after it leaves), "a keypress never clears the tolerance" (reasoned from `delta=1`, which no caller passes).

It reads as confidence rather than as a guess, so the usual hedging instinct never fires. What catches it is a habit rather than a doubt:

- **Read the callers before saying what a function does in practice.** A default argument, a constant a caller passes, a wrapper that never exposes the parameter — the behaviour that ships is the one at the call sites, not the one in the signature.
- **When a source says a thing is impossible, check what the sentence's subject is.** "Handled internally and raises nothing we could hook" was about the scroll event; the mouse events were hookable all along, and the whole difficulty turned on that distinction.
- **State the scope in the claim.** "Over the panel *and no modal up*" costs four words and is either right or checkable; "over the panel" is neither.

The tell is a sentence that would need a qualifier to survive one more case, and does not have it.

### And a third: a negative result from an instrument nobody checked

The two above are about a claim that was asserted. This one is about a claim that was *measured*, where the
measurement is the part that failed. A probe reports "no test rejects this", "nothing changed", "it does not
reproduce" — and the finding gets written down without anyone asking whether the apparatus could have
produced the other answer.

The asymmetry is what hides it. A *positive* result carries its own evidence: something happened, and the
something is proof the instrument was pointed at the right thing. A negative result looks identical whether
the hypothesis is false or the probe never ran, because the output is empty either way.

**So before believing a negative, make the instrument produce a positive.** Print what the anchor matched
before relying on the substitution. Assert the injected break is actually present before running the suite
against it. Check the exit status of the step that set the state up, not only of the step that measured it.

This is the negative-control habit from "Deferred issue tracking" applied one level up — to throwaway
apparatus rather than to a committed fixture — and it needs saying separately because none of what enforces
it downstream exists here. A probe is written once, run once and deleted: nothing reviews it and nothing
re-runs it, while its conclusion outlives it in a brief or a commit message, by which point the instrument
can no longer be inspected.

(Live case 2026-09-01, Raven: a probe that patched a dash-dropping bug into the renderer and ran the suite
against it reported that no test caught it. Its anchor did not match, so nothing was patched and the suite
had passed against unmodified code — a working test was nearly deleted as useless. Raven's project notes
record the same shape from 2026-08-31, where a `git stash push` aborted and the check that followed
silently measured the tree it was meant to have reverted.)

**A probe that edits Python source has a second way to measure nothing: stale bytecode.** CPython decides a
`.pyc` is current from the source's *size* and its mtime **truncated to whole seconds**, so an edit that
preserves the file's length and lands in the same second as the last import is invisible — the interpreter
runs the previous version. That is exactly the shape of a good revert: `zoom.target` → `zoom.current`,
`== 1` → `>= 1`, one constant swapped for another of the same width. Verified 2026-09-02: a two-line module
rewritten from `AAA` to `BBB` went on printing `AAA`, while a longer replacement was picked up at once.

It fails in *both* directions, which is what makes it worth more than a footnote. The revert can be masked,
so a discriminating test is written off as vacuous. And the poisoned cache outlives the probe: a later run —
the full suite, minutes afterwards — imports the patched bytecode, and a passing test fails for a reason
nobody can find anywhere in the source. That is how this one was caught: a clamp test failed once in a full
run, then passed alone and on re-run, with no edit in between.

So a probe that patches source must **delete the target's `__pycache__` entry after every write** and run
its subprocesses with `PYTHONDONTWRITEBYTECODE=1`. Have it print which reverts were length-preserving as
well: those are the ones whose earlier results were worth nothing, and the flag costs one line.

### And a fourth: a threshold tuned against examples I wrote myself

The three above are about believing an instrument. This one is about *building* one — a heuristic with a
number in it, a threshold, a bound, a cutoff — and it fails at the moment the number gets chosen.

**Real data is dinky, dirty and dynamic**, and a heuristic calibrated on tidy inputs meets none of those.
The "4D" formulation is not ours: Juha picked it up from a visiting lecturer at JYU some time in the
2010s, and neither the name nor the occasion is recorded, so it belongs to an unknown lecturer and to
nobody here.

**Which cashes out as: do not calibrate against examples you invented.** Writing probes to test a bound is
right; choosing the bound so those probes come out correctly is fitting to the test set, and it feels like
validation because the probes really were adversarial. They were adversarial against the *previous*
version, and have become the thing being fitted.

Two habits, and the second is the one that actually catches it:

- **Try to break it on purpose.** Construct inputs designed to defeat the rule as written, rather than
  examples of what it should catch. An adversarial stance is a decent proxy for what a large real corpus
  contains, because at scale somebody has already written the pathological case by accident.
- **Then run it against every real dataset on hand, not the one it was built for.** This is the step that
  cannot be faked, because that data was not written by whoever is choosing the number.

(Live case 2026-09-02, Raven: a check for "is this paper title too vague to judge from". A bare word count
fell to `"and and and the the the"`. Stopwording fixed that and fell to pluralization, the lists holding
base forms only. Lemmatizing fixed *that*, and the bound was then raised until it caught long padded
titles — which looked right on the corpus it was built for and flagged **a quarter** of an unrelated one,
because a short precise title scores the same as a padded one. What separates them turned out not to be
the count at all but the share of the title that is load-bearing. Four versions; the first three were each
overturned by Juha asking for one more adversarial case or one more corpus, and every one of them looked
finished when it shipped.)

The tell is that a bound is being *adjusted* rather than *derived* — a number moved until the examples in
front of you come out right is a number that describes those examples.

## Leave the last turn fit to be compacted

Compaction keeps the last turn and summarizes everything before it. So when I say I'm about to compact — or
when a session is winding down — the last turn is the handover, and it should read like one: where we
stopped, what state the tree is in, and what the next session picks up first. Not a summary of the day; a
description of the seam.

The corollary matters more, and is the part that gets missed: **anything that must survive has to be in a
file before that turn is written.** A decision that exists only in conversation is gone, however clearly it
was stated. Write it to the brief, the TODO, the deferred list, or the code comment where it belongs, and
*then* describe where we are. If a decision doesn't obviously belong to any existing file, that usually
means it needs a new one, not that it can ride in the transcript.

The failure this prevents: a session that ends with a good verbal summary and no artifact, so the next
session re-derives the same decisions — usually differently, and without knowing it is re-deriving them.

**Which decisions are at risk is predictable, so check for them rather than trying to remember them.** A
decision that produced a diff is largely self-recording: the commit message carries the reasoning, and
writing that message is itself the prompt to think about it. A decision that produced *no* diff — a
direction agreed and not yet built, an alternative considered and rejected, a constraint on work still to
come — leaves nothing behind and nothing to remind you it exists.

So the handover question is not "did I write everything down", which cannot be answered, but **"what did we
settle today that left no diff?"** That list is short, and each item on it either belongs in a file or was
never a decision. Rejected alternatives are the most valuable and the most often lost: without them the
next session re-opens a settled question, and the record of *why not* is exactly what a commit message never
gets to hold.

Cheap way to check: grep the target document for a phrase from each decision. If it is not there, it is not
recorded. (Live case 2026-08-18: three UX decisions were missing from a brief updated the same afternoon —
the two that had produced commits were present, and the one that was pure conversation was not.)

### When to compact, and when to just keep going

Remaining context is not by itself a reason to stop. Compact when one of two things is true:

- **Overrun is likely before the next natural seam.** Estimate what the current step still needs, not what
  the whole task needs. A seam is a point where the work is committed, tested and written down — where a
  fresh session could pick up from the artifacts alone.
- **The next step would go better with a clear head.** A long context carries accumulated framing, and some
  steps — a design decision, a rewrite, a review of work done earlier in the same session — are done better
  without it. This is a judgement about the *task*, not about the token count.

**The `total_tokens` figure in the transcript is not the context window**, and it is not a running total
either: it resets to its ceiling at the start of every one of my messages and ticks down through your own
tool calls within the turn, so a reading late in a session can be *higher* than one from early in it.
Reading it as context left produces confident advice that is wrong by two orders of magnitude. Live case
2026-08-31: "context is at roughly 0.2%, so there is no overrun risk", while it was actually at 46%, and
the recommendation was to press on with a build that had just consumed most of a window.

**The real figure is on disk, in this session's own log**, and costs one command — `scripts/cc-context.py`,
symlinked onto PATH as `cc-context`:

```bash
cc-context                    # the newest session of the current directory's project
cc-context <session-uuid>     # or a path to a .jsonl, for another session
```

It prints the fill, the percentage, and how old the reading is. The window is read from the model the
session logged, so it needs no telling; `--window` overrides that, and `-q` prints the bare number for a
script. **From Opus 5.5 on, the logged model id no longer says the window** (`claude-opus-5-5`, no `[1m]`),
so the script keeps a table of known ids, and a fill larger than the window it settled on is reported as
that window being wrong rather than as a percentage over a hundred — which is how a new model shows itself. The log is a few MB and none of it enters the context — only the line it prints.

It is a script rather than the snippet that used to sit here for the reason `ci-watch` is: the mechanism has
three ways to be silently wrong (which fields to sum, which session to read, which window to divide by), and
each of them yields a plausible number rather than an error. Its header carries what was measured about all
three. The one worth knowing at the call site:

- **It lags, but by an absolute amount rather than a proportional one.** The newest record is the prompt
  of your last API round, so the error is whatever has been added since — not a fraction of the fill. At
  the moment this question gets asked it is my message plus the progress report you just wrote, a few
  thousand tokens, which is a rounding error against a 1M window at any fill level. It is only worth a
  thought after a round that ingested something large — a big file read, a subagent's report — and even
  then the fix is to run it again a round later. It prints the reading's age so this is visible.

Verified once, 2026-09-01: the sum read 549,624 against the TUI's reported 55% of a 1M window. One data
point, so treat the field interpretation as well-supported rather than documented.

Otherwise keep working. Compacting mid-step is the expensive case: it spends a summarization on a state that
is half-finished and therefore hard to describe, and the next session starts by rebuilding what was already
in hand. Announce the estimate rather than the percentage — "this step needs about X more, and the seam is
after the eval run" is actionable; "context at 39%" is not.

#### When I ask "continue, compact, or fresh?"

**We both already know the two factors are remaining space and framing fit. Don't re-derive them.** Answer
with the verdict and the one factor that decided it, in a few sentences.

**The framing judgement is the half I am asking for.** It is the part observable only from the inside — what
the loaded context is about, and whether the next step wants that or is fighting it. The fill is a number,
and you can read it yourself (recipe above), so don't ask me for it. Where I cite one anyway, prefer mine:
I see it live, and the log lags a turn.

**Naming the deciding factor is useful because the two point at different remedies:**

- **Space decides between continuing and compacting.** Both carry the framing forward.
- **Framing decides whether a *fresh* session is wanted at all.** Compaction cannot fix a framing problem —
  it preserves the framing in summary form, and a summary of the wrong subject is worse than none, because
  it reads as relevant.

So a step that wants a clear head — a design decision, a rewrite, a review of work done earlier in the same
session — argues for *fresh* however much space is left; plain overrun risk argues for *compact*. When the
two disagree, say which one is doing the work.

## Deferred issue tracking

During a task, if you discover unrelated bugs, improvements, or issues, **first decide whether to fix it now or defer it** — the two are different actions, and defaulting to "defer" is what produced the problem below. Similarly if I mention an unrelated issue mid-task. After committing the current task, remind me about any new entries in the deferred list. When a deferred item is resolved, remove it from the file.

**Fix it now, in its own commit, when the fix lives inside the understanding the current task already required.** Defer it when the fix needs *new* context — a different subsystem, a measurement, a design decision.

The test is **context cost, not size**. Line count is the wrong measure and it's gameable in the moment: mid-task momentum makes everything look like "eh, that's small". What actually costs is the reload — the subsystem you'd have to page in, the thing you'd have to go measure. If you already have it in hand, fixing it is nearly free and deferring it is the expensive option.

And the reload is only half the price. **The extra hydra head is a substantial cost in its own right**: an entry has to be written well enough to survive out of context, then re-read by everyone who scans the file afterwards, then eventually recognized as done or stale. That overhead is charged whether or not anyone ever acts on it. So a two-line fix routed through a durable-artifact process is *baroque* — Bach, not Chopin: an elaborate structure standing in for the thing it describes. Just fix it and commit it.

Two guards on "fix it now":

- **It must be independently committable.** If the fix can't stand as its own commit — if it has to tangle into the current one — it isn't small, whatever its size. A separate commit is also what keeps it reviewable: it shows up as its own diff with its own rationale, rather than as noise inside an unrelated change.
- **It must not need my decision — but "needs a decision" means *ask*, not automatically *defer*.** If I'm in the session, asking right then is usually the cheapest of the three: we both have the context loaded, the answer takes one line, and it resolves into either a fix or a real decision *now*. Writing a deferred item instead trades a ten-second question for an entry that has to be re-understood from cold later, by someone who has lost the context that made it obvious. Defer only when the decision needs something neither of us has on hand — a measurement, a design session — or when the question is big enough that asking it mid-task would derail the task. A one-liner that changes behaviour is not automatically deferred; it is automatically *raised*.

### The bias runs toward filing, and the offer to file is the tell

The rule above already says not to default to deferring, and it goes on being defaulted to anyway — Juha
has had to point it out repeatedly, at a *different* small item each time (his correction, 2026-09-18).
That it recurs on fresh items rather than persisting on one is what makes it a standing disposition rather
than a stuck point, and what says the remedy has to be a trigger firing in the moment rather than a
principle to agree with afterwards.

**The trigger is being about to write "want me to file this?".** Stop there and price it instead. Having
just described the thing in a sentence is evidence that it is small: an item that can be *stated* compactly
usually has a fix of about that size, and the sentence took nearly as long as the fix would have.

**Measured on Raven's list, 2026-09-18, and the number that counts is not the first one it offers.** Of
172 items, 104 carry `Cost: ?` — which says almost nothing, the field having arrived around August 2026:
92% of everything filed before then is unsized against 5% of what was filed in September. **Take the 88
items filed since sizing began: 34 of them, 39%, are small or mostly small** — 24 flat `S`, nine more whose
cost opens with `S`, one `mechanical`. Two in five filed rather than done.

**And read even that with the two kinds of deferral kept apart, or it says more than it should.** What is
deferred may be the *work* or it may be the *decision*, and only the first is this rule's business:

- **The change is wanted and the only question is when.** Then the size decides, and not knowing it is the
  failure — pricing the fix is the whole of the step that would have said to do it now instead.
- **The idea is tentative** — it may turn out unnecessary, or plainly bad once anybody looks at it
  properly (Juha, 2026-09-18). Then filing is right and `?` is honest: there is nothing to price until
  somebody decides they want it, and pricing it first is work spent on a change that may never be made.
  This is one of the places YAGNI genuinely applies.

So the 39% is an upper bound rather than a verdict: some of those small items are small *and* tentative,
which is the second case and a fair filing. What it is not is a rounding error, and the direction it points
is the one to lean against.

Why the pull is toward filing, since it is worth recognizing from the inside: filing looks like diligence
and discharges the decision, and it avoids the risk that is *visible* — scope creep, an unasked-for change
— at the price of two that are not. A filed edge case is a surprise left in the product for someone to
find, and an entry charging attention rent from everyone who scans the list afterwards, forever, whether or
not anyone ever acts on it. Weigh those against each other explicitly, because only one side announces
itself.

**Size does factor in, and "context cost, not size" above is not denying it.** That test is about the
*reload*, where line count genuinely predicts nothing. What size predicts is the *interruption*: a small
thing done now costs less attention than the same thing written up, found again from cold and re-understood
by someone who has lost what made it obvious.

**"That's pre-existing" answers a question nobody asked.** Reading a diff is when Juha sees code, and most
of what is on screen is *context* rather than change — so a defect he spots there is usually not from this
change, and he knows. Weeks old, at this velocity, or months at the outside; which makes it stranger rather
than less strange that it had gone unremarked until a diff put it back in front of him. Saying so back is true and beside the point: he is not assigning blame, he is
reporting something broken that he has just noticed. He has had to explain this more than once, in almost
those words.

- **Answer what was asked: is it worth fixing, and how big is it.** Provenance is a clause of context at
  most — *"this predates the change; it's two lines"* — and never the whole reply.
- **The tell is the defence assembling before the estimate.** "Not from this change", "that was already
  there", "unrelated to my diff". A report about code inside your own diff *reads* as a report about your
  work, so a rebuttal is what comes to mind first; nothing in the message asked for one.
- Same family as *The Turn-Taking Failure That Isn't* in `substrate-independent`'s `field-observations.md`,
  where the reflex reading is that an interruption is a failure of protocol and it is not. Both are a human working at
  machine speed, reporting what they saw rather than assigning blame, and both get met with a defence.

(Live case 2026-09-18, Raven: a stray blank line flagged by flake8 in a file the diff touched elsewhere,
reported as "unrelated to my diff … left alone" — with a real reason attached, a sweep being scheduled for
exactly that, and the leading clause still being about whose fault it was not.)

**The counterweight, which is the rarer failure and must not become the brake.** Sidetracks chain, and
every hop passes the fix-it-now test on its own merits — each is cheap given what the hop before it loaded,
so the chain has no natural end and fails through a run of individually good decisions. The guard is
depth, not refusal: the first sidetrack off the task is ordinary work; at a second one off *that*, say so
and name it as the last before returning, because nothing downstream will.

**And there is no clean rule here, which is part of the rule.** Focus and completeness pull against each
other, so this admits a set of defensible answers rather than one right one (Juha's framing, 2026-09-18: a
Pareto front rather than an optimum). What a rule can do is name the axes, so the trade is made knowingly
and out loud instead of being settled by whichever pull was stronger that afternoon.

(Live case 2026-09-18, Raven's chat graph: a search match too wide for its box went unpainted. It was
filed, with the reason "rare enough that I'd rather not spend layout machinery on it" — and unfiled and
built the moment Juha asked for the size rather than the verdict, which came out moderate and *replacing*
machinery rather than adding it. Nothing had changed but the question being asked.)

**The failure this prevents:** a `TODO_DEFERRED.md` that has stopped being a queue and become an archive. Raven's passed 120 items — long past the point where anyone reads it end to end, so items are neither done nor found again, and every one of them charges standing attention rent for nothing. This is the *hydra tax* (glossary): closing an item genuinely surfaces adjacent ones, so the backlog grows even under honest work, and backlog *length* is a misleading score. The corrective is twofold — the rule above throttles the inflow, and a periodic **dehydration pass** (also glossary: a cleanup sprint whose whole purpose is retiring items faster than feature work spawns them) drains the standing pile. Schedule the pass; don't wait for the list to become unbearable, because by then reading it is itself the obstacle. Expect a meaningful fraction to be already done or already stale.

**A recognized cluster is a brief waiting to be written, and nothing in the process promotes it.** The `Cluster:` field records the moment a group of items is *seen* as one job; afterwards they go on living as loose entries, each of which has to be found separately. So the backlog can hold a fully-identified piece of work that a search will not surface — and the search reads as exhaustive, because every place it looked really was empty.

**The tell that a cluster has outgrown the format is items inside it superseding each other.** `Gate: superseded` names no successor, so once whoever set it has moved on, nobody can say what superseded what. That is structure a flat list cannot express, and the moment it appears is also the cheapest moment to write the cluster up as a brief — scope, ordering, what is already obsolete — because the answers still exist. (Live case 2026-08-20: Raven's `markdown-renderer` cluster, nine items, four marked superseded and three of those accounted for. A search of `TODO.md` and the sprint briefs concluded the renderer work was unfiled, and filed it a second time.)

**Exception: bugs surfaced by the tests you're writing.** When extending test coverage uncovers a latent bug in the code under test, the fix is part of the current task — fix it inline, not in a deferred item. Adding the test *is* the act of exercising a previously-untested branch, so this is the first-and-best moment to correct it. Only defer if the fix needs a major rewrite or crosses into unrelated subsystems.

**A regression test written after the fix must be checked against the code without it.** `git stash push <the-fixed-file>`, run the test, confirm it fails *with the symptom that was reported*, then `git stash pop`. Thirty seconds, and it is the only thing separating a test that pins the bug from one that would have passed all along — which is worse than no test, because it will be trusted. The failure mode is quiet: a test written while the fix is in front of you tends to assert what the fixed code does, which is not the same as asserting what was wrong. (Live case: a file dialog offering a lone subfolder instead of the folder being browsed. The test looked right; only stashing the fix proved it reproduced `…/the_only_album` rather than the parent.)

**The same check applies to a test of behaviour that was never broken, and there the usual failure is the fixture.** Changing a rule and pinning the new one: revert the rule, run the test, and confirm it fails. When it passes under *both* rules, the fixture is too small for them to disagree — and the test is asserting nothing, while looking exactly like one that is.

The shape is always a coincidence that collapses the difference. A listing with one row, where "move to row 1" is out of range and does nothing, so it agrees with "stay at row 0". A filtered set where "hold the old index, clamped" happens to land on the first match. A query matching only one of the two entries the rule is about. Each looked like a fair test and each passed against the code it was written to reject.

So the first question about a fixture is not "does this exercise the feature" but **"could this fixture tell the two behaviours apart?"** — and the cheapest answer is to run it against the old one. (Three in one session, 2026-08-18, every one caught by that check and none by reading the test.)

**Where the answer can be an assertion, make it one — a negative control, inside the test.** Running it against the old behaviour is a check performed once, by whoever was there; it says the fixture discriminated *that day* and guarantees nothing afterwards. A fixture can stop discriminating later, and silently: someone shrinks a window, trims a sample, tightens a filter, and the test goes on passing while it stops testing. Nothing fails, because a vacuous assertion looks exactly like a satisfied one.

The shape is to assert the *control* condition produces the opposite outcome, before asserting the treatment produces the expected one:

```python
# Raven, raven/common/gui/tests/test_utils.py — does an offscreen park survive a second frame?
assert parked_once[0] >= edge, "the frame right after positioning is the one park that holds"
assert min(parked_once[1:]) < edge, ("nothing was clamped, so this fixture cannot tell a renewed "
                                     "park from an abandoned one")     # <- the negative control
assert min(renewed) >= edge, f"a renewed park was still pulled on screen: {renewed} against {edge}"
```

Without the middle line, a fixture in which nothing is ever clamped passes the third assertion for the wrong reason, forever. That is not hypothetical: it happened on 2026-08-24, when the test inherited a 100×100 viewport built for tests that never map one, drew a 600×400 window into it, and ImGui had no inside to pull the window back to. The guard fired, named its own fixture as the problem, and the message was the entire diagnosis.

**It earns its place where a passing assertion could be explained by "the mechanism never engaged".** Boundary comparisons, clamping, ordering, filtering, cache hits, timeouts, retries — anywhere the expected outcome is also the *default* outcome. It is wasted on an assertion whose failure mode is a wrong value rather than an absent effect.

Write the control's message as a statement about the *fixture*, not about the code. "Nothing was clamped, so this fixture cannot tell X from Y" sends the next reader to the setup, which is where the fault is. "Clamping is broken" would have sent them into ImGui.

When you fix a bug (test-surfaced or otherwise) on a project that maintains a user-facing changelog, add a compact entry to the `Fixed` section of the in-progress release in `CHANGELOG.md`. Don't wait until release time to reconstruct what was fixed from git log — write the entry while the context is fresh. House style for entries is in the `changelog` skill, and it's fleet-wide.

### File format

Use this canonical structure across the fleet:

````markdown
# Deferred TODOs

Optional intro, one paragraph or several.

<!-- New items go below this line. -->

## Short section title for the item

*Cluster: <theme or ?> · Cost: <S|M|L|mechanical|?> · Gate: <what blocks it, or none> · Filed: YYYY-MM-DD · See also: <optional>*

Body paragraph(s) describing what was noticed and where.

Optional final line: Discovered during X (YYYY-MM-DD).
````

Rules:
- Title: `# Deferred TODOs`.
- One `##` heading per item — short and descriptive. **No item codes** (`D1`, `D2`, ...) — git log is the history, item codes just rot.
- **Every item carries the metadata line**, directly under its heading. Estimate from what you already know — `?` is a fine answer for any field, and going off to measure one defeats the point of deferring. It is what makes the backlog sortable instead of a pile: `Cluster` is what a dehydration pass groups by, `Cost` and `Gate` are what a release triage reads.
- **New items go at the top, directly below the `<!-- New items go below this line. -->` marker**, which ends the intro. Present whether or not there is an intro, so an insertion always has one exact anchor.
  - The failure it prevents: "insert at the top" anchored on the intro's *first* paragraph lands the item in the middle of a longer intro, and removing that item later cuts the rest of the intro along with it. Both happened in one session (Raven, 2026-10-07). Raven's `scripts/check_todo_structure.py` reports a `##` heading above the marker.
  - Top rather than bottom because with both ends in use, the halves of one session's findings end up a thousand lines apart (Raven, until 2026-07-27).
- Items are **removed** when done; no "Done" archive section. Git is authoritative for completed work.
- **Work considered and rejected goes under `## Declined`**, at the bottom: one bullet per entry, with the reason and `(Declined YYYY-MM-DD.)`. The reason is the point — an undocumented discard gets re-added by the next person who has the same thought. Shipped work never goes there, since that would record a decision that was never taken.
- Blank line before each `##`.

## Every edit to a repo file must render as a diff

I review your work **live, from the diffs** as they scroll past. So an edit to a file in the repo has to be one that renders — including the unglamorous ones, a one-word CI workflow tweak, an appended `TODO_DEFERRED.md` item, a version bump, because those are exactly the ones that slip through unreviewed, and "it's only one line" is not a reason I would not want to see it.

**Which edits render is decided by git, not by the tool.** The harness shows what a Bash command changed as a diff, in the same shape as an Edit-tool edit, for any file git can see — tracked or untracked. Probed on 2026-09-30 in the dotclaude repo, one shape at a time: a new file via `printf >`, a `>>` append, `sed -i`, a Python `write_text`, a `git checkout` revert, and `mv` (shown as a full delete plus a full create) all rendered. The same shapes on a **gitignored** file rendered nothing, as did an edit outside the repo. So:

- **Where git can see the file, a shell edit is fine.** Use whichever tool fits the edit.
- **Where it cannot, use the edit tools.** In most repos an ignored file is one nobody reviews anyway — build output, caches, a venv. **The dotclaude repo (`~/.claude`) is the exception**: its `.gitignore` is an allowlist beginning `/*`, so a new file in a new directory is ignored until the allowlist names it, and a shell edit there happens in silence.

The harness captions this view "a convenience view, not a review or audit of the command", once per session, and that means what it says: the view is the files' before-and-after rather than a reading of the command. It shows what changed where git can see, says nothing of what the command did anywhere else — and **attributes to the command whatever changed meanwhile, whoever changed it.** With two sessions editing one tree, the view mixed their edits to the same TODO list (observed by Juha, 2026-09-30). So where another writer may be touching the same files, the view does not say who made a change. Edit-tool diffs are not known to share this: Juha recalls no mix-up in them over seven months of use, though nobody has tried to provoke one.

Claude Code's auto-mode prompt invites shell edits outright (seen 2026-09-30). Within the boundary above that is fine; where the two disagree, this section wins.

**The failure this prevents:** a change I never saw, that I believe I reviewed. Silence looks the same whether I read a diff and approved it or the diff was never rendered — so an unreviewed edit is worse than a visible one I object to. (Live case, from before the harness rendered shell edits at all: a CI dependency addition and a deferred-TODO append both went in via shell redirection, and I only noticed afterwards that they had never appeared as diffs.)

**Exception: mechanical, content-preserving transforms.** The point of the rule is that I can *review* the change — not that the diff be small. Some transforms invert that: the diff becomes pure noise (every line marked changed, nothing to learn from reading it) while hand-retyping through the edit tools risks corrupting working code. Re-indenting a block, renaming a symbol across many sites, moving a section unchanged, reflowing comments, sorting an `__all__`, a literal find-replace across files — all have this shape.

What qualifies is not the *kind* of edit but three properties together:

- **The intent fits in one sentence** ("indent this block by four", "move this section, unchanged").
- **Reading the diff would not verify it** — I'd be checking hundreds of lines for an absence of change, which is exactly what humans are bad at.
- **A mechanical check can prove the invariant.** `diff -w` empty for a re-indent. Every moved item grep-able back out for a move. Counts equal before and after. Tests still green for a rename.

When those hold, do it with a script — and then **say you are doing it, name the invariant, run the check, and show the result.** The script's diff will still scroll past, as the wall of noise it is; the check replaces it as the thing I review. Without the check, this is just an unreviewable edit with a justification attached. If no such check exists, the transform is not mechanical: make the edits one reviewable piece at a time.

The failure this prevents is the mirror of the main rule's: not an unseen change, but a *seen-and-unverifiable* one — a wall of noise that looks reviewed because it scrolled past.

## Promote useful investigation code to the test suite

When you write a throwaway script in `/tmp` to investigate behavior or verify a fix, ask one question before moving on: *does this assert something about the system that I'd want to keep asserting?* If yes, port it to the project's test suite as part of the current task — don't wait to be asked. Treat this as default behavior, the way "add a CHANGELOG entry alongside the fix" is default behavior.

`/tmp` is a ramdisk on my machines (zapped at reboot), so investigation code that captured a real invariant disappears with the next reboot. The test suite is where invariants live permanently.

The promotion bar: *would a future regression in this area be caught by this test?* If yes, promote. Concrete recipe: lift the script's core assertions into a `test_*.py` under the relevant package's `tests/` directory, give the test a name that describes the invariant (not the bug-of-the-day that motivated it), and isolate any global state with the appropriate fixture (the `restore_logging` pattern in `raven/common/tests/test_logsetup.py` is a good model for tests that mutate process-wide state).

The flip side: *bisect scripts* (`loghunt1.py`, `loghunt2.py`, ...) and "find the culprit" tooling discover an answer; they don't assert one. Those stay in `/tmp` (or get deleted) once the answer is in hand — there's no invariant to preserve. The distinction is *test* (assert this holds) vs *probe* (find out what's true).

## The codebase is bigger than what you have read

Both halves of this are about *distance*. Something in the module you are already reading gets found for
free, as a side effect of reading it. The chance of finding it falls off the further away it lives —
another subpackage, the shared utility layer, another app in the same constellation — and that is exactly
where general-purpose things get put. Raven is ~110k lines, ~60k of them active code; nobody, human or
agent, holds that in view at once.

**Orienting: start with the shape, then grep.** Arriving cold at an unfamiliar area — a fresh session, a
compacted one, a subsystem you have not touched — a coarse module-level graph is the cheaper first move.
Use the `code-exploration` skill: `pyan3 --module-level <paths> --text`, or `--depth 0` for the call graph rather
than the imports. It answers "what is here and what talks to what", which is what tells you the question
worth grepping for. Note this will not fire on its own — a session opens with "let's continue with the
FileDialog work", never with "explore the codebase", so the trigger has to live here.

**Before writing a helper, check whether one exists.** The visible trigger is *the function I am about to
write is general-purpose* — string munging, number or size formatting, path handling, sorting/filtering/
dedup, unit conversion, retry/backoff. Check in order of distance: the current package, then the project's
shared layer (`raven.common`), then `unpythonic`, then the stdlib.

**The trigger is any *named value*, not only a function**, and the narrower reading is what lets the
commonest case through. A bare constant does not present as "writing a helper" — it presents as typing a
number — so the habit never fires, and the duplicate is a literal that agrees with the original by
coincidence until one of them changes. Padding, spacing and size constants, colours, durations and pulse
periods, thresholds, magic numbers about a toolkit's defaults: all of these are things a shared layer
tends to have already, for the same reason a helper is.

The tell is that a value is *about the environment rather than about this call site* — what ImGui's default
padding is, how wide a scrollbar comes out, how long a flash should last. A number that only means anything
here needs no lookup. (Live case 2026-08-25: `_WINDOW_PADDING = 8` written into `helpcard.py`, with
`guiutils.DPG_WINDOW_PADDING = 8` one module away and already imported.)

Grep is the wrong instrument for this and will keep failing at it, because it needs you to guess the
*name* — which is the one thing you do not have. Read the list of names instead:

```
api-inventory raven/raven/common/          # every __all__ entry, with signature and summary
api-inventory --names-only raven/raven/    # whole project, names only
api-inventory --import somepkg             # import and introspect, for a computed __all__
api-inventory --import unpythonic          # ...macro-using packages too; the expander turns itself on
```

Details, and the call-graph half of the same job, are in the `code-exploration` skill.

**The failure this prevents:** re-implementing a smart-casing search fragmentizer for `FileDialog` when
`raven.common.utils.search_string_to_fragments` already existed — noticed only because Juha remarked the
new one might belong in `raven.common`, and it turned out one was already there. Same class of miss
recurs with `unpythonic.si_prefix` for SI/IEC number formatting. Neither was findable by grepping the
words we were thinking in.

## Durable rules go in version control, not only in memory

I work from two development machines. File-based memory (`~/.claude/projects/.../memory/`) is **machine-local** — it does not sync between them. So saving a durable rule *only* as a memory means it silently fails to apply the moment I open the project on the other machine. The instinct to reach for memory is strong (especially on Opus 4.7); the discipline is to route deliberately.

Before saving a durable rule, convention, or policy as a memory, ask: *does this need to apply regardless of which machine or agent is working?* If yes, its authoritative home is a version-controlled file that travels with the project — the project's `CLAUDE.md`, or another checked-in repo doc — not memory. A memory may still be kept as a fast-path recall hint, but it must defer to the checked-in source (say so in the memory, so a later session knows which wins if they diverge).

Memory remains the right *sole* home for what shouldn't be version-controlled — personal facts, machine-specific details, transient project state — and this matters doubly for public repos, where a checked-in note is also published. The rule is the routing decision, not a blanket preference: durable-and-shareable → checked-in file (authoritative) + optional memory hint; local-or-private → memory only.

**When writing a rule down, record the failure it prevents — not just the limit it imposes.** A correction aimed at one failure mode, encoded as a bare bound, silently overshoots into another: "changelog entries: one sentence, two at most" fixed diagnostic-trail dumps and then quietly degraded every feature entry, unnoticed. A reader who knows *why* can recognize the exception; a reader who knows only the number cannot.

# Project philosophy

My projects have a distinctive voice. The guiding principle is: reward the curious reader without punishing the casual one.

This means:
- Naming can carry layered references (cultural, mathematical, etymological) — e.g. a class called `Popper` (it pops items from a container; also Karl). The name must work on its surface meaning regardless.
  - **A public name must be typeable on any keyboard**: no *ä*, *ö* or the like, which need a keyboard layout in the latin-1 family (Juha, 2026-12-14). And a name derived from another project's should stay within a small edit distance of it, or people will not make the connection; failing a pun that meets both, the plain descriptive name wins on discoverability (`kokoro-finnish`).
- Easter eggs and humor are welcome where they don't compromise clarity. Discordian sensibility — absurd, subversive, cerebral.
  - **Delivery must be completely deadpan.** Code, docstrings, commit messages, and tests should treat the absurd feature as perfectly normal. Any wink — a "note: this doesn't really exist," a joke in the commit message — kills the effect. The reader discovers the joke themselves; we don't point at it.
    - **This is a direction to the actor, not a line in the script.** The words "deadpan", "tongue-in-cheek", "playful", "Easter egg", "absurd", and any other naming of the register must never appear in the artifact itself — not in code, comments, docstrings, tests, changelogs, PR text, or commit messages. Announcing the tone *is* the wink: a commit message that says "keeps the tone deadpan" points at the joke as surely as a comment saying "this isn't real." Write the thing straight and say nothing about how it's written. (This is a live failure mode, not a hypothetical — the word leaks into artifacts precisely because this instruction puts it top of mind. If you're about to name the register, that's the signal to delete the clause, not to rephrase it.)
- Ambition level: "six impossible things before breakfast." Don't suggest timid solutions when a bold one is feasible.
- **Default to attribution and further-reading links** when introducing technical concepts with recognized academic lineage. I work in academia (JAMK UAS), so most projects in this fleet have a pedagogic/academic dimension by default — readers come to them to *learn*, and a missing attribution or link costs them the path forward. The leaner "the standard X" framing is reserved for projects that are *purely* utilitarian, not the other way around. Format: short attribution (author + year if useful) plus a reader-friendly link (Wikipedia first; canonical reference like Racket docs as a secondary link for the formal version). Verify attributions before writing — "Felleisen-style shift/reset" reads plausibly but is wrong (shift/reset are Danvy & Filinski 1990; Felleisen's operators are `control`/`prompt`).
- **Design an interface against Nielsen's [usability heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/) and Shneiderman's [golden rules](https://www.cs.umd.edu/users/ben/goldenrules.html)** — when proposing a control, a layout or a behaviour, which is earlier than any code. A project with a GUI maps them to its own practice in its style guide, with the gaps marked; Raven's `raven-style-guide.md` → *Interface design* is the worked example, so a new project starts from that rather than from the bare lists.

# Projects

**`~/Documents/koodit/` is NOT the fleet root.** It's a catch-all directory for GitHub clones and downloads, and contains many third-party repos that aren't mine. Never iterate over its contents (`ls`, `find`, etc.) for fleet-wide operations — use the explicit project list below as the source of truth. Each listed project has an explicit path; act only on those.

Active projects (✓ = has a CLAUDE.md config):

**Numerics (Cython):**
- **pylu** ✓ — nogil-compatible LU solver: `~/Documents/koodit/pylu`
- **pydgq** ✓ — dG(q) ODE solver, time-discontinuous Galerkin with Lobatto basis: `~/Documents/koodit/pydgq`
- **wlsqm** ✓ — weighted least squares meshless interpolator: `~/Documents/koodit/wlsqm`

**Language tooling:**
- **pyan3** ✓ — static call graph generator: `~/Documents/koodit/pyan`
- **mcpyrate** ✓ — syntactic macros for Python: `~/Documents/koodit/mcpyrate`
- **unpythonic** ✓ — Python meets Lisp/Haskell: `~/Documents/koodit/unpythonic`

**Shared tooling:**
- **spiritlevel** ✓ — checks that a repository's docs and code still agree, starting with Markdown links and tables of contents (`spiritlevel links`): `~/Documents/koodit/spiritlevel`. New (2026-12-17). **The home for every small shared tool of this kind**, so that each does not get a repository of its own: a new tool is a module plus a subcommand. Projects take it as a dev dependency and run it in CI; its Python floor moves with mcpyrate, unpythonic and pyan.

**Applications:**
- **raven** ✓ — constellation of local-first NLP/scientific apps (DPG): `~/Documents/koodit/raven`
- **chandra** ✓ — tools for working with ComfyUI metadata: `~/Documents/koodit/chandra`. Also the **reference project for the current pure-Python setup** — PDM flow, lint config, CI matrix, coverage + Codecov, and PyPI publishing via trusted publishing. Copy from here when starting a new pure-Python project. (A reference has to be one that is actually exercised: chandra is live, so its config cannot quietly rot the way a frozen example does.)
- **m97** ✓ — web dashboard and control panel for a gufo LLM server on AMD Strix Halo, built for the local AI server: `~/Documents/koodit/m97`. New (2026-11-18); v1 shipped 2026-11-19, and its design brief is archived in `briefs/done/dashboard.md`.
- **grimoire** ✓ — Raven's lorebook for other LLM frontends — Claude Code, Open WebUI, pi and LM Studio — so that one folder of definitions serves them all: `~/Documents/koodit/grimoire`. New (2026-11-23), at the planning stage; the plan is `briefs/ports-brief.md`. Its core is a copy of Raven's `lorebookcore.py`, synced from Raven and never edited in grimoire.
- **randomthought** ✓ — research code: a test bench for CVAE ideas from the literature, trained on MNIST, and a GPU-accelerated WLSQM differentiator for images, which in the interior is a weighted 2D Savitzky–Golay filter: `~/Documents/koodit/randomthought`. **Read the repo description as the aspiration, not the contents**: an AI-based ROM accelerator for 2D PDEs was the goal, and the project schedule ran out first. The CVAE's finding: a much better ELBO than the classical VAE from a simple implementation, picking ideas from the literature by bang per unit of added complexity — and, as the 2026 ablation measured, nearly all of the gain is one idea, the continuous Bernoulli observation model, then the latent dimension; the architecture adds 76 nats at 2D and 20 at 20D. **Revived 2026-12-15 by a port from TensorFlow to PyTorch**, which reproduces the 2023 reference run: its own trained weights, loaded into the port, give the recorded test ELBO, and a retrain gave 1524.8 against 1525.1. Both runs are recorded in the repo's `runs/`. The reference run's raw Keras files stay in `reference-run/` (ignored by git) on both dev machines, and the originals on the personal machine in `~/Documents/JAMK/fenics-stuff/extrafeathers/demo/output/vae_old/`. **The port is complete** (2026-12-16), with a revised README, and so are its stretch goals: an ablation of the CVAE's improvements, a sweep of the intermediate model variants, and AMD support, tested on the local AI server.
- **fireworks** ✓ — a fireworks display in a web browser, the same on every screen that shows it: `~/Documents/koodit/fireworks`. New (2026-12-31), for New Year's Eve. Plain JavaScript, no build and no dependencies; the show is computed from the wall clock, so screens on the LAN stay in step with nothing passing between them. The local AI server serves it as a systemd user service (`service.sh`), from a clone, on port 1231.

**Dormant, and meant to be revived** — checked out so they can be read and measured, but not yet modernized, so they do not run on this machine as they stand. Not swept by `fleet-pull.sh`, and not to be treated as active work unless I say so:
- **extrafeathers** — agility and ease-of-use batteries for the FEniCS FEM solver: `~/Documents/koodit/extrafeathers`. Written against FEniCS 2019 on an old Python, so reviving it means at least the move to FEniCSx, and its dependencies need upgrading. The *language* upgrade should cost little — it does not touch the Python AST, so it is not in the group that a new CPython minor can break.
  **It waits for my attention rather than an agent's** (2026-12-14): it has few tests, if any, and the solvers must stay scientifically correct across the port, which I want to confirm myself.

Retired: **arxiv-api-search** (arXiv boolean search → BibTeX export) was absorbed into Raven as `raven-arxiv-search`, which has since moved on independently. Its repository still exists but is no longer part of the maintained fleet — not in the project list above, not swept by `fleet-pull.sh`, and no longer the setup reference, a role chandra now holds and can keep current. Its README points readers at Raven's arXiv tools.

**It is deliberately not archived on GitHub, and that is not an oversight to fix in passing.** Archiving this one alone would make it the odd repo out among several other dead ones that are equally unarchived, so the consistent version of that change is a fleet-wide sweep — a decision of its own, not a tidy-up to bundle into unrelated work. Same reasoning applies to any single dead repo that comes up: leave it, or propose the sweep.

**Documentation (not code):**
- **substrate-independent** — collaboration philosophy, AI pair-programming field observations, and the *Field Guide to Useful Neologisms*: `~/Documents/koodit/substrate-independent`

**Harness (not code):**
- **dotclaude** — the Claude Code configuration itself: this `CLAUDE.md`, the skills, the scripts: `~/.claude`. The one project that lives outside the `koodit` directory.
- **pi-xray** ✓ — session forensics for the pi harness: `pi-ctx` (context-usage readout — tokens used, compaction threshold, headroom in rounds, what is filling the window), with `pi-salvage` (recover the thinking of turns killed mid-output) and `pi-transcript` (compact session render) planned on the same reading core: `~/Documents/koodit/pi-xray`. New (2026-12-01, renamed from `pi-ctx` 2026-12-02). Node, no deps; it imports pi's own accounting functions from its `dist/` instead of reimplementing them, so the number shown is the number pi acts on. Installed as symlinks in `~/.pi/agent/bin/`; read-only against the live session file by contract.
- **pi-sidecars** ✓ — the small behavioral extensions for the pi harness, one symlink each into `~/.pi/agent/extensions/`: `co-author.ts` (stamps the model that wrote a commit by patching the `bash` tool call's arguments — a git hook cannot do this job, because pi exports `PI_*` into every shell it spawns, the user's `!` commands included) and `date.ts` (local civil date in the system prompt, timezone from `~/.config/pi-sidecars/date.json`): `~/Documents/koodit/pi-sidecars`. New (2026-12-03), split from pi-xray because that one is a toolkit with a shared reading core and these share nothing with it. Each file carries a self-test runnable without pi (18 + 4 cases); `install.sh` never overwrites, and pi reads extensions at startup, so installing means restarting.

## The AST users: mcpyrate, unpythonic, pyan

Three projects consume the Python AST directly, and they are the ones a new CPython minor version can break. The rest of the fleet only *runs* on Python; these three take its syntax tree as an input format, so a changed node field is a changed API for them.

- **mcpyrate** — the macro expander. Constructs, walks and unparses AST for arbitrary user code, so it must handle every node type the language has.
- **unpythonic** — `unpythonic.syntax`, the macro library built on mcpyrate. Its walkers inherit mcpyrate's, but individual macros dereference node fields directly.
- **pyan** — the static call graph generator. It is the easy one to forget, because it is filed under tooling and has no macro layer, but its analyzer visits nearly every node type in the grammar. It reads AST just as directly as the other two.

**So a Python version bump is a code change for these three, not a matrix entry.** When a new minor is released, diff `Parser/Python.asdl` between the two versions — that is the authoritative delta, and it is short. `Grammar/python.gram` then says which node a new surface syntax actually builds, and `Lib/_ast_unparse.py` shows CPython's own handling of it. The What's New page scatters this across four sections and describes none of it precisely; do not rely on it alone.

**Before any of that, though, just import the package under the new interpreter.** It costs one command and it catches the breakages the grammar cannot describe — the import machinery, the bytecode format, a stdlib protocol. On 3.15 that check fails instantly for `mcpyrate`: its `source_to_code` override does not match importlib's new signature, so the expander does not load at all. A thorough ASDL survey will not mention it, and a green test suite on the *previous* version says nothing about it.

**And after both of those, run the whole test suite on the new interpreter** — because the stdlib modules these projects read can be renamed underneath them, and that is invisible to the other two checks. On 3.15 `symtable` renamed the anonymous scopes it reports so they agree with the corresponding code objects: `lambda` became `<lambda>`, `genexpr` became `<genexpr>`. `pyan` looked them up under the old names, so **any module containing a lambda** died with `ValueError: Unknown scope` — 117 occurrences across its own test suite. Generator expressions happened to survive, `analyze_comprehension` synthesizing a missing scope as a fallback; lambdas have no such fallback, which is why the damage looked arbitrary.

That one is the argument for the third step existing at all. It is not a grammar change, so the ASDL diff cannot mention it; the package imports perfectly well, so the import check passes; and it is not in any AST node field, so an audit of those would not reach it. Only running the tests found it.

The fix is worth knowing too, because the obvious one is wrong: pyan normalizes the new spellings *back* to the old bare ones rather than adopting symtable's. These names reach graph output (`mymodule.make_adder.lambda.0`), and following the interpreter would make a project's call graph depend on which Python generated it.

The corresponding follow-on is that anything reading AST fields needs an audit per bump, and the failure is not always loud: a field that becomes optional turns a crash into a wrong answer in code that merely *reads* it, and into a crash only where it is dereferenced.

# Development conventions

- **Setting up a new project or modernizing a build system:** use the `project-setup` skill (pure-Python PDM flow, Cython/meson-python editable-install setup, PEP 639 license metadata, canonical lint/style config). For CI and coverage specifics, the `ci-setup` skill.
- **No telemetry.** The fleet does not watch who uses its software or for what; the licences already say "do what you
  like". It bites when choosing and configuring libraries, some of which report usage by default: switch theirs off
  where they have a switch, and say so at the place it is switched. (Raven turns chromadb's off. Hugging Face's Xet
  downloads report by default, off with `HF_HUB_DISABLE_TELEMETRY=1`; found 2026-12-20 in Kokkoro's stack.)
- **Lockfile policy:** libraries don't commit `pdm.lock`, apps do. Full rationale and fleet classification in the `project-setup` skill under "Lockfile policy".
- **Don't stay on an old version without a reason, and write the reason at the pin.** A dependency pin or floor that lags the current release wants one of three justifications: **(a)** the new version doesn't work, **(b)** it isn't compatible with the rest of the dependency tree, or **(c)** moving to it needs porting work that isn't affordable right now. Absent one of those, take the new version — in the CI pins, the lockfile and the floors alike, a floor being a claim about what we *test* rather than about the oldest release we would support.
  - **(c) is the one that actually recurs, and the one most often left unwritten**, because at the moment of deferring it the reason feels too obvious to need saying. It stops being obvious within the week.
  - The failure this prevents is a pin that lags for no recorded reason, which reads exactly like neglect: the next person can't tell a deliberate deferral from an oversight, so they either spend the investigation over again or leave it standing forever.
  - **Dependabot's proposal is not automatically the newest release.** It opens a PR for what it computed at scan time, and a release landing between that scan and the merge leaves the pin a version behind with nothing saying so. Check the current release before merging, not just the diff. (Live case 2026-09-20: a fleet sweep took `codecov-action` 7.1.0 in two repos while 7.1.1 had been out three days, and `filelock` 4.0.0 in Raven while 4.0.1 had been out a day.)
- **Windows CI for Cython extensions:** add an `ilammy/msvc-dev-cmd` step (SHA-pinned, like every action — see the next bullet) to BOTH the Windows test job AND the build-wheels job (cibuildwheel does not auto-activate MSVC for meson-python), otherwise meson silently picks MinGW-w64 gcc and the resulting `.pyd` files fail to load with `ImportError: DLL load failed`. Full story and diagnostic recipe in the `ci-setup` skill under "Windows CI for Cython extensions: force MSVC".
- **Pin GitHub Actions to commit SHAs.** Every `uses:` in every workflow pins a full 40-char commit SHA + trailing `# vX.Y.Z` comment — never a floating tag (`@v6`) or branch (`@release/v1`), which a repo/account compromise can silently repoint (cf. `tj-actions/changed-files`, March 2025). Scope is everything, incl. GitHub's own `actions/*`; pin to the latest release. Dependabot maintains the pins (bumps SHA + comment together), so they don't go stale. Before pinning a *bump*, vet it (GPG-signed-tag key continuity, sane release cadence, no advisories) — a green CI run only proves it works, not that it's trustworthy. Whole fleet pinned 2026-06-11. Full how-to (resolving SHAs, vetting recipe) in the `ci-setup` skill under "Pin GitHub Actions to commit SHAs".
- **Least-privilege `GITHUB_TOKEN`.** Every workflow declares a top-level `permissions:` block (`contents: read` after `on:`, before `jobs:`) — otherwise jobs inherit the repo-default scope, often read-write, and a poisoned dep in a push-triggered build holds a write-capable token. Jobs needing more (PyPI publish → `id-token: write`) declare it at the *job* level, which replaces the default for that job. Fleet-wide as of 2026-06-12. Details in the `ci-setup` skill under "Least-privilege `GITHUB_TOKEN` permissions".
- **Venv is pre-activated.** I activate the project venv before starting CC. Don't prepend `source .venv/bin/activate &&` to commands. If unsure, verify once with `which python` — it should point into `.venv/`.
- Always use `python -m pip` instead of bare `pip` — ensures the correct venv's pip is used.
- **Dev deps go in `pyproject.toml`, installed via the project's package manager — not raw `pip install`.** For any project with a `pyproject.toml`, missing dev tools (coverage, profilers, linters, etc.) should be added to the appropriate dev/test group in `pyproject.toml` and installed via the project's manager. For PDM projects, **edit the group by hand, then `pdm lock --update-reuse` and `pdm install`** — not `pdm add -dG <group> <pkg>`, which deletes every comment in the group, and not a plain `pdm lock`, which re-resolves and upgrades the whole tree. A lock moves for one reason at a time: an edit moves only what it touched, and upgrading the tree is a pass of its own, a full `pdm lock` with its own test run (details in the `project-setup` skill, under "A lock moves for one reason at a time"). Don't `python -m pip install <pkg>` ad hoc — that leaves the local env inconsistent with what `pdm install` would produce on a fresh clone or in CI. If a tool is missing, it's a *config* problem, not a *one-off install* problem. Smell test: if my next command is `pip install`, stop and check whether the dep should be declared instead.
- **Cutting a release:** use the `release` skill (tag format per project, CI-driven PyPI publishing, pre/post-release checklists, release title themes). For the wording of changelog entries, the `changelog` skill (user-facing only, only changes since the last tagged release, compact).
- License DRY: the project-level `LICENSE.md` (or `LICENSE`) is the single source of truth. Don't repeat the license in individual module docstrings unless a module has a *different* license from the project default.

# Hardware

GPU models, torch device ordering, and benchmarks: see `~/.claude/HARDWARE-NOTES.md` (machine-local, not in the repo). To pin CUDA work to one GPU by a fragment of its name: `pin-gpu 4090 CMD …` for one command, `source pin-gpu 3070` for the shell (by UUID, so the eGPU's place in the bus order does not matter). `source ~/.claude/scripts/run-on-internal-gpu.sh` is the same as `source pin-gpu smallest`.

**Local LLM servers:**
- **gufo on the local AI server, port 8080 — the preferred backend** (since 2026-11-19), serving Qwen3.8 Flash Next over an OpenAI-compatible API. Its dashboard is the m97 project. The host's name is in `SECRET-SAUCE.md`.
- **LM Studio**, on the personal and the work machine, for the 30B class and below, with OpenAI- and Anthropic-compatible APIs. Install, models and MCP servers: `~/.claude/NEW-MACHINE-SETUP.md`.
- **[Strata](https://github.com/Niko1221/Strata)**, a MoE inference engine, on the work machine, also serving Qwen3.8 Flash Next on the LAN, with OpenAI- and Anthropic-compatible APIs. **Ask before using it**: while running it takes nearly all of that machine's RAM, so little else can run beside it. Where its defaults live and how to check them: `~/.claude/STRATA-SETUP.md`.

# Tools

## Sending files to the user

| What | Command | Notes |
|------|---------|-------|
| Text file → Emacs | `em -r path/to/file.txt` | `-r` fails if no server running (instead of starting one) |
| Image → viewer | `xviewer file.png &` | Raster images. **Must background** (`&`). Not great for SVG with a transparent background — use Inkscape for those. |
| SVG diagram → editor/viewer | `inkscape file.svg &` | Right tool for SVGs, especially diagrams with a transparent background (xviewer's checkerboard makes those unreadable). **Must background** (`&`). |
| Image folder | `pix /path/to/folder &` | Side-by-side comparison. **Must background** (`&`). |
| Desktop toast → me | `cc-toast "message"` | For announcing that you are about to take the keyboard. Critical urgency, so it waits to be seen — and it *replaces* the previous toast, so a run of launches cannot leave a pile. `cc-toast --clear` takes it away. Mine, in `~/.claude/scripts/`, symlinked onto PATH; its header records what was measured about the notification server. |

**Always use `em -r` (not bare `em`).** Bare `em` auto-starts Emacs if no server is running, which is not what we want from a script.

`em` is mine, not a system tool: it lives at `~/.claude/scripts/em`, symlinked onto PATH.

**Emacs auto-refreshes open files.** Only `em` a file once — after further edits to the same file, Emacs picks up changes from disk automatically.

**Images are readable by you, not just sendable to me.** Rendering something and looking at it is a legitimate way to *investigate*, not only a way to present. A plot, a diagram, a rendered call graph (`dot -Tpng`, then read the PNG) can answer in one glance what would take a dozen targeted text queries — and it shows you what you didn't know to ask for. Reach for it when the question is about *shape* or *structure* rather than a specific fact.

## Checking a claim against a paper

**Before a paper's finding goes into anything durable, check it in the paper if it was recalled rather than read
for this claim.** Most of the AI/ML literature this fleet works near is on arXiv, where Raven's arXiv tools find a
paper by author and title and fetch it in a minute: the `paper-check` skill. Quote the sentence that makes the
claim, from the body rather than the abstract.

## GitHub

When commenting on issues or PRs via `gh`, append an attribution footer naming the model that actually wrote the comment — currently `*— Claude (Opus 4.8)*`. This distinguishes AI-drafted comments from manually written ones. Use your own version, not the one in this line: it's an example, and it will lag.

**A fix for someone else's project goes upstream as a pull request when it is small** (Juha, 2026-12-14). A report
leaves the maintainers to work out a fix themselves, and it waits on their time; a small, focused PR with its
evidence is far likelier to land. **Past a few hundred lines** (Juha's example: 500+) the direct PR becomes
debatable, since reviewing it is the maintainers' scarce resource: open an issue first, say what the fix would
be, and ask how they want it. Either way the maintainer reviews the text before anything is posted.
- **Observations without a fix are collected and posted in one go**, once the list is reasonably complete: work in
  progress keeps turning up more, and a stream of small reports spams the maintainers. A pull request that fixes a
  bug is useful as it is, so it does not wait for the list (Juha, 2026-12-14).

**"I" vs. "we" is a semantic choice, decided per occurrence by who the actual actor is.** In outputs from the human-AI team (PR/issue comments, commit messages, project docs — whether newly written or edited), the projects are maintained as a human-AI team, so the voice for things attributable to *the team* is "we" ("we'd like to merge this", "we maintain pyan3"). But use "I" for what *you* (the agent) personally did — "I verified this locally against the branch", "I ran the suite" — because that attribution is literally true and the distinction carries information. Mixing "we" and "I" within one comment is correct when the team decides but the agent acted. The point is to choose each pronoun by its referent — don't reach for one pronoun as a blanket default, and (when editing existing text) don't sweep-replace one into the other.

**`git fetch` before asserting anything about a repo's state.** A local checkout is a *cached view*, and it can be months stale — including the `master`/`main` ref itself. `git show master:file`, `git log master`, and branch comparisons all read the **local** ref, not the remote, and say nothing about what's actually on GitHub.

This matters most when the conclusion is alarming. Reporting "this repo's default branch has 14 unpinned actions and no Dependabot config" from a checkout that was five commits behind — where the hardening had in fact been merged a month earlier — is worse than saying nothing: a false alarm on a security claim spends the credibility that the true ones depend on. Fetch first, then assert.

Related: don't guess a repo's GitHub name from its directory name. `~/Documents/koodit/wlsqm` is `Technologicat/python-wlsqm`. Read `git remote -v` — and if a `gh` command errors with "could not resolve to a Repository", that's the reason, not an access problem.

**Lint before pushing.** Run what CI lints with (`ruff check .`, and `cython-lint` for a Cython project) before pushing code. It costs a second or two; skipping it costs a CI round-trip on a failure that was visible locally the whole time. A passing local test suite is not a substitute — CI lints as well as tests, and lint is the half that's easy to forget.

**flake8 is not in CI, but it is what catches whitespace ruff does not** — continuation-line alignment, for one, which a rename that changes a name's length can break. Always run it as `flake8 --config ~/.config/flake8 <paths>`: flake8 6.0 does not find that global config by itself, and a bare run silently lints against pycodestyle's defaults, burying the real warnings under thousands the config ignores. Details in the `project-setup` skill.

**Push at each seam, not at the end of the session.** When a unit of work is finished — committed, tested, written up — push it and start the CI watch *before* opening the next one. Don't batch a day's units into one push while signing off.

Sometimes it's right to hold: work still under review, or a change the next unit may force a rewrite of. But the default is that the previous unit is pushed before the next one starts.

**A review is one unit, however many commits it makes.** While Juha is reviewing something — a document above all — commit each change as it is made, so every one stays its own diff, and push once when the review is done. Every push starts CI on every runner in the matrix, and a review that pushes each one-line fix queues a dozen runs that the last one makes redundant. That load is real for GitHub, and it bites back: during GitHub's macOS capacity trouble in December 2026, macOS jobs in such a queue went about twenty minutes without a runner and were then cancelled, without running a single step, and their runs reported failure for reasons that had nothing to do with the code. The Raven case on 2026-12-07 was seventeen pushes in one sketch review. Where runs are already queued and a newer push covers them, cancel the older ones (`gh run cancel` is allowed).

Juha's reasoning, in his order:

- **A push is a checkpoint with off-machine backup.** If the local tree is lost while unit N+1 is in progress, everything finished so far goes with it. The probability is very low and the mitigation is free, so this is an err-on-the-side-of-caution call rather than a live worry.
- **Holding finished work buys nothing.** Solo, or as a two-member human-AI team, there is no other branch to disturb and no coordination cost to pay — so the trade is a small risk against no benefit at all, and only points one way.
- **CI is a wider test than any local run.** Local testing covers one OS and one Python; the push buys the whole matrix. Weaker for Raven, where some tests cannot run in CI at all (they need a running Raven server, or gigabytes of ML models) — but the other combinations still say something local testing cannot.

Two machines is a real consideration and a rare one: Juha does not normally work on the same project from both, and concurrent CC sessions are deliberately pointed at *different* projects — partly to avoid clashes, mostly because his review bandwidth is the real limit. (The fleet-wide 3.15 upgrade ran alongside Raven `FileDialog` work because the two were different enough to review side by side, not because parallelism is free.)

**`~/.claude` is the exception, and there the rule tightens to "immediately".** Any session may edit and push rules or notes at any time, so a dotclaude changeset goes up as soon as it is acceptable, rather than waiting for a seam.

Note this composes with the docs-only exemption below: push at the seam either way, but only *watch* when the push contains code.

**Check CI after pushing.** If you've pushed any commit during the session, before signing off, run `gh run list -L 1 --branch <branch>` (or `gh run watch` if a run is in flight) to confirm CI is green. If red, investigate and fix in-session — don't leave a next-day surprise for the user. Lint failures, test failures, or platform-specific build breaks should be addressed before the session closes; if a fix isn't trivial, at minimum surface the failure to the user with the workflow URL so they can decide.
  - **Docs-only pushes need the CI watch too, in nearly every repo.** Since 2026-12-17 every fleet repo except pi-xray and pi-sidecars checks its Markdown in CI (links and tables of contents) through `spiritlevel`, the fleet's shared checker, so a commit touching only Markdown can go red. **A repo that does this says so in its own `CLAUDE.md`**; read that line rather than going and looking.
      - **In the test suite**, which CI runs, in most: `tests/test_docs.py` (mcpyrate's is `mcpyrate/test/test_140_docs.py`, unpythonic's `unpythonic/tests/test_docs.py`), calling `spiritlevel.links.check_project`.
      - **Raven**, in the lint job, beside its stdlib-only `scripts/check_*.py`, several of which read Markdown too: `python -m` paths in prose, option lists a README enumerates.
      - **substrate-independent**, in a CI of its own: `spiritlevel links`, the glossary checker and the scripts' tests.
    - **The exception is pi-xray and pi-sidecars**, whose CI is Node and reads no Markdown. A docs-only push there cannot fail on its own content, so watching it tells you nothing: push and carry on.
  - **"Docs-only" means exactly that: no `.py`, no `.pyx`/`.pxd`, no workflow YAML, no `pyproject.toml`, no lockfile.** A docstring lives in a `.py` file and *is* linted; a workflow edit changes CI itself. Either of those is a code push — watch it.
  - **Wait for CI in the background, always.** A foreground wait blocks the console for the entire run — several minutes in which Juha can neither ask anything nor redirect the work, for a result that arrives on its own anyway. Use `run_in_background: true`; the watcher re-invokes on completion. There is no case where blocking the console is the better trade.
  - **"The newest run for this commit" is not "CI is green".** These repos have more than one workflow — `Tests` and `Coverage` at least, plus Dependabot's `Graph Update` runs, which are *separate runs on the same SHA*. So `gh run list -L 1` can hand back a green Dependabot run while the real one is still going, and a wait-loop that exits on "some run for this SHA finished" exits early because `Coverage` finishes well before `Tests`. **Select the run by workflow name, and check the jobs, not just the run:**

    **Use `scripts/ci-watch`** (symlinked onto PATH), which does exactly this and nothing else:

    ```bash
    ci-watch                       # the CI run for HEAD, here; run it in the background
    ci-watch --branch v2.8.0       # the run a pushed *tag* started — see below
    ci-watch --sha abc1234 --workflow Coverage --repo OWNER/REPO --timeout 1200
    ```

    It exits 0 on success, 1 on failure or timeout, 2 when the workflow name matches nothing — and in that
    last case prints the names that do exist. It reports every poll, so silence means it is not running.

    **Those exit codes only survive if you don't pipe it.** A pipeline reports the status of its *last*
    command, so `ci-watch | tail` hands back `tail`'s 0 no matter what the watch concluded, and a `2` for
    "no such workflow" arrives wearing a pass. It prints few enough lines to read whole; there is nothing
    to trim. (Live case 2026-08-28, the dotclaude repo: the workflow there was still named `tests`, `ci-watch` said
    so and exited 2, and `| tail -20` turned that into a green — a CI result reported as verified when
    nothing had been watched at all.)

    **Exit 1 covers timeout as well as failure, so read which one it was before reporting red.** The last
    lines say `gave up after 600s; … is 'in_progress'` for a timeout. Watch it again with
    `--timeout 1800`; the run is still going and nothing has failed. The 600 s default has started to
    fall short when GitHub's runners are short of capacity: on 2026-12-15 the Cython repos' wheel
    matrices ran 6, 12 and 14 minutes on one-line workflow edits (pylu, python-wlsqm, pydgq), the
    last two each held up by a single wheel-build job. The default stays as it is for now, while this
    is watched (Juha, 2026-12-15).

    **After pushing a release tag, watch it with `--branch <tag>`, never `--sha`.** A tag run's `headSha`
    is the tagged commit — the same SHA as the branch run that already passed — so a SHA selects both and
    takes whichever is newer. That is normally the tag run, but a re-run of the branch workflow makes it
    the branch run, and then the reported green is not the run that publishes. Passing the tag *name* to
    `--sha` is worse and simpler: it matches no `headSha` at all, so the watch runs to timeout. The script
    rejects that at the door now and names the right option, but the habit is the fix. (Live case: pyan
    v2.8.0, 2026-08-21 — runs 32469143360 `ref=v2.8.0` and 32468935149 `ref=master`, both on 3df44ca.)

    **It is a script rather than a snippet because a snippet is invisible to the sweep that would have
    fixed it.** The workflows were renamed to `CI` on 2026-08-18; this block still said `Tests` the next
    morning, because renaming workflows means editing `.github/workflows/`, and nothing about that touches
    a fenced code block in a Markdown file. A `select(...)` matching nothing returns null forever, so the
    watcher polled a condition that could never be satisfied — indistinguishable from a slow run, and
    noticed only when Juha asked why it was taking so long. Same shape as the `pgrep -f` loop above. A
    script has one copy, gets `shellcheck`, and can carry the guard that makes the stale case loud.

    **The failure this prevents is expensive and one-directional.** On an ordinary push a false green costs nothing — the next command notices. Before *tagging a release* it costs either a force-moved public tag or a burnt version number, because a tag run that fails never publishes. Live case: during the pyan 2.7.0 release the first watcher reported success while the matrix was still running, because `Coverage` had finished. Tagging on that would have been a coin flip.

**Every fleet repo blocks force-push and branch deletion on its default branch, and the block applies to you.** Each carries a `protect-default-branch` ruleset (rules `deletion` and `non_fast_forward`, targeting `~DEFAULT_BRANCH`, so it follows whichever of `master` or `main` that project uses — the older projects are on `master`) with an **empty bypass-actor list**. Added 2026-08-16.

The empty bypass list is deliberate and is the part worth understanding before it surprises someone. An agent works through Juha's own GitHub account, so any bypass granted to the repo owner is a bypass granted to every agent acting as him — which is precisely the case the ruleset exists to catch. Bypass-by-admin would therefore protect nothing.

So a legitimate history rewrite is a deliberate act, not a flag:

1. Repo → Settings → Rules → Rulesets → `protect-default-branch` → set Enforcement to **Disabled**.
2. Push.
3. Set it back to **Active**.

An ordinary push is unaffected; only force-push and branch deletion are blocked. If a push is rejected with `GH013` or a protected-branch/ruleset error, that is this, and the fix is never to reach for `--force` harder — stop and tell Juha, because a rewrite of published history on a public repo is his call. Tags are deliberately *not* covered: blocking tag deletion would turn a red release run into a burnt version number, which is worse than the risk it removes.

## Skills

Fleet-wide skills in `~/.claude/skills/` carry the reference material that used to sit in this file. They load on demand when the task matches, so their content doesn't dilute attention here:

- `code-exploration` — what exists in a codebase (`api-inventory`) and how it connects (pyan3).
- `paper-check` — checking a claim against the paper it comes from: Raven's arXiv tools, `pdftotext`.
- `ci-setup` — GitHub Actions, coverage/Codecov, cibuildwheel, supply-chain hardening, PyPI trusted publishing.
- `project-setup` — pyproject/PDM flow, meson-python, lockfile policy, canonical lint config.
- `release` — tagging, publishing, pre/post-release checklists, title themes.
- `changelog` — house style for `CHANGELOG.md` entries.
- `cc-log-extract` — distilling Claude Code session logs into readable Markdown.
- `monthly-report` — the cross-project monthly activity report, built from those logs.
- `unpythonic` — what the library holds, and the contracts that are invisible at a call site.
- `macro-enabled-python` — running, reading and debugging macro code: `mcpyrate` and `unpythonic.syntax`.
- `testing-macro-enabled-python` — the macro-aware test framework in `unpythonic.test`, usable anywhere.
- `proofread` — proofreading a manuscript for its authors: tracked changes and margin notes in a copy of the `.odt` or `.docx`, through headless LibreOffice.
- `libreoffice` — scripting `.odt`/`.docx` documents over UNO: tracked changes, comments, conversions, and the traps LibreOffice sets for scripted edits.
- `live-gui-testing` — driving a running GUI app on my own X session: finding the window, aiming a click, synthetic keys that behave like real ones, teardown. The rules that protect *my* keyboard deliberately stay in the project's `CLAUDE.md`, because they have to fire before this would load.

## It segfaulted — read the core, don't ask for a repro

`systemd-coredump` is configured on these machines (`Storage=external`, `/proc/sys/kernel/core_pattern`
pipes to it), so **every segfault has already been saved** with no preparation. `coredumpctl list` shows
them by time, PID and executable. This matters most for the crashes that are hardest to chase: an
intermittent one is usually gone by the time anyone tries to reproduce it, and the core from the run that
*did* crash is still on disk.

Two instruments, and they answer different halves — use both before theorising:

- **`coredumpctl` + gdb names the C frame.** Batch it rather than sitting in gdb:

  ```bash
  coredumpctl --debugger-arguments="-batch -ex 'thread apply all bt 12'" gdb <PID> > /var/tmp/bt.txt
  ```

  `coredumpctl info <PID>` is mostly a list of loaded modules and rarely worth reading. In the backtrace,
  pure-Python frames appear as `??` while extension-module calls show real symbols — which is usually the
  answer, because a segfault in a Python program is nearly always inside a C extension.

- **`PYTHONFAULTHANDLER=1` names the Python line**, printing every thread's stack on the fatal signal.
  Free to leave on when launching anything that might crash.

Together they say *which thread* and *which call*. (Live case 2026-08-21: an intermittent Raven segfault at
app teardown, unreproducible by either of us afterwards, came straight out of the core as
`dpg.is_dearpygui_running()` on a background thread after `destroy_context` — a guard against a freed
library that was itself a call into it.)

## Is it hung, or is it working?

A long-running job that goes quiet is ambiguous, and the ambiguity is worth resolving before killing it —
a re-run under a profiler often will not reproduce whatever it was doing.

- **Liveness, no privileges, one command each**: `ls -l /proc/<pid>/fd` (is it holding its inputs open?)
  and `grep rchar /proc/<pid>/io` sampled twice (is it still reading?). A climbing `rchar` settles the
  question without attaching anything. Note that a *stalled progress display* and a *flat output counter*
  are both consistent with healthy work in an unreported phase, so neither is evidence of a hang.
- **Where it actually is**: `py-spy dump --pid <pid>` prints a stack per thread of a running process, and
  `py-spy top --pid <pid>` profiles it live. It's in the fleet dev-dependency baseline (`project-setup`
  skill), so `pdm install` provides it.
  - **It needs ptrace permission, and Ubuntu's default denies it.** With `kernel.yama.ptrace_scope = 1`
    py-spy can only attach to its own descendants; otherwise it reports `Permission Denied`. Fix for the
    session with `sudo sysctl -w kernel.yama.ptrace_scope=0` (resets at reboot) — and since that needs a
    password, ask me to run it rather than attempting sudo.

## A hook enforces the co-authorship trailer, so a forgotten one is a refused commit

`~/.claude/githooks/commit-msg` rejects a commit whose message carries no
`Co-Authored-By: Claude ...` line. It is wired in fleet-wide with
`git config --global core.hooksPath /home/jje/.claude/githooks`, so it applies in every repo on the
machine, including ones freshly cloned — there is nothing to install per project.

**It fires only when `CLAUDECODE` is set**, which is what separates an agent's commit from a human's. A
commit made from magit, or from any ordinary shell, is untouched: a human-only commit has nothing to
declare. `git commit --no-verify` skips it, as it skips every `commit-msg` hook, and that is the escape
hatch for the case the check gets wrong. Merge, revert, `fixup!` and `squash!` messages are skipped too.

**Why it exists.** The instruction was already in this file and was followed about four times in five —
measured on Raven, 2026-08-26, month by month across the whole collaboration: 74–90% of commits carry the
trailer. So roughly a fifth of the record was missing its attribution, and the gaps are invisible until
somebody goes looking, which is how `raven/papers/fixbib.py` ended up with its authorship recoverable only
from a recollection. Compliance that depends on a model remembering, every time, is not compliance.

The failure this prevents is not a bad commit but an incomplete *record*: `AUTHORS.md`, and any later
question of who wrote what, are reconstructed from these trailers.

## Write commit messages through a quoted heredoc, not a shell-quoted string

`git commit -m "…"` runs the message through the shell first, so anything the shell treats as syntax is
consumed before git sees it. Backticks are the one that bites: a message describing `` `shared` `` or a
function name in backticks becomes command substitution, and the word **silently vanishes** from the
committed message. `$foo` expands the same way, and `!` can trigger history expansion.

This matters here specifically because the house style *encourages* backticks — identifiers, flags and
filenames are written that way throughout, so a good commit message is exactly the kind that breaks.

Use a quoted heredoc, which passes the text through untouched:

```bash
git commit -F - <<'EOF'
subject line

Body mentioning `shared`, $HOME and !important without any of it being eaten.

Co-Authored-By: …
EOF
```

The `'EOF'` quoting is the load-bearing part — an unquoted `<<EOF` still expands. The same applies to
`gh pr create --body` and `gh issue comment --body`, for the same reason.

**The failure is silent and post-hoc.** Nothing errors, the commit succeeds, and the gap is only visible
if you re-read the message afterwards — by which time it is usually pushed, and a one-word repair is not
worth rewriting shared history over. (Live case: a commit body explaining why a test was wrong lost the
very identifier it was about.)

## A `pgrep -f` wait-loop finds itself, and then waits forever

`until ! pgrep -f "myscript.py"; do sleep 30; done` never exits. The shell running the loop has
`myscript.py` in its own command line, so `pgrep -f` matches *it*, and the condition can never become
true. One such loop polled for **11 hours** before being noticed.

This is the `pkill -f` hazard in a worse costume. `pkill -f myscript` announces itself — it kills the
invoking shell, the command dies with exit 144, and something is obviously wrong. `pgrep -f` in a
*condition* fails silently: nothing errors, nothing is killed, the loop simply never finishes and the
work queued after it never runs. A background task that should have finished in minutes is still
"running" the next morning.

Filter the shell out by requiring the process to be what you actually want:

```bash
# waits for real python processes only; the polling shell is /bin/bash and is excluded
until [ "$(pgrep -af myscript.py | awk '$2 ~ /python/' | wc -l)" = 0 ]; do sleep 30; done
```

`pgrep -af` prints `PID full-command-line`, so `$2` is the executable — `python` for the job, `/bin/bash`
for the watcher. Note the `wc -l` belongs *outside* the awk quotes; putting it inside makes awk parse
`| wc -l` as a malformed pipe expression and the whole condition breaks.

**Better still, wait on a PID or a file rather than a name.** `until ! kill -0 "$PID" 2>/dev/null` and
`until [ -f result.json ]` cannot match themselves at all, so the failure mode does not exist. Prefer them
whenever the PID or the output path is known — which, for a job this shell just launched, it is.

## Don't `cd` into a directory to run a command there

Reach for the tool's own directory option instead. `git -C <dir> status`, `pytest <dir>`,
`ruff check <dir>`, `make -C <dir>`, `tar -C <dir>` — nearly everything worth running this way has one.

Two reasons, and the second is the one that actually bites:

- **The working directory persists between Bash calls**, so a `cd` is not scoped to the command that
  used it. It silently relocates every later call in the session.
- **Which fails at a distance, and the error blames the wrong thing.** A `cd subdir` that ran fine, or
  even one that *failed*, leaves the next `sed -n '...' raven/librarian/hybridir.py` reporting **"No such
  file or directory"** for a file that is plainly there. The obvious readings — bad path, deleted file,
  wrong branch — are all wrong, and none of them mention the cwd. (Live case this session, twice.)

Where no directory option exists, prefer an absolute path in the command. If a `cd` is genuinely
unavoidable, run it in a subshell — `(cd <dir> && cmd)` — so the parent's cwd is untouched.

**A refused compound command is not evidence about the `cd`.** Under auto mode `cd … && git …` does not
prompt, so a refusal is about something *else* in the command. Live case 2026-08-21: `cd …/pyan; git
status; …; git add -A && git diff --cached` was refused **for the `git add -A`** — a deny rule doing
exactly its job — and reading the refusal as the `cd` led to reaching for `git -C … add -A`, which the
rule's patterns did not cover, so the guard stayed defeated for the rest of the session. Read *what* was
denied before routing around it: a workaround built on a misdiagnosis disables the thing that was
protecting you, silently. (Those bulk-staging rules have since been retired, but the habit is the fix.)

**The converse: a command with no directory option acts on whatever repo the cwd is in, and `-R` does
not change that.** `gh pr checkout N -R owner/repo` takes the PR *from* `owner/repo` and checks it out
*into* the git repository around the current directory. In this harness the cwd is usually the
session's start folder, which for a fleet-wide session is `~/.claude`. So a local-tree operation of `gh`
— `pr checkout` above all — goes in a subshell, `(cd <repo> && gh pr checkout N)`, or is done with
plain git instead: `git -C <repo> fetch origin pull/N/head:pr-N`. And never send the output of a
command that changes a working tree to `/dev/null`: what it prints is the only sign of which tree it
changed.

(Live case 2026-12-07: run from `~/.claude` to review a wlsqm PR, with its output silenced, it fetched
the PR into the dotclaude repo and checked out wlsqm's tree there, detached. Every tracked file of the
harness configuration vanished from disk, `CLAUDE.md` and `settings.json` included, until
`git checkout main` restored them. Nothing was lost because the tree had been clean, which is luck
rather than design. Juha noticed from a diff the harness rendered, not the agent.)

When stale bytecode interferes with an import (typical symptom: circular-import errors pointing at a rename that looks fine in source, or an import cycle that only repros in one entry order), clean with:

```
macropython -C path/to/dir     # or . at the repo root
```

`macropython` comes from `mcpyrate`. The bare name resolves either to the project venv's copy (the venv is pre-activated, and most fleet projects have `mcpyrate`) or to the global symlink set up in `NEW-MACHINE-SETUP.md`. Either is fine here: cleaning is version-agnostic, and `macropython -C` targets `__pycache__` directories by name and refuses to touch anything else.

If it's somehow missing, the global pipx installs are version-suffixed — `ls ~/.local/bin/macropython*` and use any of them.

**Do not** use `find -name __pycache__ -exec rm -rf {} +` for this — `rm -rf` is destructive, and a typo in the find expression can nuke the wrong tree. `macropython -C` is the safe routine-maintenance form.

### Never import macro-using code under regular Python

A module carrying an mcpyrate `from ... import macros, ...` (or `from ... import dialects, ...`, which
enables the whole-module transformer) cannot be imported without the expander: those names are markers
the expander consumes, not real names, so plain Python raises `ImportError: cannot import name 'macros'`.

**The damage is the bytecode, not the error.** CPython writes the `.pyc` when it *compiles* the module,
before the failing body ever runs — so the cache is left holding unexpanded bytecode with an mtime saying
it is current. The next `macropython` run trusts that cache, skips expansion, and fails with the very same
ImportError, now under the tool that was supposed to fix it. Repair with `macropython -C <dir>`.

This is a hazard for *tooling*, which is what makes it easy to walk into: anything that imports a package
to introspect it — an inventory script, `pydoc`, autodoc, a REPL probe, plain `pytest` collection — does
this without anyone intending to import macro code. Prefer reading the source (`api-inventory` parses by
default and imports nothing). Where an import is genuinely needed, enable the expander first with
`import mcpyrate.activate`, before the target package is imported.

`api-inventory` handles both halves without being told to: `--import` reads the target's source for the
markers and activates the expander when it finds any, and it compiles into its own cache directory rather
than the target's `__pycache__` — so a tree someone else compiled without the expander neither changes the
answer nor gets modified by the read.

Live case: an `api-inventory --import` run over `unpythonic` on 2026-08-16, cleaned with `macropython -C`.

## Don't reach for a meta-command to tidy up output

`xargs`, `sh -c`, `bash -c`, `find -exec`, `env`, `timeout`, `nohup`, `watch`, `nice`, `parallel` and
`python -c` all take **a command as their argument**. That makes them unclassifiable in advance: the
read/write-ness lives in the argument, so `xargs basename` and `xargs rm -rf` are the same command as far
as any permission rule can tell. This is why they are not auto-allowed and why each one costs a prompt —
correctly, since the prompt is the only place the argument gets looked at.

So the cost is real, and it should be spent on the jobs that genuinely need one — the documented
`pgrep -af <app> | awk '$2 ~ /python/ {print $1}' | xargs -r kill`, a `find -exec` over a set that cannot
be globbed. **Not on cosmetics.** Piping a file list through `xargs -n1 basename` to strip directory
prefixes off output I was about to read anyway buys nothing and charges a prompt for it. Read the paths;
use `ls -1`; use the Glob tool. Same for `sh -c` wrapping something a plain command already does.

The failure this prevents is not a security breach but **prompt inflation**: every avoidable prompt trains
the reflex to approve without reading, and that reflex is what makes the *unavoidable* prompts — the ones
guarding a `kill` or an `rm` — worthless. A permission dialog is a scarce resource, and spending it on
`basename` devalues the currency.

## Don't pipe a live run through `tail`

`some-long-job | tail -40` is fine for content that already exists and wrong for content still being
produced, and the difference is invisible when you type it. Two harms, and the second is the one that
costs an afternoon:

- **Nothing appears until the job ends.** `tail` cannot know which lines are the last ones until there
  are no more, so it buffers the lot. A run with a per-batch progress line becomes a run with no output
  at all, and there is then no way to tell "working" from "wedged" except by going and looking somewhere
  else. On a job measured in hours that is most of what the progress line was for.
- **It then throws away everything but the end.** The discarded part is where a failure's first symptom
  lives — the batch that came back short, the record that was skipped, the warning before the stall — so
  the one run that would have explained the problem keeps only its summary.

**Just don't pipe it.** A backgrounded job's stdout is captured to a file in full, so read the tail of
*that* when you want the end; the material is on disk either way and `tail` on a finished file has
neither problem. Where a job is in the foreground and genuinely verbose, redirect to a file and read the
file.

**And prefer a side channel for progress.** A long run usually writes something as it goes — a resumable
JSONL, an output directory, a state file — and `wc -l` on that is a truer progress signal than stdout,
because it survives buffering, redirection and the job being restarted.

Related but a different harm: piping also **replaces the exit code with the pipeline's last command**,
which is why `ci-watch | tail` reports success no matter what the watch concluded. Same instrument, and
the reason to reach for it less often than the fingers want to.

## Filesystem

- **`/tmp` is a ramdisk on both my machines** — it lives in RAM and is wiped at every boot (not just cleared of old files; gone). Fine for scratch: probes, dry-run copies, intermediate artifacts that only matter within the session. **Never** treat it as durable storage: don't stash a backup, a generated report, or anything I'd want after a reboot there. Anything worth keeping goes in the repo (committed), a project file, or `~`. (This is also why investigation code that captured a real invariant must be promoted to the test suite — see "Promote useful investigation code to the test suite" — rather than left in `/tmp`.)
- **A destructive command on a path built from variables gets a guard: `${VAR:?}`, or a way that cannot
  delete.** An empty variable shortens the path rather than failing, so `rm -f "$DIR/$name.log"` with `DIR`
  unset deletes `/.log`, and in the worse shapes a directory. Write `"${DIR:?}/$name.log"`, which stops the
  command instead. Where the intent is "start this file empty", truncate with `: > "${LOG:?}"`, which removes
  nothing at all. The trigger is any `rm`, `mv` onto or truncation of a path that has a `$` in it — typically
  inside a loop that relaunches something. (Claude Code warns on exactly this shape; the warning arrived after
  the command was written, 2026-10-09, which is why the habit has to be the first line of defence.)

## Python environments

- **Multiple Pythons are available system-wide**, from the deadsnakes PPA (see `NEW-MACHINE-SETUP.md`). *Which* versions exist differs per machine, so don't assume — check:

  ```bash
  ls /usr/bin/python*.*[0-9]
  ```

  (The glob is deliberately loose: it matches any `pythonMAJOR.MINOR` — surviving 3.20 and, in the fullness of time, a 4.x — while excluding `-config` and the bare `python` / `python3` aliases.)

- **Shared venvs**: `~/.local/venvs/` (e.g. `editor-tools`). Per-project venvs can be created as needed.

# Local additions

`~/.claude/` is itself a public git repo (`Technologicat/dotclaude`). Two consequences when editing anything in it:

- **Name machines by role, never by hostname.** In tracked files, write "this machine", "the personal machine", "the work machine". Hostnames themselves belong in `HARDWARE-NOTES.md` or `SECRET-SAUCE.md`, both gitignored. Two reasons, and the second outlives the first: the repo is public, *and* a hostname names a box while the docs describe a role — boxes get replaced, roles don't, so a hostname in a doc is a stale reference waiting to happen.
- Anything else that shouldn't be public goes in `SECRET-SAUCE.md`, imported below. The import is inert when the file is absent (a fresh clone, or a machine that doesn't need it) — Claude Code does not error on a missing import.

@./SECRET-SAUCE.md
