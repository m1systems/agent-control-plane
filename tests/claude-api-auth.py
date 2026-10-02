#!/usr/bin/env python3
"""Offline credential/migration and launcher checks; no real API credentials."""
import json
import os
import pathlib
import pty
import select
import subprocess
import tempfile
import shutil

ROOT = pathlib.Path(__file__).resolve().parents[1]
UID = os.getuid()
GID = os.getgid()
KEY = 'sk-ant-offline-test-only'

def demote():
    pass

with tempfile.TemporaryDirectory(prefix='acp-auth-') as work:
    base = pathlib.Path(work)
    # Copy runtime so tests do not depend on parent checkout traversal modes.
    shutil.copytree(ROOT / 'scripts', base / 'scripts')
    shutil.copytree(ROOT / 'commands', base / 'commands')
    if UID == 0:
        # Some container runtimes cannot map any non-root UID. Assert production
        # root rejection, then remove that one guard only in disposable test copies.
        r = subprocess.run(['bash', str(ROOT / 'scripts/claude-api-key.sh'), '--check'], capture_output=True)
        assert r.returncode != 0 and b'not root' in r.stderr
        for path in ['scripts/claude-api-key.sh', 'commands/acp-claude-api-login']:
            p = base / path
            text = p.read_text()
            text = '\n'.join(line for line in text.split('\n') if not line.startswith('[[ "${EUID}" -ne 0 ]]'))
            p.write_text(text)
    home = base / 'home' 
    config_dir = home / '.claude'
    config_dir.mkdir(parents=True)
    bins = base / 'bin'
    bins.mkdir()
    (bins / 'acp-agent-guard').write_text('#!/bin/sh\nexit 0\n')
    (bins / 'claude').write_text('''#!/usr/bin/env python3
import json, os, subprocess, sys
settings = json.loads(sys.argv[2])
assert sys.argv[1] == '--settings'
assert settings['forceLoginMethod'] == 'console'
assert settings['env']['ANTHROPIC_BASE_URL'] == 'https://api.anthropic.com'
assert settings['env']['CLAUDE_CODE_USE_BEDROCK'] == '0'
for k in ['ANTHROPIC_API_KEY', 'ANTHROPIC_AUTH_TOKEN', 'CLAUDE_CODE_OAUTH_TOKEN', 'CLAUDE_CODE_USE_BEDROCK', 'CLAUDE_CONFIG_DIR']:
    assert k not in os.environ
key = subprocess.check_output([settings['apiKeyHelper']], text=True)
assert key == 'sk-ant-offline-test-only'
assert key not in ' '.join(sys.argv)
print(json.dumps(sys.argv[3:]))
''')
    for p in base.rglob('*'):
        if os.getuid() == 0:
            os.chown(p, UID, GID)
        if p.is_dir():
            p.chmod(0o755)
        elif p.parent.name in ('scripts', 'commands', 'bin'):
            p.chmod(0o755)
    if os.getuid() == 0:
        os.chown(base, UID, GID)
    base.chmod(0o755)
    config_dir.chmod(0o700)
    env = dict(os.environ, HOME=str(home), PATH=str(bins) + ':' + os.environ['PATH'])
    helper = base / 'scripts/claude-api-key.sh'
    key_file = config_dir / 'acp-api-key'
    def run(path, *args, extra=None):
        return subprocess.run([str(path), *args], env=env | (extra or {}),
                              preexec_fn=demote, capture_output=True, text=True)
    assert run(helper, '--check').returncode != 0
    key_file.write_text(KEY + '\n')
    if os.getuid() == 0:
        os.chown(key_file, UID, GID)
    key_file.chmod(0o600)
    r = run(helper, '--check')
    assert r.returncode == 0 and r.stdout == '' and KEY not in r.stderr
    assert run(helper).stdout == KEY
    key_file.chmod(0o644)
    assert run(helper, '--check').returncode != 0
    key_file.chmod(0o600)
    key_file.write_text(KEY + '\nextra')
    assert run(helper, '--check').returncode != 0
    key_file.write_text(KEY + '\n')
    backup = config_dir / 'backup-key'
    key_file.rename(backup)
    key_file.symlink_to(backup)
    assert run(helper, '--check').returncode != 0
    key_file.unlink()
    backup.rename(key_file)
    poison = {k: 'stale' for k in ['ANTHROPIC_API_KEY', 'ANTHROPIC_AUTH_TOKEN',
              'CLAUDE_CODE_OAUTH_TOKEN', 'CLAUDE_CONFIG_DIR', 'CLAUDE_CODE_USE_BEDROCK']}
    for mode in ['interactive', 'auto']:
        r = run(base / ('commands/acp-claude-' + mode), '--resume', 'test-session', extra=poison)
        assert r.returncode == 0, r.stderr
        args = json.loads(r.stdout)
        expected = (['--dangerously-skip-permissions'] if mode == 'auto' else []) + ['--resume', 'test-session']
        assert args == expected
    assert run(base / 'scripts/claude-api-run.sh', '--settings', '{}').returncode != 0
    key_file.unlink()
    assert run(base / 'commands/acp-claude-auto').returncode != 0
    # Migration via a real controlling terminal: hidden prompt, settings preservation.
    settings = config_dir / 'settings.json'
    settings.write_text(json.dumps({'model': 'preserved-model', 'permissions': {'deny': ['Read(secret)']},
                                    'env': {'KEEP_ME': 'yes', 'ANTHROPIC_AUTH_TOKEN': 'old'}}))
    if os.getuid() == 0:
        os.chown(settings, UID, GID)
    def login():
        pid, fd = pty.fork()
        if pid == 0:
            demote()
            os.execve(str(base / 'commands/acp-claude-api-login'), ['acp-claude-api-login'], env)
        output = b''
        sent = False
        while True:
            ready, _, _ = select.select([fd], [], [], 10)
            if not ready:
                os.kill(pid, 9)
                raise AssertionError('Login timed out')
            try:
                data = os.read(fd, 4096)
            except OSError:
                break
            if not data:
                break
            output += data
            if b'workspace API key:' in output and not sent:
                os.write(fd, (KEY + '\n').encode())
                sent = True
        _, status = os.waitpid(pid, 0)
        os.close(fd)
        return status, output
    status, output = login()
    assert status == 0, output
    assert KEY.encode() not in output
    s = json.loads(settings.read_text())
    assert s['model'] == 'preserved-model' and s['permissions']['deny'] == ['Read(secret)']
    assert s['env'] == {'KEEP_ME': 'yes'} and s['forceLoginMethod'] == 'console'
    assert s['apiKeyHelper'] == str(helper)
    assert key_file.stat().st_mode & 0o777 == 0o600
    assert settings.stat().st_mode & 0o777 == 0o600
    assert run(helper, '--check').returncode == 0
    status, _ = login()
    assert status == 0 # idempotent rotation
    settings.write_text('{broken')
    status, output = login()
    assert status != 0 and KEY.encode() not in output
    assert settings.read_text() == '{broken' and key_file.read_text() == KEY + '\n'
print('PASS: hidden key entry/rotation, settings preservation, permissions, symlink rejection, malformed/missing keys, launcher auth policy and argument forwarding')
