#!/usr/bin/env python3
"""Reject marketing-version drift before building or publishing.

release-version.json is the product version; upstream-state.json must agree.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import sys


ROOT = Path(__file__).resolve().parents[1]
STABLE_VERSION = re.compile(r"(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\Z")


class ReleaseVersionError(ValueError):
    pass


def _read_object(root: Path, relative: str) -> dict:
    try:
        value = json.loads((root / relative).read_text(encoding="utf-8"))
    except (OSError, UnicodeError, json.JSONDecodeError) as error:
        raise ReleaseVersionError(f"Cannot read {relative}: {error}") from error
    if not isinstance(value, dict):
        raise ReleaseVersionError(f"{relative} must contain a JSON object")
    return value


def load_release_version(root: Path = ROOT) -> str:
    value = _read_object(Path(root), "release-version.json").get("version")
    if not isinstance(value, str) or not STABLE_VERSION.fullmatch(value):
        raise ReleaseVersionError("release-version.json version must be a stable major.minor.patch version")
    return value


def check_release_version(root: Path = ROOT, *, expected_version: str | None = None) -> str:
    root = Path(root)
    expected = load_release_version(root)

    def require(actual: object, source: str) -> None:
        if actual != expected:
            raise ReleaseVersionError(
                f"{source} is {actual!r}; release-version.json requires {expected!r}."
            )

    if expected_version is not None:
        require(expected_version, "Selected release version")
    require(_read_object(root, "upstream-state.json").get("forkVersion"), "upstream-state.json forkVersion")
    return expected


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT, help="Checkout to validate (defaults to this script's checkout)")
    parser.add_argument("--expected-version", help="Require the selected publisher/payload version to equal the shared version")
    arguments = parser.parse_args()
    try:
        version = check_release_version(arguments.root, expected_version=arguments.expected_version)
    except ReleaseVersionError as error:
        print(f"Release version check failed: {error}", file=sys.stderr)
        return 1
    print(f"Release version {version}: all version files match.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
