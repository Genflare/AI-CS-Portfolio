-- CS store schema (SPEC.md 1.1, section 7): numbered migrations.
-- cs.ps1 applies every block whose number is above meta.schema_version, each in one transaction,
-- and records the new number in meta.
-- To change the schema: add a new "-- @migration N" block at the bottom (never edit an old one)
-- and raise $script:CsSchemaVersion in lib\common.ps1 to N.
-- Times: "at" / "*_at" columns are Malaysia time text 'yyyy-MM-dd HH:mm:ss'; "*_utc" is the same instant in UTC.

-- @migration 1
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);

CREATE TABLE roster(
  name TEXT PRIMARY KEY COLLATE NOCASE, kind TEXT, staff TEXT, brand TEXT, folder TEXT, session_id TEXT,
  log_file TEXT, log_order TEXT, cover TEXT, active INTEGER NOT NULL DEFAULT 1);

CREATE TABLE file_seen(
  session TEXT NOT NULL, file TEXT NOT NULL, hash TEXT NOT NULL, seen_at TEXT NOT NULL,
  PRIMARY KEY(session, file));

CREATE TABLE claims(
  id INTEGER PRIMARY KEY AUTOINCREMENT, key TEXT NOT NULL, platform TEXT NOT NULL, customer TEXT NOT NULL,
  shop TEXT, session TEXT NOT NULL, purpose TEXT, created_at TEXT NOT NULL, created_utc TEXT,
  until_at TEXT NOT NULL, released_at TEXT, source TEXT NOT NULL DEFAULT 'tool');
CREATE INDEX claims_live ON claims(key, until_at);
CREATE INDEX claims_recent ON claims(created_at);

CREATE TABLE locks(name TEXT PRIMARY KEY, session TEXT NOT NULL, until_at TEXT NOT NULL, taken_at TEXT);

CREATE TABLE replies(
  id INTEGER PRIMARY KEY AUTOINCREMENT, at TEXT NOT NULL, at_utc TEXT, session TEXT NOT NULL,
  platform TEXT NOT NULL, customer TEXT NOT NULL, shop TEXT, key TEXT NOT NULL, kind TEXT NOT NULL,
  text TEXT NOT NULL, why TEXT, lever TEXT, unread INTEGER NOT NULL DEFAULT 0,
  source TEXT NOT NULL DEFAULT 'tool');
CREATE INDEX replies_session ON replies(session, at);

-- due_at is counted from when the previous step was done (FLOW 6d), so it is rewritten at every step.
CREATE TABLE followups(
  id INTEGER PRIMARY KEY AUTOINCREMENT, session TEXT NOT NULL, key TEXT NOT NULL, platform TEXT NOT NULL,
  customer TEXT NOT NULL, reply_id INTEGER REFERENCES replies(id), step INTEGER NOT NULL,
  due_at TEXT NOT NULL, status TEXT NOT NULL, closed_at TEXT, result TEXT, created_at TEXT,
  source TEXT NOT NULL DEFAULT 'tool');
CREATE INDEX followups_active ON followups(session, status, due_at);

-- outcome 'unparsed' is a marker the importer adds for an approvals.md line it could not read:
-- it stops every run counter of that session (SPEC 5, approval).
CREATE TABLE approvals(
  id INTEGER PRIMARY KEY AUTOINCREMENT, at TEXT NOT NULL, at_utc TEXT, session TEXT NOT NULL,
  platform TEXT NOT NULL, customer TEXT NOT NULL, key TEXT NOT NULL, type TEXT NOT NULL COLLATE NOCASE,
  outcome TEXT NOT NULL, note TEXT, draft TEXT, source TEXT NOT NULL DEFAULT 'tool');
CREATE INDEX approvals_run ON approvals(session, type, at);

CREATE TABLE assignments(
  id INTEGER PRIMARY KEY AUTOINCREMENT, at TEXT NOT NULL, at_utc TEXT, to_session TEXT NOT NULL,
  by_session TEXT, kind TEXT NOT NULL, platform TEXT, customer TEXT, key TEXT, text TEXT,
  handled_at TEXT, handled_note TEXT, source TEXT NOT NULL DEFAULT 'tool');
CREATE INDEX assignments_open ON assignments(to_session, handled_at);

CREATE TABLE questions(
  id INTEGER PRIMARY KEY AUTOINCREMENT, at TEXT NOT NULL, at_utc TEXT, session TEXT NOT NULL,
  platform TEXT NOT NULL, customer TEXT NOT NULL, question TEXT NOT NULL, status TEXT NOT NULL,
  q_number TEXT, answered_at TEXT, answered_by TEXT, answer_note TEXT);

CREATE TABLE events(
  id INTEGER PRIMARY KEY AUTOINCREMENT, at TEXT NOT NULL, at_utc TEXT, session TEXT NOT NULL,
  kind TEXT NOT NULL, summary TEXT, site TEXT, n_new INTEGER, n_sent INTEGER, n_flagged INTEGER,
  source TEXT NOT NULL DEFAULT 'tool');
CREATE INDEX events_session ON events(session, kind, at);

CREATE TABLE crons(
  session TEXT NOT NULL, cron_id TEXT NOT NULL, purpose TEXT, schedule TEXT, recurring INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL, expires_at TEXT, PRIMARY KEY(session, cron_id));

CREATE TABLE backups(
  id INTEGER PRIMARY KEY AUTOINCREMENT, at TEXT NOT NULL, kind TEXT NOT NULL, file TEXT, bytes INTEGER,
  verify_result TEXT);

CREATE TABLE deployed(file TEXT PRIMARY KEY, sha256 TEXT NOT NULL, at TEXT NOT NULL);

-- One row per line of an old file.
-- parsed: 0 = looks like a record but could not be read,
--         1 = read by the importer into the row named by row_table/row_id,
--         2 = appended by this tool itself in WRITE-BOTH (registered when written, so the importer never
--             loads it again and "report diff" can check it is really in the file),
--         3 = not a record (heading, prose, continuation line).
CREATE TABLE import_raw(
  id INTEGER PRIMARY KEY AUTOINCREMENT, session TEXT, file TEXT NOT NULL, line_no INTEGER, hash TEXT NOT NULL,
  text TEXT NOT NULL, parsed INTEGER NOT NULL, row_table TEXT, row_id INTEGER, imported_at TEXT NOT NULL);
CREATE INDEX import_raw_file ON import_raw(file, hash);
CREATE INDEX import_raw_tool ON import_raw(parsed, imported_at);
