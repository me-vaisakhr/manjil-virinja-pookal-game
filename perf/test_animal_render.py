"""A9 must never replace a user's edited Director or animal material."""
import tempfile
import unittest
from pathlib import Path

from animal_render import HOOKS, MODULES, ROOT, SCRIPTS, SHADERS, install


class AnimalRenderTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.target = Path(tmp.name)
        (self.target / "perf").mkdir()
        (self.target / "perf/build.py").write_text("scripts=('ground_contacts',)\nfiles=('film_grade.gdshader',)\n")
        for name, edits in HOOKS.items():
            if name == "cinema.gd":
                (self.target / name).write_bytes((ROOT / name).read_bytes())
            else:
                (self.target / name).write_text("\n".join(old for old, _ in edits))

    def snapshot(self):
        return {p: p.read_bytes() for p in self.target.rglob("*") if p.is_file()}

    def test_double_install(self):
        install(self.target)
        first = self.snapshot()
        install(self.target)
        self.assertEqual(self.snapshot(), first)
        build = (self.target / "perf/build.py").read_text()
        for name in SCRIPTS + SHADERS:
            self.assertEqual(build.count(repr(name)), 1)
        for name in MODULES:
            self.assertEqual((self.target / name).read_bytes(), (ROOT / name).read_bytes())
        for name, edits in HOOKS.items():
            for _, new in edits:
                self.assertEqual((self.target / name).read_text().count(new), 1)

    def test_rejects_local_changes_before_writing(self):
        for name in ("cinema.gd", "animal_coat.gdshader", "ground_contacts.gd", "perf/build.py"):
            with self.subTest(name=name):
                path = self.target / name
                saved = path.read_bytes() if path.exists() else None
                path.write_text("# local revision\n")
                old = self.snapshot()
                with self.assertRaises(ValueError):
                    install(self.target)
                self.assertEqual(self.snapshot(), old)
                if saved is None:
                    path.unlink()
                else:
                    path.write_bytes(saved)


if __name__ == "__main__":
    unittest.main()
