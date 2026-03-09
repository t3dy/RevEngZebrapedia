# Reverse-Engineering Zebrapedia with Claude Code
### A demonstration of AI-assisted humanities infrastructure design

**Live site →** [t3dy.github.io/RevEngZebrapedia](https://t3dy.github.io/RevEngZebrapedia/)

---

## What This Is

This repository documents a complete **reverse-engineering session** of [Zebrapedia](https://fromthepage.com/zebrapedia) — a Penn State collaborative transcription project for Philip K. Dick's *Exegesis* — conducted entirely inside [Claude Code](https://claude.ai/code), Anthropic's AI-assisted coding and research environment.

The session produced a **full humanities infrastructure audit** of the site: its data model, information architecture, research workflows, UX patterns, and a concrete build spec for a local-first AI-assisted replacement.

The goal is to show how a humanities researcher or digital humanities engineer can use Claude Code to:
1. Systematically map a live website's information architecture without access to its source code
2. Infer the underlying entity/data model from URL structures, page widgets, and public documentation
3. Translate those inferences into a concrete local schema and UI specification
4. Identify where AI pipelines can replace manual crowdsourcing workflows

---

## The Target: Zebrapedia

Zebrapedia is a collaborative portal devoted to the transcription, annotation, discussion, and editing of Philip K. Dick's *Exegesis* — an 8,000-page handwritten manuscript spanning 1974–1982. The project runs on the **FromThePage** platform and uses a method called *Swarm Scholarship*: distributed volunteer labour guided by a wiki-markup annotation system and hierarchical subject index.

Key features audited:
- Folder-based workset hierarchy (28+ folders mirroring the physical PKD archive)
- Subject article pages with co-occurrence graphs
- `[[double-bracket]]` wiki markup for subject linking
- 14-category hierarchical subject taxonomy (3 levels deep)
- Cross-workset mention aggregation ("N pages refer to X")
- Multiple export formats: TEI-XML, CSV, IIIF, HTML, plaintext

---

## How the Session Worked

The entire session ran inside **Claude Code** (Sonnet 4.6) using only tools available in the Claude Code environment:

- `WebFetch` — to retrieve and analyse specific pages
- `WebSearch` — to find the correct URLs and supplementary documentation
- `Write` / `Edit` — to produce the output files
- `Bash` — to validate the SQL schema against a live SQLite instance
- `TodoWrite` — to track the five phases of the research session

### The Prompt Architecture

The master prompt (in [`PROMPTS/master_prompt.md`](PROMPTS/master_prompt.md)) divided the session into five phases:

| Phase | Task |
|-------|------|
| 1 | Site mapping — URL inventory, page type classification |
| 2 | Data model inference — entity types, fields, relationships |
| 3 | Research workflow analysis — what scholars can publicly do |
| 4 | UX / IA pattern extraction — what design patterns to borrow or avoid |
| 5 | Translation into local system spec — schema, views, build priorities |

The prompt required explicit evidence for every claim, flagged all uncertainty, and specified seven concrete deliverable formats.

### Pages Visited

Claude fetched and analysed 18 URLs during the session, including:
- The Zebrapedia landing page and project overview
- Three live subject article pages (The Exegesis, Horselover Fat, 2-3-74)
- The complete subjects taxonomy page
- The FromThePage subject-linking documentation
- The FromThePage IIIF wiki (the most technically detailed source)
- The project GitHub repository
- A DH conference abstract about the project
- A secondary blog post describing the project's features

---

## Output Files

All research outputs live in [`RESEARCH/`](RESEARCH/):

| File | Description |
|------|-------------|
| [`zebrapedia_site_audit.md`](RESEARCH/zebrapedia_site_audit.md) | Full site analysis: IA, entities, workflows, strengths/weaknesses, page visit log (18 URLs) |
| [`zebrapedia_entity_model.csv`](RESEARCH/zebrapedia_entity_model.csv) | 18 inferred entities with fields, relationships, confidence ratings |
| [`zebrapedia_feature_inventory.csv`](RESEARCH/zebrapedia_feature_inventory.csv) | 24 features: public visibility, user value, relevance to target system |
| [`zebrapedia_design_patterns.csv`](RESEARCH/zebrapedia_design_patterns.csv) | 12 design patterns: strengths, weaknesses, adaptation notes |
| [`zebrapedia_local_schema_draft.sql`](RESEARCH/zebrapedia_local_schema_draft.sql) | First-pass SQLite schema (validated) — 20 tables, 4 views, FTS5 indexes |
| [`zebrapedia_react_views.md`](RESEARCH/zebrapedia_react_views.md) | 10 React dashboard view specs with ASCII wireframes |
| [`zebrapedia_comparative_memo.md`](RESEARCH/zebrapedia_comparative_memo.md) | Practical build memo: borrow / rebuild / automate / avoid — plus Top 10 Build Priorities |

The live website ([`index.html`](index.html)) presents the feature audit in readable HTML.

---

## The Three Core Findings

### 1. Subject Backlink Architecture is the Killer Feature
Every indexed entity links back to every manuscript page that mentions it. This inverts the reading direction: instead of reading 8,000 pages sequentially, you navigate thematically — "show me every page where Dick mentions 2-3-74" (127 pages across 26+ folders). This is the foundational insight the local schema is built around: the `entity_mentions` table is the most important table in the system.

### 2. Manual `[[Markup]]` is the Fatal Bottleneck
Zebrapedia requires human volunteers to type `[[double brackets]]` around every subject mention on every page. After a decade, the project remains incomplete. An LLM NER pipeline running overnight can tag the entire corpus with subject mentions at a quality level that exceeds Autolink (FromThePage's pattern-matching suggestion system) by orders of magnitude. This is the primary gap the proposed local system fills.

### 3. Chronology is Completely Missing
The Exegesis spans 1974–1982. Dick's thinking evolves, reverses, and loops back. Zebrapedia has no date extraction, no timeline view, no way to filter by when a passage was written. Building date extraction into the OCR pipeline from day one gives a temporal dimension Zebrapedia never has — and would unlock an entirely new class of research question: *how did Dick's understanding of 2-3-74 change between 1974 and 1980?*

---

## Top 10 Build Priorities

Ranked by scholarly value, novelty vs. Zebrapedia, and implementation tractability:

1. **Subject backlink index + `entity_mentions` table** — the architecture everything else depends on
2. **LLM NER pipeline** — replaces years of crowdsourced `[[markup]]` with overnight compute
3. **Subject Page React view** — the primary user-facing discovery interface
4. **Evidence Packet view** — aggregated close-reading of all passages mentioning a subject
5. **Three-level category taxonomy** — seeded from Zebrapedia's 14 categories
6. **Date extraction + chronological navigation** — the feature Zebrapedia lacks entirely
7. **Subject co-occurrence graph** — D3.js interactive, filterable, exportable (vs. Zebrapedia's static image)
8. **Manuscript split view** — image + transcription with entity highlighting
9. **AI subject description seeding** — LLM-generated stub articles for every indexed subject
10. **Project Home dashboard + Workset Explorer** — corpus heatmap and progress tracking

---

## How to Replicate This Session

You can run a similar reverse-engineering audit on any publicly accessible digital humanities platform using Claude Code. The key is the **five-phase prompt structure**:

```
Phase 1: Site mapping — enumerate every page type and URL pattern
Phase 2: Entity model inference — what are the underlying data structures?
Phase 3: Workflow analysis — what can a scholar actually do here?
Phase 4: UX pattern extraction — what design patterns are worth borrowing?
Phase 5: Translation — turn the audit into a concrete local build spec
```

The master prompt used in this session is in [`PROMPTS/master_prompt.md`](PROMPTS/master_prompt.md).

**Tools used:** `WebFetch`, `WebSearch`, `Write`, `Edit`, `Bash`, `TodoWrite`
**No paid external APIs were used.** All browsing was done via Claude Code's built-in web tools.
**The SQL schema was validated** against a live SQLite instance via the `Bash` tool.

---

## Target System

The intended output is a **local-first AI-assisted Exegesis workbench**:
- SQLite as the primary data store (portable, no server, FTS5 for full-text search)
- LLM NER pipeline (Claude API or local model) for automated subject tagging
- React dashboard with the 10 views specified in `zebrapedia_react_views.md`
- OpenSeadragon for IIIF image viewing in the manuscript split view
- D3.js for the interactive subject co-occurrence graph
- sqlite-vec extension for local vector embeddings (no external vector DB required)

---

## License

Research outputs (all files in `RESEARCH/`) are released under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
The HTML website (`index.html`) is released under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
The SQL schema (`RESEARCH/zebrapedia_local_schema_draft.sql`) is released under [MIT License](https://opensource.org/licenses/MIT).

---

*Generated with [Claude Code](https://claude.ai/code) (claude-sonnet-4-6) · 2026-03-08*
