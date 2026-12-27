"""Check the A8 installer without touching the working tree or its packs."""
import tempfile
import unittest
from pathlib import Path

from animal_routines import HOOKS, MODULES, install


class InstallTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        (self.root / "perf").mkdir()
        (self.root / "perf/build.py").write_text("stems = ('fauna','village_dog','dog_rig',)\n")
        for name, edits in HOOKS.items():
            anchors = "\n".join(before for before, _ in edits)
            (self.root / name).write_text("# existing model\n" + anchors + "\n# existing animation\n")

    def snapshot(self):
        return {p: p.read_bytes() for p in self.root.rglob("*") if p.is_file()}

    def test_install_twice(self):
        install(self.root)
        once = self.snapshot()
        install(self.root)
        self.assertEqual(once, self.snapshot())
        for name, edits in HOOKS.items():
            text = (self.root / name).read_text()
            self.assertTrue(text.startswith("# existing model\n"))
            self.assertTrue(text.endswith("# existing animation\n"))
            for _, after in edits:
                self.assertEqual(text.count(after), 1)
        build = (self.root / "perf/build.py").read_text()
        for name in MODULES:
            self.assertEqual(build.count(repr(Path(name).stem)), 1)
        self.assertEqual(build.count("'village_dog'"), 1)

    def assert_rejected(self):
        original = self.snapshot()
        with self.assertRaises(ValueError):
            install(self.root)
        self.assertEqual(original, self.snapshot())

    def test_unknown_controller(self):
        (self.root / 'fauna.gd').write_text("# different API")
        self.assert_rejected()

    def test_ambiguous_anchor(self):
        with (self.root / "fauna.gd").open("a") as f:
            f.write("var herd=[]\n")
        self.assert_rejected()

    def test_local_routine(self):
        (self.root / MODULES[-1]).write_text("# later changes")
        self.assert_rejected()

    def test_unknown_build(self):
        (self.root / "perf/build.py").write_text("# different build")
        self.assert_rejected()


if __name__ == "__main__":
    unittest.main()
