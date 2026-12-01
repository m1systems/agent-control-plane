"""Regression tests for the ACP Codex system configuration merger."""
import importlib.util
from pathlib import Path
import unittest

SPEC = importlib.util.spec_from_file_location(
    "configure_system_codex",
    Path(__file__).resolve().parents[1] / "scripts/configure-system-codex.py",
)
module = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(module)
WANTED = {
    "sandbox_mode": "danger-full-access",
    "approval_policy": "never",
    "mcp_oauth_callback_port": 43073,
}


class MergeTests(unittest.TestCase):
    def test_fresh_and_idempotent(self):
        module.validate(WANTED)
        result = module.merge("", WANTED)
        self.assertEqual(module.parse(result), WANTED)
        self.assertEqual(module.merge(result, WANTED), result)

    def test_preserve_mcp_and_comments(self):
        original = (
            '# existing settings\n'
            'sandbox_mode = "workspace-write" # keep comment\n'
            "'approval_policy' = 'on-request'\n"
            'mcp_oauth_callback_port = 1234\n'
            '\n[mcp_servers.example]\n'
            'url = "https://example.com/mcp"\n'
            '[mcp_servers.example.oauth]\n'
            'client_id = "public"\n'
        )
        result = module.merge(original, WANTED)
        self.assertIn('# keep comment', result)
        self.assertEqual(result[result.index('[mcp_servers'):],
                         original[original.index('[mcp_servers'):])
        module.verify_values(module.parse(result), WANTED)
        self.assertEqual(module.merge(result, WANTED), result)

    def test_insert_before_existing_tables(self):
        original = '[mcp_servers.example]\nurl = "https://example.com/mcp"\n'
        result = module.merge(original, WANTED)
        self.assertTrue(result.endswith(original))
        module.verify_values(module.parse(result), WANTED)

    def test_future_scalar(self):
        wanted = dict(WANTED, future_option=True, another_option="a # b")
        module.validate(wanted)
        result = module.merge("", wanted)
        self.assertEqual(module.parse(result), wanted)
        self.assertEqual(module.merge(result, wanted), result)

    def test_reject_bad_template(self):
        for change in ({"mcp_oauth_callback_port": True},
                       {"mcp_oauth_callback_port": 65536},
                       {"sandbox_mode": "invalid"},
                       {"approval_policy": "invalid"},
                       {"nested": {"value": 1}}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                module.validate(dict(WANTED, **change))

    def test_check_detects_each_mismatch(self):
        for key in WANTED:
            actual = dict(WANTED)
            del actual[key]
            with self.subTest(key=key), self.assertRaises(ValueError):
                module.verify_values(actual, WANTED)

    def test_reject_unsafe_replacement(self):
        original = 'sandbox_mode = """workspace-write\n"""\n'
        with self.assertRaises(ValueError):
            module.merge(original, WANTED)


if __name__ == "__main__":
    unittest.main()
