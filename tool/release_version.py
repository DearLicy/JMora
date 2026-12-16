"""Resolve a release candidate tag without creating a Git ref."""
import os
from pathlib import Path
import re
import subprocess
import sys

VERSION = re.compile(r"(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?")


def version_from_pubspec(source):
    entries = re.findall(r"^version:\s*([^+#\s]+)(?:\+[0-9]+)?\s*(?:#[^\n]*)?$",
                         source, re.MULTILINE)
    if len(entries) != 1 or not VERSION.fullmatch(entries[0]):
        raise ValueError("Expected one semantic-version field in pubspec.yaml")
    return entries[0]


def version_key(value):
    parsed = VERSION.fullmatch(value)
    if not parsed:
        raise ValueError("Invalid semantic version")
    major, minor, patch, prerelease = parsed.groups()
    parts = []
    for item in prerelease.split(".") if prerelease else []:
        if item.isdigit() and item[0] == "0" and len(item) > 1:
            raise ValueError("Numeric prerelease identifiers cannot begin with zero")
        parts.append((0, int(item)) if item.isdigit() else (1, item))
    return int(major), int(minor), int(patch), prerelease is None, tuple(parts)


def select_tag(current, previous=None, requested=None):
    version_key(current)
    if previous is not None:
        if current == previous:
            return ""
        if version_key(current) <= version_key(previous):
            raise ValueError("pubspec.yaml must advance the semantic version")
    expected = f"v{current}"
    if requested is not None and requested != expected:
        raise ValueError(f"Expected {expected} to match pubspec.yaml")
    return expected


def resolve():
    current = version_from_pubspec(Path("pubspec.yaml").read_text())
    if os.environ["GITHUB_EVENT_NAME"] == "push":
        before = os.environ["PUSH_BEFORE"]
        if not re.fullmatch(r"[0-9a-f]{40}", before) or int(before, 16) == 0:
            raise ValueError("Missing previous main commit")
        previous_source = subprocess.check_output(
            ["git", "show", f"{before}:pubspec.yaml"], text=True,
        )
        return select_tag(current, previous=version_from_pubspec(previous_source))
    return select_tag(current, requested=os.environ["REQUESTED_TAG"])


if __name__ == "__main__":
    try:
        tag = resolve()
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
            output.write(f"tag={tag}\n")
        if not tag:
            print("No release version bump; skipping candidate builds.")
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(f"Release version rejected: {error}")
