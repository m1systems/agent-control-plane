"""Regression coverage for ACP's non-destructive system Codex provisioning."""

import importlib.util
from pathlib import Path
import os
import stat
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / "scripts/configure-system-codex.py"
spec = importlib.util.spec_from_file_location("codex_config", SCRIPT)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class MergeTests(unittest.TestCase):
    def test_new_file(self):
        self.assertEqual(module.merge("", 43073), "mcp_oauth_callback_port = 43073\n")

    def test_preserves_existing_toml_tables_and_comments(self):
        original = '# Existing administrator settings\n[model_providers.local]\nname = "Local"\n'
        result = module.merge(original, 43073)
        self.assertEqual(result, "mcp_oauth_callback_port = 43073\n" + original)
        self.assertEqual(module.parse(result)["model_providers"]["local"]["name"], "Local")

    def test_updates_only_root_key(self):
        original = (
            'mcp_oauth_callback_port = 12345  # operator comment\n'
            '[mcp_servers.sample.oauth]\ncallback_port = 5555\n'
        )
        result = module.merge(original, 43073)
        self.assertEqual(result, original.replace("12345", "43073"))
        self.assertEqual(module.merge(result, 43073), result)

    def test_nested_setting_not_clobbered(self):
        original = '[mcp_servers.sample]\nmcp_oauth_callback_port = 1111\n'
        result = module.merge(original, 43073)
        self.assertIn('mcp_oauth_callback_port = 1111', result)
        self.assertEqual(module.parse(result)["mcp_oauth_callback_port"], 43073)

    def test_reject_invalid_existing_toml(self):
        with self.assertRaises(module.tomllib.TOMLDecodeError):
            module.merge("[bad\n", 43073)


@unittest.skipUnless(os.geteuid() == 0, "Root needed to exercise ownership checks")
class ProvisionTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.folder = Path(self.temporary.name)
        self.folder.chmod(0o755)
        self.path = self.folder / "config.toml"

    def test_install_verify_and_idempotency(self):
        module.apply(self.path, 43073, check=False)
        self.assertEqual(stat.S_IMODE(self.path.stat().st_mode), 0o644)
        self.assertEqual(self.path.stat().st_uid, 0)
        module.apply(self.path, 43073, check=True)
        before = self.path.stat().st_mtime_ns
        module.apply(self.path, 43073, check=False)
        self.assertEqual(before, self.path.stat().st_mtime_ns)

    def test_unrelated_settings_survive_deployment(self):
        original = '[mcp_servers.keep]\nurl = "https://example.test/mcp"\n'
        self.path.write_text(original)
        self.path.chmod(0o644)
        module.apply(self.path, 43073, check=False)
        self.assertIn(original, self.path.read_text())
        module.apply(self.path, 43073, check=True)

    def test_existing_private_file_fails_closed(self):
        original = 'mcp_oauth_callback_port = 10000\n'
        self.path.write_text(original)
        self.path.chmod(0o600)
        with self.assertRaisesRegex(ValueError, "Not accessible|refusing to expose"):
            module.apply(self.path, 43073, check=False)
        self.assertEqual(self.path.read_text(), original)


if __name__ == "__main__":
    unittest.main()
