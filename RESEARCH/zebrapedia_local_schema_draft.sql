-- =============================================================================
-- ZEBRAPEDIA-INSPIRED LOCAL SCHEMA
-- First-pass SQLite schema for a local-first AI-assisted Exegesis workbench
-- Derived from: Zebrapedia / FromThePage site audit (2026-03-08)
-- Design principles:
--   1. Local-first: everything in SQLite; no external dependencies for core data
--   2. AI-assisted: entity_mentions and chunks support LLM pipeline integration
--   3. Research-oriented: backlink aggregation, graph edges, evidence packets
--   4. Multi-corpus: projects table allows extension beyond the Exegesis
--   5. Export-ready: all tables have stable IDs and clean foreign keys
-- =============================================================================

PRAGMA journal_mode = WAL;
PRAGMA foreign_keys = ON;

-- =============================================================================
-- CORE HIERARCHY: projects → worksets → works → manuscript_pages
-- =============================================================================

CREATE TABLE IF NOT EXISTS projects (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    slug        TEXT NOT NULL UNIQUE,          -- e.g. 'exegesis', 'exegesis-ii'
    name        TEXT NOT NULL,                 -- display name
    description TEXT,                          -- markdown / rich text
    source_url  TEXT,                          -- original FromThePage URL if migrated
    owner       TEXT DEFAULT 'local',          -- for multi-user extension
    lang        TEXT DEFAULT 'en',
    settings    TEXT DEFAULT '{}',             -- JSON blob for project-level config
    created_at  TEXT DEFAULT (datetime('now')),
    updated_at  TEXT DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS worksets (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    project_id      INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    slug            TEXT NOT NULL,             -- e.g. 'pkd-folder-09'
    name            TEXT NOT NULL,             -- e.g. 'Folder 09'
    description     TEXT,
    display_order   INTEGER DEFAULT 0,
    date_range_start TEXT,                     -- approximate date of earliest page
    date_range_end   TEXT,                     -- approximate date of latest page
    physical_folder  TEXT,                     -- original archive folder reference
    created_at      TEXT DEFAULT (datetime('now')),
    UNIQUE(project_id, slug)
);

CREATE INDEX IF NOT EXISTS idx_worksets_project ON worksets(project_id, display_order);

CREATE TABLE IF NOT EXISTS works (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    workset_id      INTEGER NOT NULL REFERENCES worksets(id) ON DELETE CASCADE,
    slug            TEXT NOT NULL,
    title           TEXT NOT NULL,             -- e.g. 'folder 53 - 023'
    description     TEXT,
    display_order   INTEGER DEFAULT 0,
    page_count      INTEGER DEFAULT 0,
    dc_source       TEXT,                      -- IIIF source URI if imported
    metadata        TEXT DEFAULT '{}',         -- JSON: any extra descriptive metadata
    created_at      TEXT DEFAULT (datetime('now')),
    UNIQUE(workset_id, slug)
);

CREATE INDEX IF NOT EXISTS idx_works_workset ON works(workset_id, display_order);

CREATE TABLE IF NOT EXISTS manuscript_pages (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    work_id         INTEGER NOT NULL REFERENCES works(id) ON DELETE CASCADE,
    position        INTEGER NOT NULL,          -- 1-based sequence within the work
    image_url       TEXT,                      -- local file path or IIIF image URL
    image_width     INTEGER,
    image_height    INTEGER,
    thumbnail_url   TEXT,
    date_tag        TEXT,                      -- parsed date from Dick's entries (e.g. '1974-02')
    date_tag_approx INTEGER DEFAULT 0,         -- 1 = approximate / inferred
    -- Status state machine:
    -- unprocessed → ocr_raw → ai_transcribed → ai_tagged →
    -- needs_human_review → human_reviewed → scholar_annotated → marked_blank
    status          TEXT DEFAULT 'unprocessed'
                        CHECK(status IN (
                            'unprocessed', 'ocr_raw', 'ai_transcribed', 'ai_tagged',
                            'needs_human_review', 'human_reviewed',
                            'scholar_annotated', 'marked_blank'
                        )),
    has_subject_tags   INTEGER DEFAULT 0,      -- 1 = has linked entity_mentions
    has_annotation     INTEGER DEFAULT 0,      -- 1 = has scholar annotations
    has_translation    INTEGER DEFAULT 0,      -- for multilingual corpora
    review_reason      TEXT,                   -- why it needs review (if applicable)
    created_at      TEXT DEFAULT (datetime('now')),
    updated_at      TEXT DEFAULT (datetime('now')),
    UNIQUE(work_id, position)
);

CREATE INDEX IF NOT EXISTS idx_pages_work        ON manuscript_pages(work_id, position);
CREATE INDEX IF NOT EXISTS idx_pages_status      ON manuscript_pages(status);
CREATE INDEX IF NOT EXISTS idx_pages_date        ON manuscript_pages(date_tag);

-- =============================================================================
-- TRANSCRIPTIONS AND VERSION HISTORY
-- =============================================================================

CREATE TABLE IF NOT EXISTS transcriptions (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    page_id             INTEGER NOT NULL UNIQUE REFERENCES manuscript_pages(id) ON DELETE CASCADE,
    -- Multiple format representations derived from the same source
    content_raw         TEXT,                  -- raw OCR output before any editing
    content_wiki        TEXT,                  -- wiki markup: [[Subject|verbatim]] syntax
    content_plaintext   TEXT,                  -- plain text, no markup
    content_emended     TEXT,                  -- canonical names substituted for verbatim forms
    content_html        TEXT,                  -- rendered HTML with hyperlinked subjects
    content_tei         TEXT,                  -- TEI-XML P5 snippet (rs elements for subjects)
    source              TEXT DEFAULT 'human'   -- 'human', 'ocr', 'ai_claude', 'ai_tesseract'
                            CHECK(source IN ('human', 'ocr', 'ai_claude', 'ai_other', 'imported')),
    confidence          REAL,                  -- 0.0-1.0; AI confidence if source != human
    word_count          INTEGER,
    version             INTEGER DEFAULT 1,
    created_at          TEXT DEFAULT (datetime('now')),
    updated_at          TEXT DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS revisions (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    page_id         INTEGER NOT NULL REFERENCES manuscript_pages(id) ON DELETE CASCADE,
    transcription_id INTEGER REFERENCES transcriptions(id),
    content_wiki    TEXT NOT NULL,             -- snapshot of content_wiki at this revision
    user_id         INTEGER REFERENCES users(id),
    source          TEXT DEFAULT 'human',
    edit_summary    TEXT,
    created_at      TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_revisions_page ON revisions(page_id, created_at DESC);

-- =============================================================================
-- SUBJECT TAXONOMY: categories (hierarchical) + subjects + aliases
-- =============================================================================

CREATE TABLE IF NOT EXISTS categories (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    project_id      INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    name            TEXT NOT NULL,
    parent_id       INTEGER REFERENCES categories(id),  -- NULL = root category
    depth           INTEGER DEFAULT 0,         -- 0 = root; computed on insert
    gis_enabled     INTEGER DEFAULT 0,         -- 1 = lat/lng meaningful for subjects here
    display_order   INTEGER DEFAULT 0,
    color_hex       TEXT,                      -- optional UI color coding per category
    icon            TEXT,                      -- optional emoji/icon identifier
    UNIQUE(project_id, parent_id, name)
);

CREATE INDEX IF NOT EXISTS idx_categories_parent  ON categories(parent_id);
CREATE INDEX IF NOT EXISTS idx_categories_project ON categories(project_id);

CREATE TABLE IF NOT EXISTS subjects (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    project_id      INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    name            TEXT NOT NULL,             -- canonical form
    description     TEXT,                      -- markdown wiki article
    -- Category assignment (primary; many-to-many via subject_categories)
    category_id     INTEGER REFERENCES categories(id),
    -- GIS (for Place subjects)
    lat             REAL,
    lng             REAL,
    -- External authority file link
    uri             TEXT,                      -- Wikidata/VIAF/LoC URI
    uri_type        TEXT,                      -- 'wikidata', 'viaf', 'loc', 'other'
    -- Computed statistics (updated by trigger or job)
    mention_count   INTEGER DEFAULT 0,
    workset_count   INTEGER DEFAULT 0,         -- how many worksets mention this subject
    -- AI-generated metadata
    ai_description  TEXT,                      -- LLM-generated description (draft)
    ai_generated_at TEXT,
    -- Curation state
    is_stub         INTEGER DEFAULT 1,         -- 1 = needs a human-written description
    is_deprecated   INTEGER DEFAULT 0,         -- 1 = merged into another subject
    merged_into_id  INTEGER REFERENCES subjects(id),
    created_at      TEXT DEFAULT (datetime('now')),
    updated_at      TEXT DEFAULT (datetime('now')),
    UNIQUE(project_id, name)
);

CREATE INDEX IF NOT EXISTS idx_subjects_category   ON subjects(category_id);
CREATE INDEX IF NOT EXISTS idx_subjects_project    ON subjects(project_id);
CREATE INDEX IF NOT EXISTS idx_subjects_mentions   ON subjects(mention_count DESC);

-- Many-to-many: subjects can belong to multiple categories
CREATE TABLE IF NOT EXISTS subject_categories (
    subject_id  INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    category_id INTEGER NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
    is_primary  INTEGER DEFAULT 0,             -- 1 = the primary display category
    PRIMARY KEY (subject_id, category_id)
);

CREATE TABLE IF NOT EXISTS subject_aliases (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    subject_id  INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    alias_text  TEXT NOT NULL,                 -- verbatim form found in text
    alias_type  TEXT DEFAULT 'variant'
                    CHECK(alias_type IN ('variant', 'abbreviation', 'misspelling', 'alternate_name')),
    occurrence_count INTEGER DEFAULT 1,
    created_at  TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_aliases_subject ON subject_aliases(subject_id);
CREATE INDEX IF NOT EXISTS idx_aliases_text    ON subject_aliases(alias_text);

-- =============================================================================
-- ENTITY MENTIONS: the core join table between subjects and pages
-- =============================================================================

CREATE TABLE IF NOT EXISTS entity_mentions (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    subject_id      INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    page_id         INTEGER NOT NULL REFERENCES manuscript_pages(id) ON DELETE CASCADE,
    -- Denormalized for fast filtering (avoids joins in hot queries)
    work_id         INTEGER NOT NULL REFERENCES works(id),
    workset_id      INTEGER NOT NULL REFERENCES worksets(id),
    -- The verbatim form used in this passage
    verbatim_text   TEXT,
    -- Position within transcription (character offsets)
    start_offset    INTEGER,
    end_offset      INTEGER,
    -- Source and confidence
    source          TEXT DEFAULT 'human'
                        CHECK(source IN ('human', 'wiki_markup', 'ai_ner', 'ai_suggested', 'imported')),
    confidence      REAL DEFAULT 1.0,          -- 0.0-1.0; 1.0 for human-confirmed
    -- Review state
    reviewed        INTEGER DEFAULT 0,         -- 1 = human has confirmed this mention
    reviewed_by     INTEGER REFERENCES users(id),
    reviewed_at     TEXT,
    created_at      TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_mentions_subject   ON entity_mentions(subject_id);
CREATE INDEX IF NOT EXISTS idx_mentions_page      ON entity_mentions(page_id);
CREATE INDEX IF NOT EXISTS idx_mentions_workset   ON entity_mentions(workset_id);
CREATE INDEX IF NOT EXISTS idx_mentions_source    ON entity_mentions(source, confidence);

-- =============================================================================
-- SUBJECT CO-OCCURRENCE GRAPH EDGES
-- =============================================================================

CREATE TABLE IF NOT EXISTS related_subject_edges (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    subject_a_id        INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    subject_b_id        INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    co_occurrence_count INTEGER DEFAULT 0,     -- how many pages share both subjects
    -- Normalized similarity measures
    jaccard_similarity  REAL,                  -- co_occur / (|A| + |B| - co_occur)
    pmi_score           REAL,                  -- pointwise mutual information
    last_computed_at    TEXT DEFAULT (datetime('now')),
    CHECK (subject_a_id < subject_b_id),       -- enforce canonical ordering
    UNIQUE(subject_a_id, subject_b_id)
);

CREATE INDEX IF NOT EXISTS idx_edges_a ON related_subject_edges(subject_a_id, co_occurrence_count DESC);
CREATE INDEX IF NOT EXISTS idx_edges_b ON related_subject_edges(subject_b_id, co_occurrence_count DESC);

-- =============================================================================
-- TEXT CHUNKS: for vector embedding and semantic search
-- =============================================================================

CREATE TABLE IF NOT EXISTS chunks (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    page_id         INTEGER NOT NULL REFERENCES manuscript_pages(id) ON DELETE CASCADE,
    transcription_id INTEGER REFERENCES transcriptions(id),
    -- Position within page
    chunk_index     INTEGER NOT NULL,          -- 0-based sequence within the page
    start_offset    INTEGER,                   -- char offset in transcription
    end_offset      INTEGER,
    content         TEXT NOT NULL,             -- the actual chunk text (no markup)
    token_count     INTEGER,
    -- Embedding is stored externally (in a separate vector store)
    -- or can be stored as a BLOB if using sqlite-vec extension
    embedding_id    TEXT,                      -- foreign key to vector store record
    embedding_model TEXT,                      -- e.g. 'text-embedding-3-small'
    embedded_at     TEXT,
    created_at      TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_chunks_page  ON chunks(page_id, chunk_index);

-- =============================================================================
-- ANNOTATIONS: scholarly notes on specific text spans
-- =============================================================================

CREATE TABLE IF NOT EXISTS annotations (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    page_id         INTEGER NOT NULL REFERENCES manuscript_pages(id) ON DELETE CASCADE,
    transcription_id INTEGER REFERENCES transcriptions(id),
    -- Text span (nullable: NULL = whole-page annotation)
    start_offset    INTEGER,
    end_offset      INTEGER,
    annotated_text  TEXT,                      -- the text span being annotated (snapshot)
    -- Annotation content
    annotation_type TEXT DEFAULT 'note'
                        CHECK(annotation_type IN ('note', 'gloss', 'correction', 'query', 'cross_ref', 'translation_note')),
    content         TEXT NOT NULL,             -- markdown annotation body
    -- Optional links to subjects or other pages
    linked_subject_id INTEGER REFERENCES subjects(id),
    linked_page_id    INTEGER REFERENCES manuscript_pages(id),
    -- Image region (for annotations anchored to a scan region, not text)
    image_x         INTEGER,
    image_y         INTEGER,
    image_w         INTEGER,
    image_h         INTEGER,
    user_id         INTEGER REFERENCES users(id),
    is_public       INTEGER DEFAULT 1,         -- 0 = private scholar's note
    created_at      TEXT DEFAULT (datetime('now')),
    updated_at      TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_annotations_page    ON annotations(page_id);
CREATE INDEX IF NOT EXISTS idx_annotations_subject ON annotations(linked_subject_id);

-- =============================================================================
-- COMMENTS: discussion threads on pages, subjects, and worksets
-- =============================================================================

CREATE TABLE IF NOT EXISTS comments (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    -- Polymorphic target
    target_type     TEXT NOT NULL
                        CHECK(target_type IN ('page', 'subject', 'workset', 'annotation')),
    target_id       INTEGER NOT NULL,
    -- Thread structure
    parent_id       INTEGER REFERENCES comments(id),  -- NULL = top-level comment
    thread_root_id  INTEGER REFERENCES comments(id),  -- denormalized for fast thread queries
    -- Content
    content         TEXT NOT NULL,             -- markdown
    user_id         INTEGER REFERENCES users(id),
    -- Reactions (stored as JSON for simplicity)
    reactions       TEXT DEFAULT '{}',         -- {"agree": 2, "uncertain": 1, "dispute": 0}
    -- Moderation
    is_hidden       INTEGER DEFAULT 0,
    hidden_reason   TEXT,
    created_at      TEXT DEFAULT (datetime('now')),
    updated_at      TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_comments_target  ON comments(target_type, target_id);
CREATE INDEX IF NOT EXISTS idx_comments_thread  ON comments(thread_root_id, created_at);

-- =============================================================================
-- SOURCE LINKS: external references for subjects
-- =============================================================================

CREATE TABLE IF NOT EXISTS source_links (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    subject_id  INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    uri         TEXT NOT NULL,
    label       TEXT,                          -- human-readable title
    uri_type    TEXT DEFAULT 'other'
                    CHECK(uri_type IN ('wikidata', 'viaf', 'loc', 'familysearch', 'wikipedia', 'doi', 'other')),
    description TEXT,
    created_at  TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_source_links_subject ON source_links(subject_id);

-- =============================================================================
-- REFERENCES / BIBLIOGRAPHY: normalized reference entries
-- =============================================================================

CREATE TABLE IF NOT EXISTS bibliography (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    project_id      INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    -- Bibliographic data (normalized from Dick's citations)
    ref_type        TEXT DEFAULT 'publication'
                        CHECK(ref_type IN ('publication', 'person', 'concept', 'event', 'place', 'quote')),
    title           TEXT,                      -- for publications
    author          TEXT,                      -- for publications
    year            INTEGER,
    publisher       TEXT,
    subject_id      INTEGER REFERENCES subjects(id),  -- if this ref has a subject entry
    canonical_form  TEXT NOT NULL,             -- the canonical citation form PKD uses
    description     TEXT,
    external_uri    TEXT,
    created_at      TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_bibliography_project ON bibliography(project_id);
CREATE INDEX IF NOT EXISTS idx_bibliography_subject ON bibliography(subject_id);

-- =============================================================================
-- USERS AND COLLABORATORS
-- =============================================================================

CREATE TABLE IF NOT EXISTS users (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    username        TEXT NOT NULL UNIQUE,
    display_name    TEXT,
    email           TEXT UNIQUE,
    role            TEXT DEFAULT 'scholar'
                        CHECK(role IN ('owner', 'admin', 'staff', 'scholar', 'volunteer', 'ai_agent')),
    volunteer_hours REAL DEFAULT 0.0,
    created_at      TEXT DEFAULT (datetime('now')),
    last_active_at  TEXT
);

-- =============================================================================
-- STATUS LOG: audit trail for page status transitions
-- =============================================================================

CREATE TABLE IF NOT EXISTS status_log (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    page_id         INTEGER NOT NULL REFERENCES manuscript_pages(id) ON DELETE CASCADE,
    from_status     TEXT,
    to_status       TEXT NOT NULL,
    changed_by      INTEGER REFERENCES users(id),
    changed_by_type TEXT DEFAULT 'human' CHECK(changed_by_type IN ('human', 'ai_pipeline')),
    reason          TEXT,
    created_at      TEXT DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_status_log_page ON status_log(page_id, created_at DESC);

-- =============================================================================
-- PROJECT STATISTICS: materialized view cache
-- =============================================================================

CREATE TABLE IF NOT EXISTS project_stats (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    project_id          INTEGER NOT NULL UNIQUE REFERENCES projects(id),
    total_pages         INTEGER DEFAULT 0,
    pages_unprocessed   INTEGER DEFAULT 0,
    pages_ocr_raw       INTEGER DEFAULT 0,
    pages_ai_transcribed INTEGER DEFAULT 0,
    pages_ai_tagged     INTEGER DEFAULT 0,
    pages_needs_review  INTEGER DEFAULT 0,
    pages_human_reviewed INTEGER DEFAULT 0,
    pages_scholar_annotated INTEGER DEFAULT 0,
    pages_marked_blank  INTEGER DEFAULT 0,
    total_subjects      INTEGER DEFAULT 0,
    total_mentions      INTEGER DEFAULT 0,
    total_annotations   INTEGER DEFAULT 0,
    total_comments      INTEGER DEFAULT 0,
    pct_complete        REAL DEFAULT 0.0,      -- pages_human_reviewed / total_pages
    last_computed_at    TEXT DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS workset_stats (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    workset_id          INTEGER NOT NULL UNIQUE REFERENCES worksets(id),
    total_pages         INTEGER DEFAULT 0,
    pages_reviewed      INTEGER DEFAULT 0,
    pages_processed     INTEGER DEFAULT 0,
    pct_reviewed        REAL DEFAULT 0.0,
    top_subjects        TEXT DEFAULT '[]',     -- JSON array of {subject_id, name, count}
    last_computed_at    TEXT DEFAULT (datetime('now'))
);

-- =============================================================================
-- SEED DATA: Zebrapedia subject taxonomy (categories)
-- =============================================================================

-- Run after project is created with id=1
-- INSERT INTO categories (project_id, name, parent_id, depth, display_order) VALUES
--     (1, 'Characters', NULL, 0, 1),
--     (1, 'VALIS', 1, 1, 1),          -- child of Characters
--     (1, 'Fat', 2, 2, 1),            -- child of VALIS (Horselover Fat)
--     (1, 'Christian References', NULL, 0, 2),
--     (1, 'Condition of Health', NULL, 0, 3),
--     (1, 'Mental', 5, 1, 1),         -- child of Condition of Health
--     (1, 'Physical', 5, 1, 2),
--     (1, 'Family', NULL, 0, 4),
--     (1, 'Mobius', NULL, 0, 5),
--     (1, 'Notable Dates', NULL, 0, 6),
--     (1, 'People', NULL, 0, 7),
--     (1, 'Philosophers', NULL, 0, 8),
--     (1, 'Philosophical Concepts', NULL, 0, 9),
--     (1, 'Places', NULL, 0, 10),
--     (1, 'Politics', NULL, 0, 11),
--     (1, 'Publication', NULL, 0, 12),
--     (1, 'Unknown', NULL, 0, 13),
--     (1, 'Can''t read', 17, 1, 1),   -- child of Unknown
--     (1, 'Spelling', 17, 1, 2),
--     (1, 'Uncategorized', NULL, 0, 14);

-- =============================================================================
-- USEFUL VIEWS
-- =============================================================================

-- Subject with full category path (breadcrumb)
CREATE VIEW IF NOT EXISTS v_subject_category_path AS
WITH RECURSIVE cat_path(id, name, parent_id, depth, path) AS (
    SELECT id, name, parent_id, depth, name AS path
    FROM categories WHERE parent_id IS NULL
    UNION ALL
    SELECT c.id, c.name, c.parent_id, c.depth, cp.path || ' > ' || c.name
    FROM categories c JOIN cat_path cp ON c.parent_id = cp.id
)
SELECT s.id AS subject_id, s.name AS subject_name,
       c.id AS category_id, c.name AS category_name, cp.path AS category_path
FROM subjects s
JOIN categories c ON s.category_id = c.id
JOIN cat_path cp ON cp.id = c.id;

-- All mentions of a subject with full location context
CREATE VIEW IF NOT EXISTS v_subject_mentions_with_context AS
SELECT
    m.id AS mention_id,
    m.subject_id,
    s.name AS subject_name,
    m.verbatim_text,
    m.confidence,
    m.source,
    m.reviewed,
    p.id AS page_id,
    p.position AS page_position,
    p.date_tag,
    p.status AS page_status,
    w.id AS work_id,
    w.title AS work_title,
    ws.id AS workset_id,
    ws.name AS workset_name,
    ws.slug AS workset_slug,
    ws.display_order AS workset_order
FROM entity_mentions m
JOIN subjects s ON m.subject_id = s.id
JOIN manuscript_pages p ON m.page_id = p.id
JOIN works w ON p.work_id = w.id
JOIN worksets ws ON w.workset_id = ws.id;

-- Subject co-occurrence pairs with both subject names
CREATE VIEW IF NOT EXISTS v_subject_graph_edges AS
SELECT
    e.id,
    e.subject_a_id,
    sa.name AS subject_a_name,
    e.subject_b_id,
    sb.name AS subject_b_name,
    e.co_occurrence_count,
    e.jaccard_similarity,
    e.pmi_score
FROM related_subject_edges e
JOIN subjects sa ON e.subject_a_id = sa.id
JOIN subjects sb ON e.subject_b_id = sb.id;

-- Workset overview: top subjects per workset
CREATE VIEW IF NOT EXISTS v_workset_top_subjects AS
SELECT
    ws.id AS workset_id,
    ws.name AS workset_name,
    s.id AS subject_id,
    s.name AS subject_name,
    COUNT(m.id) AS mention_count,
    RANK() OVER (PARTITION BY ws.id ORDER BY COUNT(m.id) DESC) AS rank_in_workset
FROM worksets ws
JOIN entity_mentions m ON m.workset_id = ws.id
JOIN subjects s ON m.subject_id = s.id
GROUP BY ws.id, s.id;

-- Pages that need processing (for AI pipeline queue)
CREATE VIEW IF NOT EXISTS v_pipeline_queue AS
SELECT
    p.id AS page_id,
    p.status,
    p.image_url,
    w.title AS work_title,
    ws.slug AS workset_slug,
    proj.slug AS project_slug
FROM manuscript_pages p
JOIN works w ON p.work_id = w.id
JOIN worksets ws ON w.workset_id = ws.id
JOIN projects proj ON ws.project_id = proj.id
WHERE p.status IN ('unprocessed', 'ocr_raw', 'ai_transcribed')
ORDER BY ws.display_order, w.display_order, p.position;

-- =============================================================================
-- TRIGGERS: maintain updated_at timestamps
-- =============================================================================

CREATE TRIGGER IF NOT EXISTS trg_subjects_updated
AFTER UPDATE ON subjects
BEGIN
    UPDATE subjects SET updated_at = datetime('now') WHERE id = NEW.id;
END;

CREATE TRIGGER IF NOT EXISTS trg_pages_updated
AFTER UPDATE ON manuscript_pages
BEGIN
    UPDATE manuscript_pages SET updated_at = datetime('now') WHERE id = NEW.id;
END;

CREATE TRIGGER IF NOT EXISTS trg_transcriptions_updated
AFTER UPDATE ON transcriptions
BEGIN
    UPDATE transcriptions SET updated_at = datetime('now') WHERE id = NEW.id;
END;

CREATE TRIGGER IF NOT EXISTS trg_annotations_updated
AFTER UPDATE ON annotations
BEGIN
    UPDATE annotations SET updated_at = datetime('now') WHERE id = NEW.id;
END;

-- =============================================================================
-- FULL-TEXT SEARCH INDEX (FTS5)
-- Note: FTS5 requires SQLite compiled with -DSQLITE_ENABLE_FTS5 (standard in
-- Python's sqlite3 since 3.38+, in most OS distributions). If fts5 is
-- unavailable, comment out these blocks and use fts4 instead, or rely solely
-- on the LIKE operator over transcription text columns.
-- =============================================================================

CREATE VIRTUAL TABLE IF NOT EXISTS fts_transcriptions USING fts5(
    content,                -- plain text content of transcription
    page_id UNINDEXED,
    work_id UNINDEXED,
    workset_id UNINDEXED,
    tokenize = 'porter unicode61'
);

CREATE VIRTUAL TABLE IF NOT EXISTS fts_subjects USING fts5(
    name,
    description,
    subject_id UNINDEXED,
    tokenize = 'porter unicode61'
);

CREATE VIRTUAL TABLE IF NOT EXISTS fts_annotations USING fts5(
    content,
    annotation_id UNINDEXED,
    page_id UNINDEXED,
    tokenize = 'porter unicode61'
);
