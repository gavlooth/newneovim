#!/usr/bin/env python3
"""Rebuildable local Markdown passage and wiki-link index. Never writes notes."""
import argparse
import contextlib
import fcntl
import hashlib
import json
import logging
import os
from pathlib import Path
import re
import sqlite3
import struct
import sys
import time

LOG = logging.getLogger("memex")
CHUNK_VERSION = 3


def digest(value):
    return hashlib.sha256(value.encode("utf-8")).hexdigest()


def heading_context(title):
    """Use descriptive headings as graph nodes, excluding bare dates and prompts."""
    title = re.sub(r"^\d{4}-\d{2}-\d{2}(?:\s+\d{2}:\d{2})?\s*", "", title)
    title = re.sub(r"^\d{2}:\d{2}\s*[—–:-]?\s*", "", title)
    title = re.sub(r"^Reading note\s*[-–—]?\s*", "", title, flags=re.IGNORECASE)
    return title.strip(" -–—: ") if re.search(r"[^\W\d_]", title) else ""


def passages(text, fallback):
    """Paragraph-sized passages with heading context and original line positions."""
    result, pending, headings = [], [], []
    start, fence = 1, None

    def flush(end):
        nonlocal pending
        body = "\n".join(pending).strip()
        if body:
            title = " / ".join(item[1] for item in headings) or fallback
            context = next(((line, heading_context(name)) for _, name, line in reversed(headings)
                            if heading_context(name)), (None, ""))
            result.append(dict(line=start, end_line=end, title=title, text=body,
                               embed_text=title + "\n\n" + body,
                               context_line=context[0], context_title=context[1]))
        pending = []

    lines = text.splitlines()
    for number, line in enumerate(lines, 1):
        marker = re.match(r"^\s{0,3}(`{3,}|~{3,})", line)
        if marker:
            if fence is None:
                if pending:
                    flush(number - 1)
                fence = marker[1]
            elif marker[1][0] == fence[0] and len(marker[1]) >= len(fence):
                fence = None
        heading = None if fence or marker else re.match(r"^(#{1,6})\s+(.+?)\s*#*\s*$", line)
        if heading:
            flush(number - 1)
            level = len(heading[1])
            while headings and headings[-1][0] >= level:
                headings.pop()
            headings.append((level, heading[2], number))
            continue
        if not fence and re.fullmatch(r"\s{0,3}(?:-{3,}|\*{3,}|_{3,})\s*", line):
            flush(number - 1)
            # A new idea keeps the day heading, but not a previous idea's hint.
            headings = [item for item in headings if item[0] < 3]
            continue
        if not line.strip() and not fence:
            flush(number - 1)
            continue
        if not pending:
            start = number
        # Never cut a fenced block. Ordinary oversized paragraphs split at lines.
        if pending and not fence and not marker and sum(map(len, pending)) + len(line) > 1800:
            flush(number - 1)
            start = number
        if len(line) > 1800 and not fence and not marker:
            flush(number - 1)
            for offset in range(0, len(line), 1800):
                start = number
                pending = [line[offset:offset + 1800]]
                flush(number)
        else:
            pending.append(line)
    flush(len(lines))
    return result


def wiki_links(text):
    fence = None
    for number, line in enumerate(text.splitlines(), 1):
        marker = re.match(r"^\s{0,3}(`{3,}|~{3,})", line)
        if marker:
            if fence is None:
                fence = marker[1]
            elif marker[1][0] == fence[0] and len(marker[1]) >= len(fence):
                fence = None
            continue
        if fence:
            continue
        line = re.sub(r"(`+).*?\1", "", line)
        for match in re.finditer(r"(?<!\\)\[\[([^]\n]+)\]\]", line):
            target = match[1].split("|", 1)[0].split("#", 1)[0].strip()
            if target:
                yield number, target


class LocalEmbedder:
    def __init__(self, config):
        self.config = config
        self.model = None

    def load(self):
        if self.model is None:
            from fastembed import TextEmbedding
            # Setup downloads the public model separately. Runtime is offline.
            os.environ["HF_HUB_OFFLINE"] = "1"
            self.model = TextEmbedding(model_name=self.config["model_name"],
                                       cache_dir=self.config["cache_dir"],
                                       local_files_only=True, threads=2, cuda=False)
            from tokenizers import Tokenizer
            original = self.model.model.tokenizer
            self.max_tokens = original.truncation["max_length"] if original.truncation else 128
            self.tokenizer = Tokenizer.from_str(original.to_str())
            self.tokenizer.no_truncation()
            self.tokenizer.no_padding()

    def token_count(self, text):
        self.load()
        return len(self.tokenizer.encode(text).ids)

    def embed(self, texts):
        self.load()
        # Bound transformer activations during a full notebook rebuild.
        return [list(map(float, row)) for row in self.model.embed(texts, batch_size=16)]


def token_passages(text, fallback, embedder):
    """Fit actual tokenizer budget, including title; preserve source coordinates."""
    base = passages(text, fallback)
    if not base:
        return []
    embedder.token_count("")  # Lazy model initialization supplies max_tokens.
    budget = embedder.max_tokens
    output = []
    for chunk in base:
        title = chunk["title"]
        while embedder.token_count(title) > min(32, budget // 3):
            title = title[:max(1, len(title) * 3 // 4)]
        prefix = title + "\n\n"
        body, offset = chunk["text"], 0
        while offset < len(body):
            rest = body[offset:]
            low, high = 1, len(rest)
            while low < high:
                middle = (low + high + 1) // 2
                if embedder.token_count(prefix + rest[:middle]) <= budget:
                    low = middle
                else:
                    high = middle - 1
            length = low
            if length < len(rest):
                boundary = max(rest.rfind("\n", length // 2, length), rest.rfind(" ", length // 2, length))
                if boundary > 0:
                    length = boundary + 1
            snippet = rest[:length]
            line = chunk["line"] + body[:offset].count("\n")
            end_line = line + snippet.rstrip("\n").count("\n")
            if snippet.strip():
                output.append(dict(line=line, end_line=end_line, title=chunk["title"],
                                   text=snippet.strip(), embed_text=prefix + snippet.strip(),
                                   context_line=chunk["context_line"], context_title=chunk["context_title"]))
            offset += length
    return output


@contextlib.contextmanager
def index_lock(path, timeout=90):
    with open(path, "a") as handle:
        deadline = time.monotonic() + timeout
        while True:
            try:
                fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() >= deadline:
                    raise RuntimeError("Note index is busy; try again shortly")
                time.sleep(0.1)
        try:
            yield
        finally:
            fcntl.flock(handle, fcntl.LOCK_UN)


class Index:
    def __init__(self, config, embedder=None):
        self.root = Path(config["notes_dir"]).expanduser().resolve()
        self.signature = config["model_name"] + ":passages-" + str(CHUNK_VERSION)
        self.embedder = embedder or LocalEmbedder(config)
        data = Path(config["data_dir"]).expanduser()
        data.mkdir(parents=True, exist_ok=True, mode=0o700)
        self.db_path = data / ("notes-" + digest(str(self.root))[:20] + ".sqlite3")
        self.lock_path = str(self.db_path) + ".lock"
        self.db = sqlite3.connect(self.db_path, timeout=90)
        os.chmod(self.db_path, 0o600)
        self.db.row_factory = sqlite3.Row
        import sqlite_vec
        self.db.enable_load_extension(True)
        try:
            sqlite_vec.load(self.db)
        finally:
            self.db.enable_load_extension(False)
        self.db.executescript("""
            CREATE TABLE IF NOT EXISTS metadata (key TEXT PRIMARY KEY, value TEXT);
            CREATE TABLE IF NOT EXISTS files (path TEXT PRIMARY KEY, hash TEXT,
                                            mtime_ns INTEGER, size INTEGER, text TEXT);
            CREATE TABLE IF NOT EXISTS chunks (
              id INTEGER PRIMARY KEY, file TEXT, line INTEGER, end_line INTEGER,
              title TEXT, text TEXT, hash TEXT, embedding BLOB);
            CREATE INDEX IF NOT EXISTS chunks_file ON chunks(file);
            CREATE TABLE IF NOT EXISTS contexts (
              file TEXT, line INTEGER, title TEXT, hash TEXT, embedding BLOB,
              PRIMARY KEY(file,line));
            CREATE TABLE IF NOT EXISTS edges (source TEXT, line INTEGER, target TEXT,
                                            destination TEXT, ambiguous INTEGER);
            CREATE INDEX IF NOT EXISTS edges_destination ON edges(destination);
        """)
        if "context_line" not in {row[1] for row in self.db.execute("PRAGMA table_info(chunks)")}:
            self.db.execute("ALTER TABLE chunks ADD COLUMN context_line INTEGER")

    def scan(self):
        if not self.root.is_dir():
            raise RuntimeError("Notes directory unavailable: " + str(self.root))
        found, stats = {}, {}
        cached = {row["path"]: row for row in self.db.execute("SELECT * FROM files")}

        def walk(directory):
            with os.scandir(directory) as entries:
                for entry in entries:
                    if entry.name.startswith(".") or entry.is_symlink():
                        continue
                    if entry.is_dir(follow_symlinks=False):
                        walk(Path(entry.path))
                    elif entry.is_file(follow_symlinks=False) and entry.name.lower().endswith(".md"):
                        path = Path(entry.path)
                        resolved = path.resolve(strict=True)
                        if not resolved.is_relative_to(self.root):
                            raise RuntimeError("Note path escaped root during indexing")
                        relative = str(path.relative_to(self.root))
                        stat = entry.stat(follow_symlinks=False)
                        stats[relative] = (stat.st_mtime_ns, stat.st_size)
                        previous = cached.get(relative)
                        if previous and (previous["mtime_ns"], previous["size"]) == stats[relative]:
                            found[relative] = previous["text"]
                        else:
                            found[relative] = path.read_text(encoding="utf-8")

        walk(self.root)
        if not found and self.db.execute("SELECT count(*) FROM files").fetchone()[0]:
            raise RuntimeError("Notes directory is empty; preserving the existing index in case it is unmounted")
        return found, stats

    @staticmethod
    def pack(vector):
        return struct.pack("<" + "f" * len(vector), *vector)

    def refresh(self):
        with index_lock(self.lock_path):
            contents, stats = self.scan()  # All reads must succeed before any changes.
            old = dict(self.db.execute("SELECT path, hash FROM files"))
            signature = self.db.execute("SELECT value FROM metadata WHERE key='signature'").fetchone()
            rebuild = not signature or signature[0] != self.signature
            changed = {p: text for p, text in contents.items() if rebuild or old.get(p) != digest(text)}
            deleted = set(old) - set(contents)
            if not changed and not deleted and not rebuild:
                with self.db:
                    self.db.executemany("UPDATE files SET mtime_ns=?,size=? WHERE path=?",
                                        [(mtime, size, path) for path, (mtime, size) in stats.items()])
                return self.status(changed_files=0)
            cache = {} if rebuild else dict(self.db.execute(
                "SELECT hash,embedding FROM chunks UNION SELECT hash,embedding FROM contexts"))
            chunks, contexts, missing = {}, {}, {}
            for path, body in changed.items():
                chunks[path] = token_passages(body, Path(path).stem, self.embedder)
                contexts[path] = {}
                for chunk in chunks[path]:
                    chunk["hash"] = digest(chunk["embed_text"])
                    if chunk["hash"] not in cache:
                        missing[chunk["hash"]] = chunk["embed_text"]
                    if chunk["context_line"] is not None:
                        contexts[path][chunk["context_line"]] = chunk["context_title"]
                for line, title in contexts[path].items():
                    key = digest(title)
                    if key not in cache:
                        missing[key] = title
            LOG.info("Indexing %d changed notes, %d deleted notes, %d new passages", len(changed), len(deleted), len(missing))
            if missing:
                vectors = self.embedder.embed(list(missing.values()))
                if len(vectors) != len(missing):
                    raise RuntimeError("Embedding model returned an incomplete batch")
                cache.update((key, self.pack(vector)) for key, vector in zip(missing, vectors))
            # Embedding or scanning failure above leaves the previous committed index intact.
            with self.db:
                self.db.executemany("UPDATE files SET mtime_ns=?,size=? WHERE path=?",
                                    [(mtime, size, path) for path, (mtime, size) in stats.items()])
                for path in set(changed) | deleted:
                    self.db.execute("DELETE FROM chunks WHERE file=?", (path,))
                    self.db.execute("DELETE FROM contexts WHERE file=?", (path,))
                    self.db.execute("DELETE FROM files WHERE path=?", (path,))
                for path, body in changed.items():
                    self.db.execute("INSERT INTO files VALUES (?,?,?,?,?)", (path, digest(body), *stats[path], body))
                    for line, title in contexts[path].items():
                        key = digest(title)
                        self.db.execute("INSERT INTO contexts VALUES (?,?,?,?,?)", (path, line, title, key, cache[key]))
                    for chunk in chunks[path]:
                        self.db.execute("INSERT INTO chunks(file,line,end_line,title,text,hash,embedding,context_line) VALUES (?,?,?,?,?,?,?,?)",
                                        (path, chunk["line"], chunk["end_line"], chunk["title"], chunk["text"], chunk["hash"], cache[chunk["hash"]], chunk["context_line"]))
                self.db.execute("DELETE FROM edges")
                stems = {}
                paths = {}
                for path in contents:
                    stems.setdefault(Path(path).stem, []).append(path)
                    paths[str(Path(path).with_suffix(""))] = path
                for source, body in contents.items():
                    for line, raw in wiki_links(body):
                        target = raw[:-3] if raw.lower().endswith(".md") else raw
                        if "/" in target:
                            local = os.path.normpath(str(Path(source).parent / target))
                            matches = [paths[target]] if target in paths else ([paths[local]] if local in paths else [])
                        else:
                            matches = stems.get(target, [])
                        for destination in matches or [None]:
                            self.db.execute("INSERT INTO edges VALUES (?,?,?,?,?)", (source, line, raw, destination, int(len(matches) > 1)))
                self.db.execute("INSERT OR REPLACE INTO metadata VALUES ('signature',?)", (self.signature,))
                self.db.execute("INSERT OR REPLACE INTO metadata VALUES ('updated_at',?)", (str(int(time.time())),))
            return self.status(changed_files=len(changed), deleted_files=len(deleted), embedded_passages=len(missing))

    def status(self, **extra):
        meta = dict(self.db.execute("SELECT key,value FROM metadata"))
        return dict(notes_dir=str(self.root), database=str(self.db_path),
                    files=self.db.execute("SELECT count(*) FROM files").fetchone()[0],
                    passages=self.db.execute("SELECT count(*) FROM chunks").fetchone()[0],
                    contexts=self.db.execute("SELECT count(*) FROM contexts").fetchone()[0],
                    links=self.db.execute("SELECT count(*) FROM edges").fetchone()[0],
                    unresolved_links=self.db.execute("SELECT count(*) FROM edges WHERE destination IS NULL").fetchone()[0],
                    ambiguous_links=self.db.execute("SELECT count(*) FROM (SELECT DISTINCT source,line,target FROM edges WHERE ambiguous=1)").fetchone()[0],
                    updated_at=int(meta.get("updated_at", "0")), model_signature=meta.get("signature"), **extra)

    def relative(self, file):
        path = Path(file).expanduser().resolve()
        if not path.is_relative_to(self.root):
            raise ValueError("File is outside the notes directory")
        return str(path.relative_to(self.root))

    def search(self, query, limit=20, exclude=None):
        if not query.strip():
            raise ValueError("Search query is empty")
        if not self.db.execute("SELECT 1 FROM chunks LIMIT 1").fetchone():
            return []
        vector = self.pack(self.embedder.embed([query])[0])
        sql = "SELECT *, vec_distance_cosine(embedding, ?) AS distance FROM chunks"
        params = [vector]
        if exclude:
            sql += " WHERE NOT(file=? AND line<=? AND end_line>=?)"
            params.extend([exclude[0], exclude[2], exclude[1]])
        sql += " ORDER BY distance, file, line LIMIT ?"
        params.append(limit)
        ranked = {}

        def add(row, score):
            key = (row["file"], row["line"], row["end_line"])
            if key not in ranked or score > ranked[key]["score"]:
                ranked[key] = dict(file=str(self.root / row["file"]), line=row["line"],
                                   end_line=row["end_line"], title=row["title"], text=row["text"],
                                   kind="semantic", score=score)

        for row in self.db.execute(sql, params):
            add(row, 1.0 - row["distance"])

        # Headings are small graph nodes. Follow the best heading matches to
        # their passages, then rank those passages by their own meaning too.
        headings = self.db.execute(
            "SELECT file,line,vec_distance_cosine(embedding, ?) AS distance "
            "FROM contexts ORDER BY distance,file,line LIMIT ?", (vector, min(8, limit)))
        for heading in headings:
            section_sql = ("SELECT *,vec_distance_cosine(embedding, ?) AS distance FROM chunks "
                           "WHERE file=? AND context_line=?")
            section_params = [vector, heading["file"], heading["line"]]
            if exclude:
                section_sql += " AND NOT(file=? AND line<=? AND end_line>=?)"
                section_params.extend([exclude[0], exclude[2], exclude[1]])
            section_sql += " ORDER BY distance,line LIMIT 5"
            for row in self.db.execute(section_sql, section_params):
                add(row, 1.0 - (0.75 * row["distance"] + 0.25 * heading["distance"]))

        return sorted(ranked.values(), key=lambda item: (-item["score"], item["file"], item["line"]))[:limit]

    def related(self, file, line, text=None, limit=20):
        relative = self.relative(file)
        if text is None:
            text = (self.root / relative).read_text(encoding="utf-8")
        chunks = token_passages(text, Path(relative).stem, self.embedder)
        if not chunks:
            return []
        chunk = min(chunks, key=lambda c: 0 if c["line"] <= line <= c["end_line"] else min(abs(c["line"]-line), abs(c["end_line"]-line)))
        return self.search(chunk["embed_text"], limit, (relative, chunk["line"], chunk["end_line"]))

    def links(self, file, limit=100):
        relative = self.relative(file)
        result = []
        rows = self.db.execute("SELECT * FROM edges WHERE source=? OR destination=? ORDER BY source,line,target,destination", (relative, relative))
        for row in rows:
            if row["source"] == relative and row["destination"]:
                result.append(dict(file=str(self.root / row["destination"]), line=1, end_line=1,
                                   title=row["target"], text="[["+row["target"]+"]] at line "+str(row["line"]),
                                   kind="outgoing", source_line=row["line"], ambiguous=bool(row["ambiguous"])))
            if row["destination"] == relative:
                result.append(dict(file=str(self.root / row["source"]), line=row["line"], end_line=row["line"],
                                   title=Path(row["source"]).stem, text="[["+row["target"]+"]]", kind="backlink",
                                   ambiguous=bool(row["ambiguous"])))
        return result[:limit]


def configuration(notes_dir=None):
    config = dict(notes_dir="~/notes", data_dir="~/.local/share/memex",
                  model_name="BAAI/bge-small-en-v1.5", cache_dir="~/.cache/memex/models")
    path = Path(os.environ.get("MEMEX_CONFIG", "~/.config/memex/config.json")).expanduser()
    if path.exists():
        config.update(json.loads(path.read_text()))
    config["notes_dir"] = notes_dir or os.environ.get("MEMEX_NOTES_DIR") or config["notes_dir"]
    config["cache_dir"] = str(Path(config["cache_dir"]).expanduser())
    return config


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--notes-dir")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("index")
    sub.add_parser("status")
    search = sub.add_parser("search")
    search.add_argument("--query", required=True)
    related = sub.add_parser("related")
    related.add_argument("--file", required=True)
    related.add_argument("--line", type=int, default=1)
    related.add_argument("--text-stdin", action="store_true")
    links = sub.add_parser("links")
    links.add_argument("--file", required=True)
    for command in (search, related, links):
        command.add_argument("--limit", type=int, default=100 if command is links else 20)
    args = parser.parse_args()
    logging.basicConfig(level=logging.INFO, format="%(levelname)s memex: %(message)s")
    try:
        index = Index(configuration(args.notes_dir))
        if args.command == "status":
            result = index.status()
        else:
            result = index.refresh()
            limit = max(1, min(getattr(args, "limit", 20), 200))
            if args.command == "search":
                result["items"] = index.search(args.query, limit)
            elif args.command == "related":
                result["items"] = index.related(args.file, args.line, sys.stdin.read() if args.text_stdin else None, limit)
            elif args.command == "links":
                result["items"] = index.links(args.file, limit)
        print(json.dumps(result, ensure_ascii=False))
        return 0
    except Exception as error:
        LOG.error("%s", error)
        print(json.dumps({"error": str(error)}))
        return 1


if __name__ == "__main__":
    sys.exit(main())
