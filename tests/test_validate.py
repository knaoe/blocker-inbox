# /// script
# requires-python = ">=3.9"
# dependencies = ["jsonschema[format-nongpl]>=4.18"]
# ///
"""Tests for scripts/validate.py.

    uv run tests/test_validate.py
"""
import contextlib
import io
import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True  # keep scripts/ free of __pycache__
sys.path.insert(0, str(ROOT / "scripts"))

import validate  # noqa: E402


def example(kind, **changes):
    """The valid example of a kind, with fields replaced, or removed when the value is None."""
    doc = json.loads((ROOT / "examples" / f"{kind}.json").read_text(encoding="utf-8"))
    for name, value in changes.items():
        if value is None:
            doc.pop(name, None)
        else:
            doc[name] = value
    return doc


def self_owned(**changes):
    """A valid item that the agent decides itself unless someone answers (owner == asker)."""
    return example("item", **{"owner": "infra-agent", "stakes": None, **changes})


def received(item_rev):
    return {
        "kind": "choose",
        "key": "A",
        "item_rev": item_rev,
        "answered_at": "2026-10-14T08:02:11Z",
        "received_at": "2026-10-14T08:05:00Z",
    }


class ValidateTestCase(unittest.TestCase):
    def run_check(self, doc, kind=None):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            ok = validate.check("doc", doc, kind)
        return ok, out.getvalue().splitlines()

    def assert_valid(self, doc, kind):
        self.assertEqual(self.run_check(doc), (True, [f"ok   doc [{kind}]"]))

    def assert_problem(self, doc, *expected):
        """The document fails with exactly one problem, whose line contains every expected text."""
        ok, lines = self.run_check(doc)
        self.assertFalse(ok)
        self.assertEqual(len(lines), 1, lines)
        self.assertTrue(lines[0].startswith("FAIL doc ["), lines[0])
        for text in expected:
            self.assertIn(text, lines[0])


class KindOfTest(ValidateTestCase):
    def test_examples(self):
        for kind in ("item", "answer", "config"):
            with self.subTest(kind=kind):
                self.assertEqual(validate.kind_of(example(kind)), kind)

    def test_small_configs(self):
        for doc in ({"v": 1}, {"v": 1, "locale": "ja"}, {"v": 1, "self": "lead"}, {"v": 1, "owners": []}):
            with self.subTest(doc=doc):
                self.assertEqual(validate.kind_of(doc), "config")

    def test_anything_else_is_an_item(self):
        self.assertEqual(validate.kind_of({"v": 1, "title": "Ship it?"}), "item")

    def test_explicit_kind_wins_over_the_guess(self):
        ok, lines = self.run_check({"v": 1}, "answer")
        self.assertFalse(ok)
        self.assertTrue(all("[answer]" in line for line in lines), lines)


class SchemaTest(ValidateTestCase):
    def test_examples_are_valid(self):
        for kind in ("item", "answer", "config"):
            with self.subTest(kind=kind):
                self.assert_valid(example(kind), kind)

    def test_missing_field_is_reported_at_the_root(self):
        self.assert_problem(example("item", title=None), "[item]", "(root): 'title' is a required property")

    def test_nested_problem_is_reported_with_its_path(self):
        doc = example("item")
        doc["options"][1]["label"] = ""
        self.assert_problem(doc, "options/1/label: ")

    def test_formats_are_checked(self):
        # jsonschema skips these silently when the format-nongpl extra is not installed.
        self.assert_problem(example("item", due="tomorrow"), "due: ", "date-time")
        self.assert_problem(example("item", evidence=[{"label": "Log", "url": "https://exa mple.com"}]), "evidence/0/url: ", "uri")

    def test_every_problem_is_reported(self):
        ok, lines = self.run_check(example("item", title=None, recommend={"key": "Z", "reason": "Fastest."}))
        self.assertFalse(ok)
        self.assertEqual(len(lines), 2, lines)
        self.assertTrue(any("'title' is a required property" in line for line in lines), lines)
        self.assertTrue(any("recommend.key 'Z'" in line for line in lines), lines)


class ItemRulesTest(ValidateTestCase):
    def test_option_keys_must_be_unique(self):
        doc = example("item")
        doc["options"][2]["key"] = "B"
        self.assert_problem(doc, "options: keys must be unique")

    def test_recommend_must_name_an_option(self):
        self.assert_problem(example("item", recommend={"key": "Z", "reason": "Fastest."}), "recommend.key 'Z'", "['A', 'B', 'C']")

    def test_recommend_is_optional_for_a_person_owned_item(self):
        self.assert_valid(example("item", recommend=None, due=None), "item")

    def test_self_owned_item(self):
        self.assert_valid(self_owned(), "item")
        self.assert_valid(self_owned(stakes=[]), "item")

    def test_self_owned_item_must_not_have_stakes(self):
        self.assert_problem(self_owned(stakes=["money"]), "stakes must be empty")

    def test_self_owned_item_needs_a_recommendation(self):
        self.assert_problem(self_owned(recommend=None), "add recommend")

    def test_self_owned_item_needs_a_due_time(self):
        self.assert_problem(self_owned(due=None), "add due")

    def test_received_must_match_the_current_rev(self):
        self.assert_valid(example("item", rev=2, received=received(2)), "item")
        self.assert_problem(example("item", rev=2, received=received(1)), "received.item_rev differs from rev")


class MainTest(ValidateTestCase):
    def run_main(self, *docs):
        with tempfile.TemporaryDirectory() as tmp:
            paths = []
            for n, doc in enumerate(docs):
                path = Path(tmp) / f"{n}.json"
                path.write_text(json.dumps(doc), encoding="utf-8")
                paths.append(str(path))
            out = io.StringIO()
            with contextlib.redirect_stdout(out), self.assertRaises(SystemExit) as stop:
                validate.main(paths)
        return stop.exception.code, out.getvalue().splitlines()

    def test_valid_files_exit_zero(self):
        code, lines = self.run_main(example("item"), example("answer"), example("config"))
        self.assertEqual(code, 0)
        self.assertEqual(len(lines), 3, lines)

    def test_one_bad_file_fails_the_run_and_the_rest_are_still_checked(self):
        code, lines = self.run_main(example("item", title=None), example("answer"))
        self.assertEqual(code, 1)
        self.assertEqual([line.split()[0] for line in lines], ["FAIL", "ok"])

    def test_without_files_it_checks_the_examples_and_the_demo_data(self):
        code, lines = self.run_main()
        self.assertEqual(code, 0, lines)
        for label in ("examples/item.json", "demo config ", "demo item ", "demo answer "):
            with self.subTest(label=label):
                self.assertTrue(any(line.startswith(f"ok   {label}") for line in lines), lines)


if __name__ == "__main__":
    unittest.main()
