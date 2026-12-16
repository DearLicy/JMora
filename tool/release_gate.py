"""Fail-closed verification for promoting a tested JMora candidate."""
import hashlib
import json
import os
from pathlib import Path
import re
import sys
from urllib.error import HTTPError
from urllib.request import Request, urlopen

PLATFORMS = {
    "android": ("android.apk", "android-release"),
    "windows": ("windows.zip", "windows-release"),
    "web": ("web.zip", "web-release"),
    "ios": ("unsigned.ipa", "ios-unsigned"),
    "macos": ("macos.zip", "macos-release"),
}
REQUIRED = {
    "launch_home_and_navigation", "search_categories_detail_and_rankings",
    "editorial_and_forum", "games_and_creation_library", "novels_and_novel_reader",
    "rewards_tasks_and_raffle", "video_playback_and_resume", "comic_reader_and_resume",
    "routes_image_sources_and_recovery", "auth_and_personal_center",
    "favorites_following_and_history", "notifications_and_announcements",
    "settings_theme_tag_filters_and_cleanup", "updates_and_platform_interactions",
    "downloads_and_offline_behavior",
}


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def api(path, *, missing=False):
    request = Request(
        f"https://api.github.com/repos/{os.environ['GITHUB_REPOSITORY']}/{path}",
        headers={"Authorization": f"Bearer {os.environ['GH_TOKEN']}",
                 "Accept": "application/vnd.github+json", "User-Agent": "JMora-release-gate"},
    )
    try:
        with urlopen(request, timeout=20) as response:
            return json.load(response)
    except HTTPError as exc:
        if missing and exc.code == 404:
            return None
        raise


def context():
    sha = os.environ["GITHUB_SHA"]
    tag = os.environ["RELEASE_TAG"]
    run_id = os.environ["CANDIDATE_RUN"]
    comment_id = os.environ["AUDIT_COMMENT"]
    require(re.fullmatch(r"[0-9a-f]{40}", sha), "Invalid candidate SHA")
    require(re.fullmatch(r"v(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(-[0-9A-Za-z]+([.-][0-9A-Za-z]+)*)?", tag), "Invalid release tag")
    require(re.fullmatch(r"[1-9][0-9]*", run_id), "A candidate run ID is required")
    require(re.fullmatch(r"[1-9][0-9]*", comment_id), "An audit comment ID is required")
    return sha, tag, int(run_id), int(comment_id)


def verify_evidence(data, sha, tag, run_id, attempt):
    require(data["sha"] == sha and data["tag"] == tag, "Evidence must match SHA and tag")
    require(data["candidate_run"] == run_id and data["run_attempt"] == attempt,
            "Evidence must match the exact workflow attempt")
    platforms = data["platforms"]
    require(set(platforms) == PLATFORMS.keys(), "Evidence must cover all five platforms")
    for name, platform in platforms.items():
        require(re.fullmatch(r"[0-9a-f]{64}", platform["sha256"]), f"{name}: missing package hash")
        features = platform["features"]
        require(REQUIRED <= features.keys(), f"{name}: required features missing")
        for feature, result in features.items():
            require(result["status"] == "pass" and str(result["evidence"]).strip()
                    and isinstance(result["evidence"], str),
                    f"{name}/{feature}: failed, skipped, or missing testing evidence")
    return platforms


def validate():
    sha, tag, run_id, comment_id = context()
    run = api(f"actions/runs/{run_id}")
    this_run = api(f"actions/runs/{os.environ['GITHUB_RUN_ID']}")
    require(run["workflow_id"] == this_run["workflow_id"]
            and run["event"] in {"push", "workflow_dispatch"} and run["head_branch"] == "main"
            and run["head_sha"] == sha and run["conclusion"] == "success"
            and run["head_repository"]["full_name"] == os.environ["GITHUB_REPOSITORY"],
            "Candidate must be a successful run of this workflow on the same main commit")
    artifacts = api(f"actions/runs/{run_id}/artifacts?per_page=100")["artifacts"]
    expected = {artifact for _, artifact in PLATFORMS.values()}
    actual = [artifact["name"] for artifact in artifacts if not artifact["expired"]]
    require(len(actual) == len(expected) and set(actual) == expected,
            "Candidate must have exactly five unexpired platform artifacts")
    require(api(f"git/ref/tags/{tag}", missing=True) is None, "Tag already exists; refusing replacement")
    require(api(f"releases/tags/{tag}", missing=True) is None, "Release already exists")
    comment = api(f"issues/comments/{comment_id}")
    owner = os.environ["GITHUB_REPOSITORY"].split("/", 1)[0]
    require(comment["user"]["login"].lower() == owner.lower()
            and comment["author_association"] == "OWNER",
            "Functional audit evidence must come from the repository owner")
    return verify_evidence(json.loads(comment["body"]), sha, tag, run_id, run["run_attempt"])


def sha256(path):
    with path.open("rb") as file:
        return hashlib.file_digest(file, "sha256").hexdigest()


def verify_artifacts(dist, platforms, tag, sha):
    names = set()
    for name, (extension, _) in PLATFORMS.items():
        package = f"JMora-{tag}-{extension}"
        build_info = f"BUILD_INFO-{name}.txt"
        expected_hash = platforms[name]["sha256"]
        require(sha256(dist / package) == expected_hash,
                f"{name}: package differs from the tested package")
        require((dist / (package + ".sha256")).read_text().split()[0] == expected_hash,
                f"{name}: package checksum sidecar does not match")
        require(f"commit={sha}" in (dist / build_info).read_text().splitlines(),
                f"{name}: build metadata has a different commit")
        names.update({package, package + ".sha256", build_info})
    require({file.name for file in dist.iterdir()} == names, "Unexpected files in combined artifacts")
    (dist / "SHA256SUMS.txt").write_text("".join(
        f"{sha256(dist / name)}  {name}\n" for name in sorted(names)
    ))


if __name__ == "__main__":
    try:
        platforms = validate()
        if sys.argv[1:] == ["verify-artifacts"]:
            sha, tag, _, _ = context()
            verify_artifacts(Path("dist"), platforms, tag, sha)
    except (OSError, ValueError, KeyError, TypeError, IndexError) as error:
        sys.exit(f"Release rejected: {error}")
