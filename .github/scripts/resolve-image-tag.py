#!/usr/bin/env python3
# Source of truth: SCRIPTS/githubactions. Generated copies are overwritten.
"""Allocate one UTC monthly release number across all Hibiscus packages."""

import json
import os
import re
import subprocess
from datetime import datetime, timezone


def next_version(month, tag_groups):
    pattern = re.compile(re.escape(month) + r"\.([1-9][0-9]*)")
    occupied = set()
    highest = 0
    for tags in tag_groups:
        numbers = {int(m[1]) for tag in tags if (m := pattern.fullmatch(tag))}
        occupied.update(numbers)
        # The first December release also carried a day-based tag before the migration.
        if month == "2026.12" and {1, 12} <= numbers:
            numbers.remove(12)
        highest = max(highest, max(numbers, default=0))

    number = highest + 1
    while number in occupied:
        number += 1
    return f"{month}.{number}"


def main():
    owner, package = os.environ["GITHUB_REPOSITORY"].lower().split("/")
    tag_groups = []
    for suffix in ("", "-amd64", "-arm64"):
        result = subprocess.run(
            ["gh", "api", "--paginate",
             f"users/{owner}/packages/container/{package}{suffix}/versions?per_page=100",
             "--jq", ".[].metadata.container.tags | @json"],
            check=True, stdout=subprocess.PIPE, text=True, timeout=90,
        )
        tag_groups.extend(json.loads(line) for line in result.stdout.splitlines())
    version = next_version(datetime.now(timezone.utc).strftime("%Y.%m"), tag_groups)
    requested = os.environ.get("REQUESTED_TAG")
    if requested and requested != version:
        raise SystemExit(f"The next monthly release is {version}. Requested {requested!r}.")
    print(version)


if __name__ == "__main__":
    main()
