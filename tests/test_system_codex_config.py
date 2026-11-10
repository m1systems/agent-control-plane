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



class McpMergeTests(unittest.TestCase):
    def setUp(self):
        self.desired = module.managed_server()

    def test_append_preserves_sibling_registration(self):
        existing = '[mcp_servers.other]\ncommand = "echo"\n'
        result = module.merge_mcp(existing, self.desired)
        self.assertIn(existing, result)
        module.verify_mcp(module.parse(result), self.desired)
        self.assertEqual(result, module.merge_mcp(result, self.desired))

    def test_update_preserves_unrelated_fields_and_comments(self):
        existing = (
            '[mcp_servers.res-mcp-eval]\n'
            'url = "https://old.example/#fragment" # keep note\n'
            'required = false\n'
            '[mcp_servers.res-mcp-eval.oauth]\n'
            'client_id = "old"\n'
            'callback_url = "http://127.0.0.1/old"\n'
            '[mcp_servers.other]\ncommand = "echo"\n'
        )
        result = module.merge_mcp(existing, self.desired)
        self.assertIn("required = false", result)
        self.assertIn("# keep note", result)
        self.assertIn('[mcp_servers.other]\ncommand = "echo"', result)
        module.verify_mcp(module.parse(result), self.desired)
        self.assertEqual(result, module.merge_mcp(result, self.desired))

    def test_server_without_oauth_table(self):
        existing = '[mcp_servers.res-mcp-eval]\nurl = "https://old.example"\n'
        module.verify_mcp(module.parse(module.merge_mcp(existing, self.desired)), self.desired)

    def test_unsupported_inline_table_fails_without_mutating(self):
        existing = '[mcp_servers]\nres-mcp-eval = {url="https://old.example"}\n'
        with self.assertRaisesRegex(ValueError, "nonstandard"):
            module.merge_mcp(existing, self.desired)

    def test_missing_managed_registration_is_detected(self):
        with self.assertRaisesRegex(ValueError, "Expected"):
            module.verify_mcp({"mcp_servers": {}}, self.desired)

    def test_correct_callback_port_does_not_suppress_mcp_provisioning(self):
        original = module.merge("", 43073)
        result = module.merge_mcp(original, self.desired)
        module.verify_mcp(module.parse(result), self.desired)


if __name__ == "__main__":
    unittest.main()
