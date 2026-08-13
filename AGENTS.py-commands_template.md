## Python Project Commands

This repository uses `uv` for Python environment and dependency management.

Use the following commands for validation and project execution where applicable.

### Environment

```bash
uv sync
```

### Tests

```bash
uv run pytest
```

### Lint

```bash
uv run ruff check .
```

### Formatting Verification

```bash
uv run ruff format --check .
```

Do not install project dependencies globally or with `pip install --user`. Manage Python dependencies through the repository's `pyproject.toml` and `uv.lock`.
