#!/usr/bin/env python3
"""Checks for the changelog generator's commit bucketing.

Run with:  python3 tools/test_gen_changelog.py
Exits non-zero on the first failure, so a CI step can gate on it.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from gen_changelog import _classify_commits  # noqa: E402


def test_version_bump_commit_is_skipped():
    """A bump commit is labelled [skip ci], and must never reach a release body.

    The subject starts with "chore:", so a prefix test for "[skip ci]" never
    matched and every release body listed the bump as a change.
    """
    feat, fix, other = _classify_commits(["chore: bump version to v1.8.3 [skip ci]"])
    assert feat == [], feat
    assert fix == [], fix
    assert other == [], other


def test_skip_ci_marker_is_found_anywhere_in_the_subject():
    feat, fix, other = _classify_commits([
        "chore: bump version to v1.8.3 [skip ci]",
        "fix(adhan): keep the adhan alive [skip ci]",
        "feat(hadith): map the printed numbers [skip ci]",
    ])
    assert (feat, fix, other) == ([], [], []), (feat, fix, other)


def test_merge_commits_are_skipped():
    feat, fix, other = _classify_commits(["Merge branch 'main' into work"])
    assert (feat, fix, other) == ([], [], [])


def test_real_changes_keep_their_bucket():
    feat, fix, other = _classify_commits([
        "feat(hadith): map the Shamail printed numbers",
        "fix(fiqh): measure zakat against the lower nisab",
        "refactor(fiqh): remove the English edition",
    ])
    assert feat == ["feat(hadith): map the Shamail printed numbers"], feat
    assert fix == ["fix(fiqh): measure zakat against the lower nisab"], fix
    assert other == ["refactor(fiqh): remove the English edition"], other


def main():
    tests = [v for k, v in sorted(globals().items()) if k.startswith("test_")]
    failed = 0
    for t in tests:
        try:
            t()
        except AssertionError as e:
            failed += 1
            print(f"FAIL {t.__name__}: {e}")
        else:
            print(f"ok   {t.__name__}")
    print(f"\n{len(tests) - failed}/{len(tests)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
