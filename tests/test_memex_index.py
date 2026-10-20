"""Isolated backend behavior tests; no user notes or network access."""
import importlib.util
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("memex_index", Path(__file__).parents[1] / "scripts/memex_index.py")
memex = importlib.util.module_from_spec(spec)
spec.loader.exec_module(memex)


class FakeEmbedder:
    max_tokens = 128

    def __init__(self):
        self.calls = []
        self.fail = False

    def token_count(self, text):
        return len(text) // 4 + 2

    def embed(self, texts):
        self.calls.extend(texts)
        if self.fail:
            raise RuntimeError("test embedding failure")
        return [[1.0 + text.lower().count("cache"), 1.0 + text.lower().count("bird"), 0.5] for text in texts]


class IndexTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.base = Path(self.temp.name)
        self.notes = self.base / "notes"
        self.notes.mkdir()
        self.embedder = FakeEmbedder()
        self.config = dict(notes_dir=str(self.notes), data_dir=str(self.base / "data"), model_name="test-model")
        self.index = memex.Index(self.config, self.embedder)

    def tearDown(self):
        self.index.db.close()
        self.temp.cleanup()

    def write(self, path, text):
        target = self.notes / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text)
        return target

    def test_incremental_embeddings_and_stat_cache(self):
        self.write("a.md", "# Cache\n\ncache consistency\n\nbird migration\n")
        first = self.index.refresh()
        self.assertEqual(first["embedded_passages"], 3)
        self.assertEqual(first["contexts"], 1)
        self.embedder.calls.clear()
        with patch.object(Path, "read_text", side_effect=AssertionError("unchanged files must use stat cache")):
            self.assertEqual(self.index.refresh()["changed_files"], 0)
        self.assertEqual(self.embedder.calls, [])
        self.write("a.md", "# Cache\n\ncache consistency\n\nbird migration south\n")
        self.assertEqual(self.index.refresh()["embedded_passages"], 1)

    def test_embedding_failure_preserves_entire_index(self):
        self.write("a.md", "cache")
        self.index.refresh()
        before = list(self.index.db.execute("SELECT * FROM chunks"))
        self.write("a.md", "new thought")
        self.write("b.md", "bird")
        self.embedder.fail = True
        with self.assertRaisesRegex(RuntimeError, "embedding failure"):
            self.index.refresh()
        self.assertEqual([tuple(row) for row in before], [tuple(row) for row in self.index.db.execute("SELECT * FROM chunks")])
        self.assertEqual(self.index.status()["files"], 1)

    def test_passage_lines_titles_and_related(self):
        file = self.write("log/2026-10.md", "# October\n\n## Monday\n\ncache cache\n\n## Tuesday\n\nbird bird\n")
        self.index.refresh()
        rows = self.index.search("cache")
        self.assertEqual(rows[0]["line"], 5)
        self.assertEqual(rows[0]["end_line"], 5)
        self.assertEqual(rows[0]["title"], "October / Monday")
        related = self.index.related(str(file), 5)
        self.assertEqual(len(related), 1)
        self.assertEqual(related[0]["line"], 9)
        self.assertEqual(related[0]["file"], str(file))

    def test_separator_and_manual_hint(self):
        chunks = memex.passages(
            "## 2026-10-12 14:51\n\n### Reading note\n\nFirst idea\n\n---\n\nSecond idea\n\n---\n\n### New topic\n\nThird idea\n",
            "2026-10",
        )
        self.assertEqual([chunk["text"] for chunk in chunks], ["First idea", "Second idea", "Third idea"])
        self.assertEqual([chunk["title"] for chunk in chunks], [
            "2026-10-12 14:51 / Reading note", "2026-10-12 14:51", "2026-10-12 14:51 / New topic",
        ])
        self.assertEqual([chunk["line"] for chunk in chunks], [5, 9, 15])

    def test_heading_graph_and_direct_fallback(self):
        self.write("log/month.md", "## 2026-10-12 14:51\n\nplain bird thought\n\n---\n\n### 16:30 — Reading note - cache\n\ncache idea\n")
        self.write("unheaded.md", "bird migration")
        status = self.index.refresh()
        self.assertEqual(status["contexts"], 1)
        self.assertEqual(list(self.index.db.execute("SELECT file,line,title FROM contexts"))[0]["title"], "cache")
        self.assertEqual(
            [(row["line"], row["context_line"]) for row in self.index.db.execute(
                "SELECT line,context_line FROM chunks WHERE file='log/month.md' ORDER BY line")],
            [(3, None), (9, 7)],
        )
        self.assertIn("plain bird thought", [row["text"] for row in self.index.search("bird")])
        self.assertIn("bird migration", [row["text"] for row in self.index.search("bird")])

    def test_unsaved_related_text_and_other_monthly_entries(self):
        file = self.write("month.md", "cache\n\nbird")
        self.index.refresh()
        self.embedder.calls.clear()
        self.index.related(str(file), 3, "unchanged unrelated\n\nunsaved cache idea")
        self.assertIn("unsaved cache idea", self.embedder.calls[-1])
        self.assertNotIn("unchanged unrelated", self.embedder.calls[-1])

    def test_rename_deletion_reuses_embedding_and_updates_links(self):
        a = self.write("a.md", "cache")
        self.write("b.md", "[[a]]")
        self.index.refresh()
        a.rename(self.notes / "renamed.md")
        result = self.index.refresh()
        self.assertEqual(result["deleted_files"], 1)
        self.assertEqual(result["unresolved_links"], 1)
        self.assertEqual(result["files"], 2)
        self.assertFalse(self.index.db.execute("SELECT 1 FROM chunks WHERE file='a.md'").fetchone())
        (self.notes / "renamed.md").unlink()
        self.assertEqual(self.index.refresh()["files"], 1)

    def test_graph_ambiguity_alias_anchor_and_code(self):
        first = self.write("one/concept.md", "cache")
        second = self.write("two/concept.md", "bird")
        source = self.write("source.md", "[[concept|label]]\n[[one/concept#heading]]\n[[missing]]\n`[[ignored]]`\n```md\n[[ignored]]\n```\n")
        status = self.index.refresh()
        self.assertEqual(status["ambiguous_links"], 1)
        self.assertEqual(status["unresolved_links"], 1)
        outgoing = self.index.links(str(source))
        self.assertEqual(len(outgoing), 3)
        self.assertEqual({row["file"] for row in outgoing}, {str(first), str(second)})
        self.assertEqual(len(self.index.links(str(first))), 2)
        self.assertTrue(all(row["kind"] == "backlink" for row in self.index.links(str(first))))

    def test_sql_parameters_and_escaped_paths(self):
        file = self.write("a'; DROP TABLE chunks;--.md", "cache")
        self.write("normal.md", "bird")
        self.index.refresh()
        self.assertEqual(len(self.index.search("'; DROP TABLE chunks;--")), 2)
        self.assertEqual(self.index.links(str(file)), [])
        with self.assertRaises(ValueError):
            self.index.related(str(self.base / "outside.md"), 1)
        outside = self.base / "outside.md"
        outside.write_text("secret")
        (self.notes / "escape.md").symlink_to(outside)
        self.assertEqual(self.index.refresh()["files"], 2)

    def test_unavailable_or_empty_root_preserves_index(self):
        self.write("a.md", "cache")
        self.index.refresh()
        moved = self.base / "moved"
        self.notes.rename(moved)
        with self.assertRaisesRegex(RuntimeError, "unavailable"):
            self.index.refresh()
        self.notes.mkdir()
        with self.assertRaisesRegex(RuntimeError, "empty"):
            self.index.refresh()
        self.assertEqual(self.index.status()["files"], 1)

    def test_read_failure_preserves_index(self):
        self.write("a.md", "cache")
        self.index.refresh()
        self.write("a.md", "changed text")
        with patch.object(Path, "read_text", side_effect=PermissionError("read failure")):
            with self.assertRaises(PermissionError):
                self.index.refresh()
        self.assertEqual(self.index.db.execute("SELECT text FROM chunks").fetchone()[0], "cache")

    def test_model_signature_failure_and_success(self):
        self.write("a.md", "cache")
        self.index.refresh()
        before = self.index.status()["model_signature"]
        self.index.signature = "new-model"
        self.embedder.fail = True
        with self.assertRaises(RuntimeError):
            self.index.refresh()
        self.assertEqual(self.index.status()["model_signature"], before)
        self.embedder.fail = False
        self.assertEqual(self.index.refresh()["model_signature"], "new-model")

    def test_token_budget_and_line_ranges(self):
        text = "# Long heading\n\n" + ("cache " * 300) + "\nsecond line\n"
        chunks = memex.token_passages(text, "fallback", self.embedder)
        self.assertGreater(len(chunks), 2)
        for chunk in chunks:
            self.assertLessEqual(self.embedder.token_count(chunk["embed_text"]), self.embedder.max_tokens)
            self.assertIn(chunk["line"], (3, 4))
            self.assertGreaterEqual(chunk["end_line"], chunk["line"])

    def test_heading_levels_can_skip_ancestors(self):
        chunks = memex.passages("## Monday\nfirst\n## Tuesday\nsecond\n#### Deep\nthird\n#### Next\nfourth", "fallback")
        self.assertEqual([chunk["title"] for chunk in chunks],
                         ["Monday", "Tuesday", "Tuesday / Deep", "Tuesday / Next"])

    def test_lock_timeout(self):
        with memex.index_lock(self.index.lock_path):
            with self.assertRaisesRegex(RuntimeError, "busy"):
                with memex.index_lock(self.index.lock_path, timeout=0.01):
                    pass


if __name__ == "__main__":
    unittest.main()
