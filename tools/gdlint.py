# /// script
# requires-python = ">=3.11"
# dependencies = ["gdtoolkit==4.8.0"]
# ///
"""Run GDScript Toolkit with `uv run tools/gdlint.py`.

With no arguments, lint the whole game project. Arguments are forwarded to
gdlint, with relative paths resolved from game/.
"""

from pathlib import Path
import subprocess
import sys


GAME_DIR = Path(__file__).resolve().parents[1] / "game"


def main() -> int:
    args = sys.argv[1:] or ["."]
    return subprocess.run(
        [sys.executable, "-m", "gdtoolkit.linter", *args],
        cwd=GAME_DIR,
    ).returncode


if __name__ == "__main__":
    sys.exit(main())
