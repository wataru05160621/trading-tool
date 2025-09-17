#!/usr/bin/env python3
"""Run cpplint against all MQL source files in the repository.

The script discovers `.mq4` and `.mq5` files under `src/` and forwards them to
cpplint. It first tries to locate a `cpplint` executable on PATH and falls back
(to python -m cpplint) if unavailable. Any cpplint exit code is propagated so
CI/tooling can fail on lint errors.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path
import shutil

def main() -> int:
    repo_root = Path(__file__).resolve().parents[1]
    src_root = repo_root / "src"

    if not src_root.exists():
        print("src directory not found; nothing to lint.", file=sys.stderr)
        return 0

    files = sorted({path for pattern in ("*.mq4", "*.mq5") for path in src_root.rglob(pattern)})

    if not files:
        print("No .mq4 or .mq5 files found under src/.", file=sys.stderr)
        return 0

    cpplint_cmd = shutil.which("cpplint")
    if cpplint_cmd:
        base_cmd = [cpplint_cmd]
    else:
        # Fall back to python -m cpplint so users without the standalone
        # executable can still run the linter once the package is installed.
        base_cmd = [sys.executable, "-m", "cpplint"]

    base_cmd.append("--extensions=mq4,mq5")
    base_cmd.append(f"--repository={repo_root}")

    # Forward additional CLI arguments to cpplint, allowing overrides such as
    # `--quiet`.
    base_cmd.extend(sys.argv[1:])

    print("Running:", " ".join(str(part) for part in base_cmd + ["<files>"]))

    exit_code = 0
    for path in files:
        result = subprocess.run(base_cmd + [str(path)], cwd=repo_root)
        # cpplint returns non-zero when it finds style issues. We keep the
        # highest exit code encountered so the script can signal failure while
        # still processing all files to report every problem in one run.
        exit_code = max(exit_code, result.returncode)

    return exit_code


if __name__ == "__main__":
    sys.exit(main())
