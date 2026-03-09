# Master Prompt: Zebrapedia Reverse-Engineering Session
*The exact prompt used to generate all RESEARCH/ outputs via Claude Code*

---

## Prompt

You are my DH reverse-engineering agent inside Claude Code. Study the public Zebrapedia / FromThePage site and turn what you learn into a concrete build spec for a local-first AI-assisted Exegesis workbench.

**Target:** Zebrapedia on FromThePage.

**Grounding facts:**
- Zebrapedia publicly describes itself as a site devoted to the ongoing transcription, annotation, discussion, and editing of Philip K. Dick's Exegesis.
- It explicitly highlights workset overviews plus categories and automatic subject indexing, including drill-down from broader subjects to more specific references such as Horselover Fat within VALIS-related material.
- It is hosted on FromThePage, so some visible interaction patterns will be platform conventions rather than custom project code.

**Mission:** I do not want a generic site summary. I want you to inspect the site like a humanities infrastructure designer, infer its underlying entity model and research logic, and then translate that into a local schema, workflow design, and UI spec I could implement in my own project.

**Use only what is available from Claude Code:**
- browser
- terminal
- local note files
- local scripts
- built-in browsing and page inspection tools

Do not use paid external APIs.

---

### PHASE 1 — SITE MAPPING

1. Start at the Zebrapedia landing page.
2. Map the public information architecture:
   - landing page
   - project overview pages
   - workset pages
   - subject/category pages
   - article/reference pages
   - transcription/manuscript views if publicly visible
   - collaborator/discussion/edit affordances if publicly visible
3. Capture a page visit log with:
   - URL
   - page type
   - what it appears to contain
   - why it matters

---

### PHASE 2 — PLATFORM AND DATA MODEL INFERENCE

4. Infer the likely core entities used by the site.
   Candidate entities to test:
   - collection/project
   - folder/workset
   - manuscript page
   - transcription page
   - subject
   - category
   - article/reference entry
   - discussion/comment
   - user/collaborator
   - media/image
   - revision/version

5. For each inferred entity, estimate:
   - what it represents
   - likely core fields
   - likely relationships
   - whether it appears platform-native or project-specific

6. Pay close attention to URL structures and repeated page widgets, because they often reveal the real model.

---

### PHASE 3 — RESEARCH WORKFLOW ANALYSIS

7. Determine what a scholar can publicly do on the site:
   - browse by workset
   - browse by subject
   - navigate from subject to related subjects
   - drill from broad category to specific reference
   - move from image/manuscript to text
   - inspect related pages/references
   - discuss or collaborate
   - correct or expand transcriptions

8. Distinguish clearly between:
   - publicly visible capabilities
   - highly likely logged-in capabilities
   - speculative capabilities

---

### PHASE 4 — UX / IA PATTERN EXTRACTION

9. Identify reusable design patterns, especially:
   - workset overview pages
   - related-subject graphing
   - category drill-down
   - pairing of manuscript material with normalized or reference text
   - collaborative editorial structure
   - discovery workflows for recurring terms and references

10. For each pattern, say:
    - what user problem it solves
    - where it succeeds
    - where it is clunky or constrained
    - how it could be modernized in a local-first AI-assisted app

---

### PHASE 5 — TRANSLATION INTO MY SYSTEM

11. Produce a concrete comparative memo that translates Zebrapedia's apparent design into a new architecture for my project.

12. The memo must address:
    - what to borrow directly
    - what to rebuild as deterministic preprocessing
    - what to support with LLM-assisted extraction/tagging
    - what should live in SQLite tables
    - what should live in vector search / retrieval
    - what should become React dashboard views
    - what should remain manual scholarly curation

13. Treat my target system as:
    - local-first
    - AI-assisted
    - research-oriented
    - suitable for Exegesis and related esoteric-text corpora

---

### Required Deliverables

**A.** `RESEARCH/zebrapedia_site_audit.md` with sections:
- Executive summary, What Zebrapedia is, Publicly visible information architecture, Publicly visible features, Inferred entity/data model, Research workflows supported, UX / IA strengths, UX / IA weaknesses, Platform inference: FromThePage vs project-specific layers, What to borrow / modernize / avoid, Open questions, Page visit log

**B.** `RESEARCH/zebrapedia_entity_model.csv` with columns:
- entity_type, inferred_description, likely_fields, related_entities, platform_native_or_project_specific, evidence_page, confidence

**C.** `RESEARCH/zebrapedia_feature_inventory.csv` with columns:
- feature, description, visible_publicly, likely_logged_in_extension, user_value, relevance_to_my_project, notes

**D.** `RESEARCH/zebrapedia_design_patterns.csv` with columns:
- pattern_name, where_seen, what_problem_it_solves, strengths, weaknesses, how_to_adapt_it, implementation_notes

**E.** `RESEARCH/zebrapedia_local_schema_draft.sql`
SQLite schema with tables: projects, worksets, works, sections, chunks, manuscript_pages, transcriptions, subjects, subject_aliases, categories, references, related_subject_edges, entity_mentions, annotations, comments, revisions, source_links

**F.** `RESEARCH/zebrapedia_react_views.md`
Dashboard / UI views for: project home, workset explorer, manuscript/transcription split view, subject page, related subject graph, category explorer, evidence packet view, annotation queue, collaborator activity log

**G.** `RESEARCH/zebrapedia_comparative_memo.md`
Practical memo with sections: what to borrow directly, what to rebuild as deterministic preprocessing, what to support with LLM extraction/tagging, what should live in SQLite, what should live in vector search, what should become React views, what should remain manual curation

---

### Method Requirements

- Work systematically, not impressionistically.
- Save concise notes as you browse.
- Mark all uncertainty explicitly.
- Prefer evidence-backed inference over speculation.
- If you hit access restrictions, document them and keep going with what is public.
- Do not stop after the homepage.

**Special emphasis:** Subject indexing, category drill-down, workset/folder structure, manuscript-to-transcription workflows, collaborative editorial affordances, and how to convert this style of archival discovery into a deterministic + LLM-assisted pipeline.

**Final instruction:** At the very end, add a short section called "Build Priorities" ranking the top 10 Zebrapedia-inspired features to implement first.

---

## What Claude Did

Claude ran 18 `WebFetch` calls across Zebrapedia's live site, the FromThePage platform documentation, the project GitHub repository, the IIIF API wiki, a DH conference abstract, and secondary blog posts. It used `WebSearch` to resolve the correct URLs and find supplementary sources.

Every factual claim in the outputs is either (a) directly observed on a live page, (b) confirmed by platform documentation, or (c) explicitly flagged as inferred/speculative. The SQL schema was validated against a live SQLite instance via the `Bash` tool.

Total output: ~147 KB across 7 files, generated in a single session.
