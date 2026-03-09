# Zebrapedia-Inspired React Dashboard Views
## UI Specification for a Local-First AI-Assisted Exegesis Workbench
*Derived from Zebrapedia site audit (2026-03-08)*

---

## View Hierarchy Overview

```
App
├── ProjectHome                   [PRIORITY 1]
├── WorksetExplorer               [PRIORITY 2]
│   └── WorksetDetail
├── ManuscriptSplitView           [PRIORITY 3]
├── SubjectPage                   [PRIORITY 1]
├── RelatedSubjectGraph           [PRIORITY 2]
├── CategoryExplorer              [PRIORITY 2]
├── EvidencePacketView            [PRIORITY 1]
├── AnnotationQueue               [PRIORITY 3]
├── PipelineStatus                [PRIORITY 2]
└── CollaboratorActivityLog       [PRIORITY 4]
```

---

## View 1: Project Home

**Purpose:** Entry point and overview dashboard. Answers: "What is this project, how complete is it, what's happening right now, where should I go next?"

**Maps to Zebrapedia:** The landing page + statistics tab + implied project dashboard (largely auth-gated in FTP).

**Priority:** P1 — must ship first

### Core Data Needed
- `projects` table: name, description, slug
- `project_stats`: total_pages, pct_complete, all status counts
- `workset_stats`: per-workset progress for heatmap
- `entity_mentions` aggregated: top 10 subjects by mention count
- Recent `annotations` and `revisions`: activity feed
- `pipeline_queue`: count of pages awaiting AI processing

### Layout (rough wireframe)
```
┌──────────────────────────────────────────────────────┐
│  PROJECT NAME + DESCRIPTION           [Search bar]   │
├────────────────────┬─────────────────────────────────┤
│ PROGRESS OVERVIEW  │  CORPUS HEATMAP (workset grid)  │
│  ● 2,847 pages     │  [Folder 01] [Folder 02] ...    │
│  ● 34% reviewed    │  Color = % reviewed              │
│  ● 1,204 subjects  │  Click → WorksetDetail           │
│  ● 18,432 mentions │                                  │
├────────────────────┴─────────────────────────────────┤
│  TOP SUBJECTS              │  RECENT ACTIVITY         │
│  1. 2-3-74    (127)        │  • p.42 annotated        │
│  2. VALIS     (89)         │  • Folder 09 AI-tagged   │
│  3. Horselover Fat (47)    │  • New subject: Zebra    │
│  [→ SubjectPage]           │                          │
├────────────────────────────┴─────────────────────────┤
│  AI PIPELINE STATUS: 340 pages queued | 23 processing │
│  [→ PipelineStatus view]                             │
└──────────────────────────────────────────────────────┘
```

### Likely Filters
- Filter heatmap by: status type (reviewed/processed/unprocessed)
- Date range filter on activity feed
- Toggle: show only AI-generated vs. human-reviewed data

### Likely Interactions
- Click workset tile → WorksetExplorer for that folder
- Click subject name → SubjectPage
- Click "AI PIPELINE STATUS" → PipelineStatus view
- Hovering workset tile shows tooltip: page count, status breakdown
- "Start Working" button → opens WorksetExplorer at next unreviewed page

---

## View 2: Workset Explorer

**Purpose:** Browse all manuscript documents within a folder. Answers: "What's in Folder 09? Which pages are done, which need review?"

**Maps to Zebrapedia:** The workset/folder overview pages (pkd-folder-XX).

**Priority:** P2

### Core Data Needed
- `worksets` with stats (page_count, pct_reviewed, top_subjects)
- `works` within workset: title, page_count, status breakdown
- `manuscript_pages` thumbnail grid: status badge, has_annotation flag
- `entity_mentions` by work: top 3 subjects per work as tags
- `workset_stats.top_subjects`: top subjects for the whole workset

### Layout
```
┌──────────────────────────────────────────────────────┐
│  ← Projects  /  Folder 09  /                        │
│  "Folder 09 — Philip K. Dick's Exegesis"            │
│  240 pages  |  87% reviewed  |  4 works              │
│                                                      │
│  TOP SUBJECTS IN THIS FOLDER:                        │
│  [2-3-74 ×34] [VALIS ×18] [Zebra ×11] [Thomas ×9]  │
│                                                      │
│  Sort: [Display order ▼]  Filter: [All statuses ▼]  │
├──────────────────────────────────────────────────────┤
│  WORK: folder 09 - 001 (60 pages, 100% reviewed)    │
│  ┌──┐ ┌──┐ ┌──┐ ┌──┐ ┌──┐ ┌──┐ ...                │
│  │✓ │ │✓ │ │✓ │ │⚠ │ │✓ │ │  │                    │
│  └──┘ └──┘ └──┘ └──┘ └──┘ └──┘ [→ Show all]       │
│  Subject tags: [VALIS] [2-3-74] [Thomas]            │
├──────────────────────────────────────────────────────┤
│  WORK: folder 09 - 002 ...                          │
└──────────────────────────────────────────────────────┘
```

### Likely Filters
- Status filter: unprocessed / AI-tagged / needs review / reviewed / all
- Work-level filter: only show works with unreviewed pages
- Date range: filter pages by date_tag

### Likely Interactions
- Click page thumbnail → ManuscriptSplitView for that page
- Click subject tag → SubjectPage
- "Review Next Unreviewed Page" button → jump to first needs_human_review page
- Bulk status change (admin): select multiple pages → change status
- Hover page thumbnail → tooltip with: date_tag, status, has_annotation, entity count

---

## View 3: Manuscript / Transcription Split View

**Purpose:** The primary working view. Shows manuscript image alongside its transcription, with entity mentions highlighted and annotation tools available. Answers: "What does this page say? What concepts does it reference? What do I want to note about it?"

**Maps to Zebrapedia:** The manuscript display pages (.../display/XXXXX). Significantly upgraded.

**Priority:** P1 for reading; P2 for editing

### Core Data Needed
- `manuscript_pages`: image_url, status, date_tag
- `transcriptions`: content_plaintext, content_wiki, content_html
- `entity_mentions` for this page: subject_id, verbatim_text, start/end offset, confidence, source
- `subjects` for each mention: name, category path
- `annotations` for this page: all scholarly notes
- `comments` for this page: discussion thread
- `revisions` for this page: history (collapsed by default)
- Prev/next page navigation from parent work

### Layout
```
┌──────────────────────────────────────────────────────┐
│  ← Folder 09  /  folder 09 - 001  /  Page 14       │
│  Date: Feb 1974 (approx)  |  Status: [✓ Reviewed]   │
├──────────────────┬───────────────────────────────────┤
│  MANUSCRIPT IMAGE│  TRANSCRIPTION                    │
│                  │  ───────────────────────────────  │
│  [OpenSeadragon] │  "...what happened to me in      │
│                  │  [2-3-74] was a revelation of    │
│  Zoom controls   │  the sort [Thomas] experienced..."│
│  Rotate control  │                                   │
│  Fullscreen      │  ● [2-3-74] → Notable Dates      │
│                  │  ● [Thomas] → Characters          │
│                  │                                   │
│                  │  AI suggestions (unconfirmed):    │
│                  │  ● Zebra? (72%)  [✓ Accept] [✗]  │
│                  │  ● VALIS? (64%)  [✓ Accept] [✗]  │
│                  │                                   │
│                  │  [Edit Transcription] [Add Note]  │
├──────────────────┴───────────────────────────────────┤
│  ANNOTATIONS (2)                                     │
│  ▸ "Note on Thomas: PKD identifies with the Apostle  │
│     Thomas in this passage — see also Folder 22..."  │
│  ▸ [Add annotation to selection]                     │
├──────────────────────────────────────────────────────┤
│  DISCUSSION (0 comments) [Add comment]               │
└──────────────────────────────────────────────────────┘
│  ← Page 13   |   Page 14 of 60   |   Page 15 →     │
└──────────────────────────────────────────────────────┘
```

### Likely Filters
- Entity display: show all / human-confirmed only / AI-suggested only
- Confidence threshold slider for AI suggestions
- Annotation type filter: note / gloss / correction / query

### Likely Interactions
- Click entity mention in text → popover with subject details + link to SubjectPage
- Select text span → annotation popover (add note, assign subject, mark unclear)
- Accept/reject AI-suggested entity mentions
- Click image region → highlight corresponding text if region annotations exist
- Status change button: "Mark Reviewed" / "Flag for Review"
- View revision history (collapsible)
- Toggle: wiki markup view / rendered HTML view / TEI view

---

## View 4: Subject Page

**Purpose:** The canonical reference page for a named entity. Answers: "What is [subject]? Where does it appear in the corpus? What is it connected to?"

**Maps to Zebrapedia:** The subject article pages (/article/XXXXXXXX). Heavily upgraded.

**Priority:** P1 — core discovery mechanism

### Core Data Needed
- `subjects`: name, description, category path, mention_count, uri
- `v_subject_mentions_with_context`: all page mentions with folder/work/date context
- `related_subject_edges` sorted by co_occurrence_count DESC: top 15 related subjects
- `categories`: category path breadcrumb
- `annotations` linked to this subject
- `comments` for this subject
- `source_links` for this subject

### Layout
```
┌──────────────────────────────────────────────────────┐
│  Notable Dates  >  2-3-74                           │
│                                                      │
│  "2-3-74"                              127 mentions  │
│  ─────────────────────────────         ─────────────│
│  [Description (AI-seeded, human-edited)]             │
│  "The visionary experience Dick underwent in         │
│  February-March 1974. The central mystery of the     │
│  Exegesis. Also written: 2-74, 3-74, 2/3-74..."    │
│                                     [Edit ✎]        │
│                                                      │
│  External: [Wikidata ↗]                             │
├──────────────────────┬───────────────────────────────┤
│  RELATED SUBJECTS    │  CATEGORY SIBLINGS            │
│  (co-occurrence)     │  Notable Dates:               │
│                      │  ● 2-3-74 (127)  ← you       │
│  [Graph component]   │  ● Feb 74 (43)               │
│  (see View 5)        │  ● March 74 (31)             │
│  [Full graph →]      │                               │
├──────────────────────┴───────────────────────────────┤
│  ALL MENTIONS (127)  [Filter: folder ▼] [date ▼]    │
│                                                      │
│  FOLDER 01 (12 mentions)                            │
│  • "...2-3-74 the universe transformed itself..."   │
│    folder 01-001, p.3, Feb 1974  [→ page]           │
│  • "...what I experienced on 2/74 was..."           │
│    folder 01-002, p.7, Mar 1974  [→ page]           │
│                                                      │
│  FOLDER 02 (8 mentions)                             │
│  ...                                                 │
│                                                      │
│  [→ Evidence Packet View: all 127 in one reader]    │
├──────────────────────────────────────────────────────┤
│  ANNOTATIONS (3)  |  DISCUSSION (5 comments)        │
└──────────────────────────────────────────────────────┘
```

### Likely Filters
- Filter mentions by: workset, date range, confidence (AI vs. human), status
- Sort mentions by: chronological, folder order, mention density
- Filter related subjects by: category, minimum co-occurrence count

### Likely Interactions
- Click mention → ManuscriptSplitView for that page
- "Evidence Packet" button → EvidencePacketView with all 127 passages
- Click related subject node in mini-graph → SubjectPage for that subject
- Edit description inline (Markdown editor with preview)
- "Seed description from corpus" → LLM generates draft from top mentions
- Add/edit source links (Wikidata, etc.)
- Merge with duplicate subject (admin action with confirmation dialog)

---

## View 5: Related Subject Graph

**Purpose:** Interactive force-directed graph showing co-occurrence relationships between subjects. Answers: "What concepts cluster with X? What is the conceptual neighborhood of an idea?"

**Maps to Zebrapedia:** The static co-occurrence graph on subject pages — significantly upgraded with filtering and interactivity.

**Priority:** P2

### Core Data Needed
- `related_subject_edges` filtered by: minimum co_occurrence_count, subject neighborhood
- `subjects`: name, category (for color coding), mention_count (for node size)
- `categories`: for color-coding nodes by category

### Layout
```
┌──────────────────────────────────────────────────────┐
│  SUBJECT GRAPH: 2-3-74  [Center: 2-3-74 ✕] [Zoom] │
│                                                      │
│  FILTER PANEL                                        │
│  Min connections: [──●─────] 5+                     │
│  Category filter: [✓All] [Characters] [Dates] ...   │
│  Workset filter:  [All folders ▼]                   │
│  Date range:      [1974─────────────────1982]        │
│                                                      │
│  ┌────────────────────────────────────────────────┐ │
│  │          [D3 force-directed graph]             │ │
│  │   Thomas●      ●VALIS                          │ │
│  │      ●2-3-74 (center, large)                  │ │
│  │   Horselover●    ●Zebra                        │ │
│  │         ●Philip                                │ │
│  └────────────────────────────────────────────────┘ │
│                                                      │
│  Node legend: [●Characters] [●Dates] [●Concepts]    │
│  Edge legend: thick=strong co-occurrence             │
│                                                      │
│  Selected node: VALIS (89 mentions, co-occurs 34x)  │
│  [→ Go to Subject Page] [Add to center]             │
│                                                      │
│  [Export as GraphML] [Export as PNG]                │
└──────────────────────────────────────────────────────┘
```

### Likely Filters
- Minimum co-occurrence count threshold (slider)
- Category filter (multi-select checkboxes with color swatches)
- Workset/folder filter (which worksets count toward co-occurrence)
- Date range filter (if date_tag data available)
- Edge weight: Jaccard / PMI / raw count (selector)
- Depth: 1-hop / 2-hop neighborhood

### Likely Interactions
- Click node → select and show info panel; optionally re-center graph
- Double-click node → navigate to SubjectPage
- Click "Add to center" → add selected node as secondary center for comparison
- Drag node → reposition (force layout respects drag)
- Hover edge → show co-occurrence count tooltip
- Export graph (GraphML for Gephi, PNG for presentations)
- "Cluster" toggle → apply community detection algorithm (Louvain) and color by cluster

---

## View 6: Category Explorer

**Purpose:** Browse the full subject taxonomy via hierarchical drill-down. Answers: "What subjects are indexed under Philosophical Concepts? How many mentions do they have?"

**Maps to Zebrapedia:** The /subjects tab with category hierarchy — upgraded with counts and sorting.

**Priority:** P2

### Core Data Needed
- `categories` recursive tree with subject counts and mention counts per node
- `subjects` per category: name, mention_count, is_stub
- Aggregate: total subjects per category, total mentions per category

### Layout
```
┌──────────────────────────────────────────────────────┐
│  CATEGORY EXPLORER                [Search subjects ⌕] │
│                                                      │
│  Sort subjects by: [Mentions ▼]   [Stubs only □]    │
│                                                      │
│  ▼ Characters                        42 subjects     │
│    ▼ VALIS                           8 subjects      │
│      ▶ Fat (Horselover Fat)          3 mentions  [→]│
│      ▶ Phil                          7 mentions  [→]│
│      ▶ [Add subject...]              +               │
│    ▶ Other Dick novels               12 subjects     │
│                                                      │
│  ▼ Philosophical Concepts            87 subjects     │
│    ▶ Gnosticism                      34 mentions [→]│
│    ▶ Dialectics                      21 mentions [→]│
│    ▶ The Palm Tree Garden            18 mentions [→]│
│    ... [Load 84 more]                                │
│                                                      │
│  ▶ Notable Dates                     23 subjects     │
│  ▶ People                            156 subjects    │
│  ▶ Publication                       67 subjects     │
│  ...                                                 │
│                                                      │
│  [Add Root Category]   [Manage taxonomy...]         │
└──────────────────────────────────────────────────────┘
```

### Likely Filters
- Sort: alphabetical / by mention count / by stub status
- Filter: show only stubs / show only AI-generated descriptions / show all
- Text search across subject names within current category

### Likely Interactions
- Expand/collapse category nodes (triangle toggle)
- Click subject name → SubjectPage
- Click category name → show all subjects in this category (flat list view)
- Inline "Add subject" within any category
- Drag subject to different category (bulk taxonomy management)
- "LLM suggest category" for uncategorized subjects

---

## View 7: Evidence Packet View

**Purpose:** Aggregated close-reading view of all passages mentioning a subject. Answers: "Let me read everything PKD wrote about [X] in one continuous scrollable reader."

**Maps to Zebrapedia:** The /display/read_all_works?article_id=X view — significantly upgraded with context, filtering, and annotation.

**Priority:** P1 — essential for close reading of a thematic corpus

### Core Data Needed
- `entity_mentions` for subject: all with page_id, work_id, workset_id, verbatim_text, date_tag
- `transcriptions` for each page: content_plaintext (±2 page context)
- `manuscript_pages`: date_tag, status, position
- `works` and `worksets`: title, name for source attribution
- `annotations` attached to any of these pages, filtered to linked_subject_id

### Layout
```
┌──────────────────────────────────────────────────────┐
│  EVIDENCE PACKET: "2-3-74"          127 passages     │
│                                                      │
│  Sort: [Chronological ▼]  Context: [±1 page ▼]     │
│  Filter: [All worksets ▼]  Date: [1974──────1982]   │
│  Confidence: [Human+AI ▼]                           │
│                                                      │
│  [Compare with subject: _____________]               │
├──────────────────────────────────────────────────────┤
│  FOLDER 01 — folder 01-001 — p.3 — Feb 1974         │
│  ─────────────────────────────────────────────────  │
│  ...the night of February 3rd something happened    │
│  that I now call ██2-3-74██. The pink light struck  │
│  me and I knew — knew with certainty — that what    │
│  [Thomas] experienced...                             │
│                                                      │
│  [Add annotation] [→ Full page view]                │
│                                                      │
│  FOLDER 01 — folder 01-002 — p.7 — Mar 1974         │
│  ─────────────────────────────────────────────────  │
│  ...                                                 │
│                                                      │
│  FOLDER 02 — ...                                    │
├──────────────────────────────────────────────────────┤
│  ANNOTATIONS ON THESE PASSAGES (3)                  │
│  ▸ "Notice the shift from '2-3-74' to '2/74'..."   │
└──────────────────────────────────────────────────────┘
```

### Likely Filters
- Sort: chronological / folder order / mention density (most mentions per page first)
- Context window: ±0 pages / ±1 page / ±2 pages
- Workset filter: which folders to include
- Date range slider
- Confidence filter: human-confirmed only / include AI-suggested
- Compare mode: load second subject's mentions alongside

### Likely Interactions
- Click passage source → ManuscriptSplitView for that page
- Select text → Add annotation (linked to this subject + this page)
- "Export as markdown" → generate a formatted research document with all passages + source
- "Export as CSV" → table of all mentions with source attribution
- Highlight control: toggle highlighting of the target term
- "Compare" panel: side-by-side with related subject's mentions

---

## View 8: Annotation Queue

**Purpose:** Shows all pages flagged for review, AI suggestions awaiting confirmation, and annotations without responses. Answers: "What needs my attention right now?"

**Maps to Zebrapedia:** No direct equivalent — this is a gap in FTP's UX that this system fills.

**Priority:** P2 for single-user; P1 if multi-user

### Core Data Needed
- `manuscript_pages` WHERE status = 'needs_human_review'
- `entity_mentions` WHERE source = 'ai_suggested' AND reviewed = 0
- `annotations` WHERE has unresolved queries
- `comments` WHERE no reply within 7 days
- `pipeline_queue`: count of unprocessed pages

### Layout
```
┌──────────────────────────────────────────────────────┐
│  ANNOTATION QUEUE                                    │
│  ─────────────────────────────────────────────────  │
│  NEEDS HUMAN REVIEW (14 pages)                       │
│  ● folder 02-003 p.8 — OCR confidence < 70%  [→]   │
│  ● folder 09-001 p.42 — unclear handwriting  [→]   │
│  ...                                                 │
│                                                      │
│  AI ENTITY SUGGESTIONS (247 unconfirmed)            │
│  [Review in batch] — shows accept/reject UI         │
│                                                      │
│  OPEN QUERIES IN ANNOTATIONS (3)                    │
│  ● "Is this 'Thomas' or 'Thomas the Apostle'?" →   │
│                                                      │
│  AI PIPELINE: 89 pages pending processing           │
│  [View pipeline status →]                           │
└──────────────────────────────────────────────────────┘
```

### Likely Filters
- Queue type: all / review only / AI suggestions only / open queries
- Workset filter
- Sort: oldest first / newest / most urgent (unclear OCR)

### Likely Interactions
- Click item → ManuscriptSplitView with review mode active
- "Batch review AI suggestions" → carousel UI for fast accept/reject
- Bulk mark as reviewed (for trusted AI outputs)

---

## View 9: Pipeline Status

**Purpose:** Monitor and control the AI processing pipeline (OCR → transcription → NER → entity linking). Answers: "What is the AI doing? Did anything fail? What's been processed today?"

**Maps to Zebrapedia:** No equivalent (Zebrapedia uses human crowdsourcing, not an AI pipeline).

**Priority:** P2

### Core Data Needed
- `manuscript_pages` status distribution
- `project_stats` pct values
- Pipeline run logs (separate log table or log file)
- Error log for failed pages

### Layout
```
┌──────────────────────────────────────────────────────┐
│  AI PIPELINE STATUS                                  │
│                                                      │
│  CORPUS COVERAGE                                     │
│  ████████████████░░░░░░░░ 2,847/8,000 pages         │
│  Unprocessed:  5,153  ● Queued now: 89              │
│  OCR raw:        423  ● Processing: 12              │
│  AI transcribed: 847  ● Failed:      4              │
│  AI tagged:    1,234  ● Complete:  1,342             │
│  Human reviewed: 342                                 │
│                                                      │
│  PROCESSING RATE: ~45 pages/hour                    │
│  ETA full corpus: ~142 hours                        │
│                                                      │
│  RECENT RUNS                                         │
│  ● 2026-03-08 14:32 — 89 pages processed            │
│  ● 2026-03-08 10:15 — 112 pages, 4 errors           │
│                                                      │
│  ERRORS (4)                                          │
│  ● folder-05 p.33 — OCR failed: image too dark [↻]│
│  ...                                                 │
│                                                      │
│  [Run Pipeline Now] [Configure] [Clear Errors]      │
└──────────────────────────────────────────────────────┘
```

### Likely Interactions
- Retry failed pages (individual or bulk)
- Pause/resume pipeline
- Configure: OCR model, NER model, chunk size, confidence threshold
- View detailed log for any run
- Force re-process a specific page

---

## View 10: Collaborator Activity Log

**Purpose:** Audit trail of all contributions — human and AI. Answers: "What changed recently? Who did what? What did the AI pipeline add this week?"

**Maps to Zebrapedia:** The volunteer metrics dashboard (auth-gated in FTP).

**Priority:** P3 for single-user; P2 for multi-user

### Core Data Needed
- `revisions`: recent edits by user
- `entity_mentions` by created_at and user_id: recent human confirmations
- `annotations`: recent scholar annotations
- `status_log`: recent status changes
- `users`: names for display

### Layout
```
┌──────────────────────────────────────────────────────┐
│  ACTIVITY LOG                  [Last 7 days ▼]       │
│                                                      │
│  TODAY (Mar 8, 2026)                                │
│  14:47 AI Pipeline  — Tagged 89 pages (Folder 09)  │
│  13:22 [Scholar]    — Annotated folder-02 p.7      │
│  13:18 [Scholar]    — Confirmed 14 entity mentions  │
│  11:05 AI Pipeline  — Transcribed 34 pages          │
│                                                      │
│  YESTERDAY                                          │
│  16:30 [Scholar]    — Edited subject: 'Thomas'      │
│  14:12 AI Pipeline  — Processed Folder 05 (112 pp.) │
│                                                      │
│  CONTRIBUTOR SUMMARY (This Month)                    │
│  [Scholar]:  247 mentions confirmed, 34 annotations │
│  AI Agent:   2,847 pages processed, 18,432 mentions  │
└──────────────────────────────────────────────────────┘
```

### Likely Filters
- Time range: today / this week / this month / all time
- Actor filter: human / AI / specific user
- Action type: transcription / entity tagging / annotation / status change

---

## Cross-Cutting UX Notes

### Navigation Model
- Persistent left sidebar: Project → Worksets → [active workset] → [active page]
- Breadcrumb trail: Project > Workset > Work > Page
- Global search bar: full-text search across transcriptions + FTS subjects

### AI Confidence Indicators
- Use color-coded badges: green (human-confirmed, ≥0.95), yellow (AI-suggested, 0.6–0.95), red (uncertain, <0.6)
- Never show AI suggestions without a visual distinction from human-confirmed data

### Keyboard Navigation
- ← → for prev/next page in ManuscriptSplitView
- J/K for next/prev annotation in Evidence Packet
- Ctrl+Enter to accept current AI suggestion in Annotation Queue
- Cmd/Ctrl+/ to open global search

### Data Export (accessible from every view)
- CSV: subject mentions, annotations, transcriptions
- Markdown: evidence packets, subject descriptions
- TEI-XML: full transcription with markup
- JSON: complete work data for programmatic use
- GraphML: subject graph for Gephi/network analysis
