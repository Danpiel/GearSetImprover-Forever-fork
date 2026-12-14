#!/usr/bin/env python3
"""Package GearSetImprover and publish it to CurseForge (WoW Forever)."""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
import zipfile
from pathlib import Path

ADDON_NAME = "GearSetImprover"
DEFAULT_PROJECT_ID = "1711424"
DEFAULT_GAME_VERSIONS = [17053]  # WoW Forever 1.60.1

# What a release holds: the TOC, every file the TOC loads (an XML's includes too), the assets the code
# refers to, and the licence and notice of each library in Libs whose code it loads (they travel with the
# library: LibForeverLoot's data is built from CC BY 4.0 data and carries the credit in its NOTICE.md).
# Nothing else of the repository goes in: no tools, docs, READMEs or sim results.
ASSET_DIRS = ("Fonts", "Textures")
LICENCE_FILES = ("LICENSE", "LICENSE.md", "LICENSE.txt", "NOTICE.md")
ASSET_SUFFIXES = (".ttf", ".otf", ".tga", ".blp", ".png", ".jpg")
CODE_SUFFIXES = (".lua", ".xml")
# Top-level folders that are not part of the addon; code anywhere else must be loaded by the TOC
NOT_ADDON_DIRS = {"tools", "docs", "dist"}


def parse_toc(toc_path: Path) -> dict[str, str]:
    meta: dict[str, str] = {}
    for line in toc_path.read_text(encoding="utf-8").splitlines():
        m = re.match(r"^##\s*([^:]+?)\s*:\s*(.*)$", line)
        if m:
            meta[m.group(1).strip()] = m.group(2).strip()
    return meta


def infer_release_type(version: str, explicit: str | None) -> str:
    if explicit and explicit != "auto":
        return explicit
    low = version.lower()
    if "alpha" in low:
        return "alpha"
    if "beta" in low or "rc" in low:
        return "beta"
    return "release"


def extract_changelog(repo_root: Path, version: str) -> str:
    changelog_path = repo_root / "CHANGELOG.md"
    clean_ver = version.lstrip("vV")
    base_ver = re.split(r"[-+]", clean_ver, maxsplit=1)[0]

    if changelog_path.is_file():
        text = changelog_path.read_text(encoding="utf-8")
        for target in (clean_ver, base_ver):
            pattern = re.compile(
                rf"^#\s+GearSetImprover[^\n]*v{re.escape(target)}\b[^\n]*\n(.*?)(?=^---\s*$|^#\s+GearSetImprover|\Z)",
                re.MULTILINE | re.DOTALL,
            )
            match = pattern.search(text)
            if match:
                body = match.group(1).strip()
                if body:
                    return f"# GearSetImprover Forever v{clean_ver}\n\n{body}\n"

    # Fallback: git commit subjects since the previous tag
    try:
        prev_tag = subprocess.check_output(
            ["git", "describe", "--tags", "--abbrev=0", "HEAD^"],
            cwd=repo_root,
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
        rev_range = f"{prev_tag}..HEAD"
    except Exception:
        rev_range = "-n 10"

    try:
        cmd = ["git", "log", "--pretty=format:* %s"]
        if rev_range.startswith("-n"):
            cmd.extend(rev_range.split())
        else:
            cmd.append(rev_range)
        commits = subprocess.check_output(cmd, cwd=repo_root, text=True).strip()
        if commits:
            return f"# GearSetImprover Forever v{clean_ver}\n\n{commits}\n"
    except Exception:
        pass

    return f"# GearSetImprover Forever v{clean_ver}\n\nRelease v{clean_ver}.\n"


def repo_files(repo_root: Path) -> set[str]:
    """Every file of the addon's folders, as posix paths with their exact case."""
    found: set[str] = set()
    for root, dirs, files in os.walk(repo_root):
        rel_root = Path(root).relative_to(repo_root)
        dirs[:] = sorted(
            d for d in dirs if not d.startswith(".") and not (rel_root == Path(".") and d in NOT_ADDON_DIRS)
        )
        for fname in files:
            if not fname.startswith("."):
                found.add((rel_root / fname).as_posix())
    return found


def toc_entries(toc_path: Path) -> list[str]:
    """The files a TOC loads, in load order (a line's "[AllowLoadTextLocale ...]" and the like dropped)."""
    entries: list[str] = []
    for line in toc_path.read_text(encoding="utf-8").splitlines():
        line = re.sub(r"\s*\[[^\]]*\]\s*$", "", line.strip())
        if line and not line.startswith("#"):
            entries.append(line.replace("\\", "/"))
    return entries


def addon_files(repo_root: Path) -> tuple[list[str], list[str]]:
    """The files of a release and what is wrong with the tree, if anything.

    The release is the TOC, what it loads and the assets. Wrong: a loaded file that does not exist (or differs
    in case: Linux clients and CI tell the two apart), a file loaded twice, code that nothing loads, an asset no
    code names, and a file in an asset folder that is not an asset.
    """
    toc = f"{ADDON_NAME}.toc"
    have = repo_files(repo_root)
    problems: list[str] = []
    loaded: list[str] = []
    seen: set[str] = set()

    def load(rel: str, by: str) -> None:
        if rel in seen:
            problems.append(f"{rel} is loaded twice (again by {by})")
            return
        seen.add(rel)
        if rel not in have:
            problems.append(f"{by} loads {rel}, which does not exist (the case of the path counts)")
            return
        loaded.append(rel)
        if rel.lower().endswith(".xml"):
            text = (repo_root / rel).read_text(encoding="utf-8")
            folder = Path(rel).parent
            for inc in re.findall(r'<(?:Script|Include)\s+file="([^"]+)"', text):
                load((folder / inc.replace("\\", "/")).as_posix(), rel)

    for entry in toc_entries(repo_root / toc):
        load(entry, toc)

    code = "\n".join((repo_root / rel).read_text(encoding="utf-8", errors="replace") for rel in loaded)
    code += (repo_root / toc).read_text(encoding="utf-8")
    assets: list[str] = []
    licences: list[str] = []
    for rel in sorted(have - seen - {toc}):
        top = rel.split("/", 1)[0]
        folder = rel.rsplit("/", 1)[0] + "/"
        if top in ASSET_DIRS:
            if not rel.lower().endswith(ASSET_SUFFIXES):
                problems.append(f"{rel} is in an asset folder and is not an asset")
            elif Path(rel).stem not in code:
                problems.append(f"{rel}: no loaded file names this asset; delete it, or name it in the code")
            else:
                assets.append(rel)
        elif top == "Libs" and Path(rel).name in LICENCE_FILES and any(f.startswith(folder) for f in loaded):
            licences.append(rel)
        elif rel.lower().endswith(CODE_SUFFIXES):
            problems.append(f"{rel} is not loaded by {toc}: list it there or delete it")

    return [toc] + loaded + assets + licences, problems


def build_zip(repo_root: Path, out_zip: Path) -> int:
    files, problems = addon_files(repo_root)
    if problems:
        for p in problems:
            print(f"ERROR: {p}", file=sys.stderr)
        raise SystemExit(1)

    out_zip.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out_zip, "w", zipfile.ZIP_DEFLATED) as zf:
        for rel in files:
            zf.write(repo_root / rel, f"{ADDON_NAME}/{rel}")

    with zipfile.ZipFile(out_zip, "r") as zf:
        bad = zf.testzip()
        if bad is not None:
            raise RuntimeError(f"Corrupted ZIP entry detected: {bad}")

    by_top: dict[str, int] = {}
    for rel in files:
        top = rel.split("/", 1)[0] if "/" in rel else "(root)"
        by_top[top] = by_top.get(top, 0) + 1
    print("In the ZIP: " + ", ".join(f"{top} {n}" for top, n in sorted(by_top.items())))
    return len(files)


def upload_to_curseforge(
    zip_path: Path,
    project_id: str,
    version: str,
    release_type: str,
    changelog: str,
    game_versions: list[int],
    token: str,
) -> dict:
    metadata = {
        "changelog": changelog,
        "changelogType": "markdown",
        "displayName": f"GearSetImprover Forever v{version}",
        "gameVersions": game_versions,
        "releaseType": release_type,
    }

    boundary = "----GSIActionsCurseForgeBoundary987654321"
    body = bytearray()

    body.extend(f"--{boundary}\r\n".encode("utf-8"))
    body.extend(b'Content-Disposition: form-data; name="metadata"\r\n')
    body.extend(b"Content-Type: application/json\r\n\r\n")
    body.extend(json.dumps(metadata).encode("utf-8"))
    body.extend(b"\r\n")

    body.extend(f"--{boundary}\r\n".encode("utf-8"))
    body.extend(
        f'Content-Disposition: form-data; name="file"; filename="{zip_path.name}"\r\n'.encode("utf-8")
    )
    body.extend(b"Content-Type: application/zip\r\n\r\n")
    body.extend(zip_path.read_bytes())
    body.extend(b"\r\n")

    body.extend(f"--{boundary}--\r\n".encode("utf-8"))

    url = f"https://wow.curseforge.com/api/projects/{project_id}/upload-file"
    req = urllib.request.Request(url, data=bytes(body), method="POST")
    req.add_header("x-api-token", token)
    req.add_header("Content-Type", f"multipart/form-data; boundary={boundary}")
    req.add_header("User-Agent", "GearSetImprover-GitHubActions/1.0")

    try:
        with urllib.request.urlopen(req, timeout=90) as resp:
            raw = resp.read().decode("utf-8", errors="replace")
            print(f"CurseForge HTTP {resp.status}: {raw}")
            try:
                return json.loads(raw)
            except json.JSONDecodeError:
                return {"raw": raw}
    except urllib.error.HTTPError as e:
        err_body = e.read().decode("utf-8", errors="replace")
        print(f"ERROR: CurseForge HTTP {e.code} {e.reason}: {err_body}", file=sys.stderr)
        sys.exit(1)


def main() -> int:
    parser = argparse.ArgumentParser(description="Package and upload GearSetImprover to CurseForge.")
    parser.add_argument("--version", help="Release version (e.g. 1.6.2 or v1.6.2). Defaults to TOC Version.")
    parser.add_argument("--release-type", choices=("auto", "release", "beta", "alpha"), default="auto")
    parser.add_argument("--project-id", help="Override CurseForge project ID (defaults to TOC X-Curse-Project-ID).")
    parser.add_argument(
        "--game-versions",
        help="Comma-separated CurseForge gameVersion IDs (default: 17053 for WoW Forever 1.60.1).",
    )
    parser.add_argument("--out-dir", default="dist", help="Directory for packaged ZIP output.")
    parser.add_argument("--changelog-out", help="Optional path to write the extracted markdown changelog.")
    parser.add_argument("--dry-run", action="store_true", help="Build ZIP and validate metadata without uploading.")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    toc_meta = parse_toc(repo_root / f"{ADDON_NAME}.toc")

    raw_version = args.version or toc_meta.get("Version")
    if not raw_version:
        print("ERROR: Could not determine version from --version or TOC.", file=sys.stderr)
        return 1
    version = raw_version.lstrip("vV")

    project_id = args.project_id or os.environ.get("CURSEFORGE_PROJECT_ID") or toc_meta.get("X-Curse-Project-ID") or DEFAULT_PROJECT_ID
    release_type = infer_release_type(version, args.release_type)

    gv_raw = args.game_versions or os.environ.get("CURSEFORGE_GAME_VERSIONS")
    if gv_raw:
        game_versions = [int(x.strip()) for x in gv_raw.split(",") if x.strip()]
    else:
        game_versions = list(DEFAULT_GAME_VERSIONS)

    out_dir = (repo_root / args.out_dir).resolve()
    zip_path = out_dir / f"{ADDON_NAME}-{version}.zip"

    file_count = build_zip(repo_root, zip_path)
    zip_size = zip_path.stat().st_size
    print(f"Packaged {zip_path} ({file_count} files, {zip_size} bytes, integrity OK)")

    changelog = extract_changelog(repo_root, version)
    if args.changelog_out:
        Path(args.changelog_out).write_text(changelog, encoding="utf-8")

    print(
        f"Release metadata: version={version}, releaseType={release_type}, "
        f"projectId={project_id}, gameVersions={game_versions}"
    )

    if args.dry_run:
        print("Dry run enabled: skipping CurseForge upload.")
        return 0

    token = os.environ.get("CURSEFORGE_TOKEN") or os.environ.get("CF_API_KEY")
    if not token:
        print("ERROR: CURSEFORGE_TOKEN environment variable is not set.", file=sys.stderr)
        return 1

    upload_to_curseforge(
        zip_path=zip_path,
        project_id=str(project_id),
        version=version,
        release_type=release_type,
        changelog=changelog,
        game_versions=game_versions,
        token=token,
    )
    print("CurseForge upload succeeded.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
