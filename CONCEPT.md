# Emberkeep — Concept Doc

*Named **Emberkeep** by Allysa 2026-07-10 ("Lets do emberkeep") — picked from
the shortlist below; directory renamed from `projects/selfworth/` the same day.
Home channel: **#emberkeep-project**. Started 2026-07-10 from her decision in
#ideas-and-brainstorming: "Lets combine 1, 2, and 3 into one project... I also
want to add a lessons learned to reframe failures."*

## The pitch

An **evidence locker for your own worth**. Most self-esteem apps *tell* you
you're worthy (affirmations) and your brain rejects it, because there's no
evidence. This app builds the case instead — in your own words, over time.
Five surfaces, one archive:

1. **Receipts** — the evidence locker. Log wins, hard things you did,
   compliments people gave you, moments you were proud. On a low day you open
   it and it hands back proof: "here are 40 times you were enough." All your
   own words, zero platitudes.
2. **Small Wins** — the daily practice. One thing you did today, however
   small. Streaks, and a year-in-review of everything you pulled off. Reframes
   worth as accumulation, not a verdict.
3. **Kind Voice** — the critic reframe. Write the mean thing your inner critic
   said, then answer it the way you'd answer a friend who said it about
   themselves. Practicing self-compassion builds the muscle; the log shows the
   muscle growing.
4. **Lessons Learned** — the failure reframe (**Allysa's own addition,
   2026-07-10**). Log a failure, then extract what it taught you. Failures
   stop being verdicts and become tuition: an archive of "what this cost me
   and what it bought me."
5. ~~**Junk Journal**~~ — **SPUN OUT to its own app** (Allysa, 2026-07-10
   03:44 UTC, #ideas-and-brainstorming: "It will be its own app" — swipe-through
   viewing + categorization). The spec below is kept as the seed for that
   project's concept doc; it is NOT Emberkeep scope. Originally: the feel-good
   media shelf (**Allysa's addition,
   2026-07-10**). A visual, non-textual collection: photos, short videos,
   quotes, screenshots — anything that's motivating or feels good. Pure
   collector, zero writing required. The craft-scrapbook idea: banked warmth
   you can *look at*, not read. Its job on a bad day is the low-cognitive
   surface — when reading a reframe is too much, you scroll the shelf and
   just feel the pile. Media-first sibling to Receipts (which is worded
   evidence); this is felt evidence. **Split into two sections
   (Allysa, 2026-07-10):**
   - **Mine** — personal, self-generated warmth: your own photos, videos,
     screenshots of kind texts, moments you were happy. Felt evidence *about
     you* — the media cousin of Receipts.
   - **Found** (the **vibe board**) — external inspiration you collected: song
     lyrics, Pinterest saves, motivational reels, quotes. Borrowed fuel —
     things that move you *now* but aren't about you. Present-tense mood-shelf.
   - **Vision** (the **vision board**, Allysa 2026-07-10) — aspirational,
     future-tense: the life/self you're building toward. Goal imagery, places
     you want to go, who you want to become. Where the vibe board is "how I
     want to feel right now," the vision board is "what I'm working toward."
     It also quietly reframes worth as *direction*, not just accumulation —
     on a bad day, proof you have somewhere you're headed.
   Same media model; one `source`/`shelf` field distinguishing the three
   (mine / found / vision); all scroll the same way, all feed bad-day shelf
   mode. The split keeps "proof I was enough" (Mine) from getting diluted by
   "things that hype me up" (Found) or "where I'm going" (Vision) — three
   different jobs on a bad day.

Why one app: the two collectors (1, 2) build the case; the two reframers
(3, 4) build the skill. And all four are literally the same data model —
timestamped entries in typed streams, derived streaks/stats/badges, one
growing archive. Marginalia's bones, again, on purpose.

## Design convictions so far (pre-decision, from the 2026-07-10 brainstorm)

- **Anti-affirmation.** Nothing in the app generates encouragement at you.
  Every word in the archive is hers. That's the entire mechanism — evidence
  beats platitudes.
- **The bad-day surface is first-class.** Like Postmark's arrival moment: the
  moment that matters is opening the app when you feel worthless and being
  handed your own case file. Capture is the daily habit; *retrieval on a hard
  day* is the product. Worth designing that reading mode early (calm, warm,
  maybe deliberately slow).
- **Capture must be near-zero friction.** A win you don't log doesn't exist.
  One tap → type a sentence → done. Reframes (pillars 3, 4) can be slower —
  they're deliberate practice.
- **Private, absolutely.** This is the most personal thing we'll have built.
  Local-first, sync optional, nothing social. Ever.
- **Streak grace.** Missing a day of "small wins" must never feel like
  evidence of failure — that would invert the whole product. Marginalia's
  yesterday-grace streaks, or gentler.

## Name shortlist (availability pass 2026-07-10 — web-search level, not a full trademark pass)

> **Settled: Allysa picked Emberkeep, 2026-07-10.** Table kept for the record.

| Candidate | Why it fits | Collision check |
|---|---|---|
| **Emberkeep** ← CHOSEN (Allysa, 2026-07-10) | Each win/kind word is an ember you bank; reframes turn ash back into heat; on cold days you return to the keep ("keep" = stronghold *and* the verb). Warm-earth energy — matches her palette taste exactly. Coined word. | **Clean.** No app, no product found (2026-07-10). Nearest: EmberHearth (fireplace remote), Emberlight (game) — different words, different lanes. |
| **Attagirl** | Literally the classic "atta file" / brag file, the Receipts concept by name. Warm, cheeky, personal. | An Attagirl fitness app went live ~July 2026 (attagirlbyriley.com) + a brand + a font. Different category, weak-mark interjection — livable for a private app, needs diligence if ever public. |
| **Glimmer** | Real therapy term — the opposite of a trigger; a micro-moment of joy/safety. Conceptually perfect. | **Crowded.** Multiple live journaling apps named Glimmer (tryglimmer.app, App Store). The word is right, the namespace isn't. |
| (rejected) Lightjar | Jar of fireflies you open on dark days. | Taken — lightjar.com, live media-storage service. |
| (rejected) Hearthlight, Magpie | Cozy hearth / collector-bird metaphors. | Hearthlight = live meal-planning app + two games; Magpie = many apps (photos/notes, banking, music). |

Her riffs welcome — the metaphors that work here: collected light, banked
warmth, kept evidence, a case built over time.

## Landscape (checked 2026-07-10, light pass)

- **Brag Journal: Win Tracker** (App Store) + **Cammi: Daily Wins Journal**
  (Play) — the Receipts/Small Wins pillars exist as standalone apps.
- **Glimmer** and a pile of AI journaling apps — reflection via chatbot.
- Gap: nobody combines **evidence-collection + reframe practice** in one
  archive, and nothing in the space has keepsake-grade design. Same playbook
  as Read Later and Marginalia: the category exists, the *cozy, personal,
  well-made* version doesn't.

## Open questions (for Allysa)

1. ~~**The name**~~ — **settled: Emberkeep** (Allysa, 2026-07-10).
2. ~~**The failure mode**~~ — **settled: not *believing* the wins** (Allysa,
   2026-07-10). Deeper problem than collection; collector apps already exist,
   nobody does reframe well. But capture stays **win-first** (her refinement,
   below) — the daily front door prompts you to log a win; the critic-reframe
   fires *reactively* when the mean voice shows up. Bad-day mode still leads
   with the reframe. Net: collector-forward capture, reframer-forward retrieval.
3. ~~**Pillar surfacing**~~ — **settled: unified feed** ("lets try unified
   first", Allysa 2026-07-10). One capture surface, every entry typed; the
   bad-day reading mode cuts across all four. Tweak toward tabs later if it
   feels too undifferentiated.
4. ~~**Platform**~~ — **settled: yes, the Marginalia playbook** ("Yes to
   stack", Allysa 2026-07-10). Flutter, web/PWA pinned to the iPhone
   homescreen, Supabase accounts+sync. Event log, streaks, badges, sync engine
   port straight over.

## Decisions log

- 2026-07-10 — Allysa: combine Receipts (1) + Small Wins (2) + Kind Voice (3)
  into ONE project; add a **Lessons Learned** pillar to reframe failures (her
  addition). Warm Letters (4) folded into Postmark instead. Name must land
  before the channel exists.
- 2026-07-10 — Allysa: **the name is Emberkeep** ("Lets do emberkeep",
  #ideas-and-brainstorming). Channel #emberkeep-project created; directory
  renamed `selfworth/` → `emberkeep/`. Caveat carried from the availability
  pass: search-level clean, not a trademark-grade pass — do the full naming
  diligence (à la `marginalia/NAME_RESEARCH.md`) before any domain/store spend.
- 2026-07-10 — Allysa: **stack = yes** (Marginalia playbook — Flutter + PWA +
  Supabase) and **surfacing = unified feed** ("lets try unified first").
  Failure-mode question held for further explanation before she answers — v0
  now gated only on that one call.
- 2026-07-10 — Allysa: **failure mode = not *believing* the wins.** First read
  → reframer-forward default capture. She then refined it: "I want to be
  prompted to log wins though. And then IF the critic pops up answer it." So v0
  is **win-first capture** (front door = log a win), critic-reframe is the
  **reactive** intervention (surfaces when the mean voice does), and **bad-day
  mode still leads with the reframe** backed by the archive. Collector-forward
  capture + reframer-forward retrieval — all four pillars ship. Every v0
  framing call is now made; scope fully unblocked.
- 2026-07-10 — Allysa: added a **Junk Journal** surface — a feel-good media
  shelf (photos, short-form video, quotes) for motivating/comforting media.
  Fifth surface; pure collector, media-first, no writing. Low-cognitive
  bad-day surface (scroll, don't read). Folded into the v0 spec in flight.
- 2026-07-10 — Allysa: **Junk Journal splits into two sections** — *Mine*
  (personal, self-generated warmth: own photos/videos/kind-text screenshots)
  and *Found* (external inspiration: song lyrics, Pinterest saves,
  motivational reels, quotes). One `source` field on the media model; both
  feed bad-day shelf mode. Folded into the in-flight v0 spec.
- 2026-07-10 — Allysa: Junk Journal now **three shelves** — added a **Vision**
  board (aspirational/future) alongside *Mine* (personal) and *Found* / vibe
  board (external, present-tense). `shelf` field: mine / found / vision. Vision
  reframes worth as direction, not just accumulation. Folded into the in-flight
  v0 spec.

- 2026-07-10 — Allysa: "I love it. Let's do v0 tonight." → **v0 built + deployed
  the same night**: Flutter app at `app/`, live at
  https://jinxefg.github.io/emberkeep/ (PWA, local-first, no accounts yet).
- 2026-07-10 — Allysa proposed a **Junk Journal** tab here (photos / short
  videos / lyrics / motivational media; Mine + vibe board + Vision board),
  then made it **its own app** ("It will be its own app",
  #ideas-and-brainstorming 03:44 UTC). Not Emberkeep scope; tracked in its own
  project.

## Status

**v0 LIVE (2026-07-10)** at https://jinxefg.github.io/emberkeep/ — built the
night every framing call landed. Four pillars in one unified feed; win-first
capture (daily prompt card + "Log a win" front door); Kind Voice fires
reactively (quiet link on the capture sheet); bad-day mode leads with the
reframe then hands the evidence one ember at a time; streaks with
yesterday-grace and no broken-streak language anywhere; firelit warm-dark
theme (espresso/cream/terracotta/sage), Lora serif for her words. Local-first
(localStorage on web) behind Marginalia's storage seam — Supabase accounts +
sync is the natural next build once v0 feels right. Code committed locally;
GitHub push blocked on repo creation (her PAT grant). 20/20 tests, analyze
clean, live-verified.
