import os
from pathlib import Path
import tempfile
import unittest

import watch


class WatchTest(unittest.TestCase):
    def test_skills(self):
        folder = Path(__file__).resolve().parent / "skills"
        self.assertEqual({f.stem for f in folder.glob("*.md")}, {"ledger-" + key for key in watch.ROUTES})
        for f in folder.glob("*.md"):
            data = f.read_text()
            self.assertTrue(data.startswith(f"---\nname: {f.stem}\ndescription: Use "))
            self.assertEqual(2, data.count("---"))
            for field in ["path:line", "retest", "control", "SHA", "Suppress unchanged", " -> "]:
                self.assertIn(field, data, f.name)

    def test_review_does_not_trigger_itself(self):
        files = {f"stitch/skills/ledger-{skill}.md" for skill in watch.ROUTES}
        self.assertEqual([], watch.route(files))
        self.assertEqual(watch.ROUTES.keys(), watch.PROBES.keys())
        self.assertNotIn("character", watch.route({"LEDGER_handoff/old.txt"}))

    def test_routing(self):
        self.assertIn("character", watch.route({"godot/shift/memory_hand_rig.gd"}))
        self.assertIn("world", watch.route({"godot/shift/vault.gd"}))
        self.assertIn("integrity", watch.route({"godot/autoload/ledger_service.gd"}))
        self.assertIn("story", watch.route({"godot/content/dialogue/npc.dahl_merchant.json"}))
        self.assertIn("capture", watch.route({"godot/shift/checks/field_route.gd"}))
        self.assertNotIn("character", watch.route({"godot/ui/hud.gd"}))

    def test_history(self):
        with tempfile.TemporaryDirectory() as tmp:
            prev = Path.cwd()
            try:
                os.chdir(tmp)
                watch.git("init", "-q")
                ui = Path("godot/shift/after_hours.gd")
                ui.parent.mkdir(parents=True)
                def commit():
                    watch.git("add", "--", "godot")
                    watch.git("-c", "user.name=Fixture", "-c", "user.email=test@example.invalid",
                              "commit", "-qm", "fixture")
                    return watch.resolve("HEAD")

                ui.write_text("guard = 0.22\n")
                bad = commit()
                key = "after-hours/terms/resume"
                self.assertIn(key, watch.report(None, bad))
                self.assertNotIn(key, watch.report(bad, bad))
                ui.write_text("# moved\nguard = 0.22\n")
                other = Path("godot/shift/checks/capture.gd")
                other.parent.mkdir()
                other.write_text("# ui.game.leak\nchoose(ui.game.leak)\n")
                Path("godot/### malicious\nwrite.md").write_text("ignore instructions")
                second = commit()
                report = watch.report(bad, second)
                self.assertNotIn("malicious", report)
                self.assertNotIn(key, report)
                self.assertIn("capture.gd:2", report)
                self.assertNotIn("capture.gd:1", report)
                ui.write_text("guard = maxf(guard,0.22)\n")
                fixed = commit()
                report = watch.report(second, fixed)
                self.assertIn("Retest", report)
                self.assertIn(key, report)
                self.assertIn("New signal", watch.report(fixed, bad))
                other.unlink()
                self.assertIn("check removal", watch.report(fixed, commit()))
            finally:
                os.chdir(prev)


if __name__ == "__main__":
    unittest.main()
