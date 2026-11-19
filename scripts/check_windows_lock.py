"""Verify the qualified Windows environment against its pinned package versions."""

from __future__ import annotations

import importlib.metadata
from pathlib import Path

from packaging.utils import canonicalize_name


def main() -> None:
    lock = Path(__file__).resolve().parents[1] / "requirements" / "windows-py313.lock"
    expected: dict[str, str] = {}
    for line in lock.read_text(encoding="utf-8").splitlines():
        if line and not line.startswith("#"):
            name, version = line.split("==", 1)
            expected[canonicalize_name(name)] = version
    installed: dict[str, str] = {
        canonicalize_name(dist.metadata["Name"]): dist.version
        for dist in importlib.metadata.distributions()
    }
    mismatches = {
        name: (version, installed.get(name))
        for name, version in expected.items()
        if installed.get(name) != version
    }
    extras = set(installed) - expected.keys() - {"mcp-juridico-brasil"}
    if mismatches or extras:
        raise RuntimeError(f"Windows lock mismatch: packages={mismatches}, extras={sorted(extras)}")
    print(f"WINDOWS_LOCK=PASS packages={len(expected)}")


if __name__ == "__main__":
    main()
