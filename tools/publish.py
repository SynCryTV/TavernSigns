"""Mirror both validated GitHub release assets into the Tavern Signs project."""
import hashlib
import http.client
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import zipfile

from package import EDITION, ROOT

PROJECT = 1814332
REPO = "SynCryTV/TavernSigns"
TYPES = {"Retail": 517, "Forever": 88568}


def github(endpoint, *args):
    raw = subprocess.check_output(["gh", "api", f"repos/{REPO}/{endpoint}", *args])
    return json.loads(raw)


def curseforge(endpoint, body=None, content_type=None):
    token = os.environ.get("CURSEFORGE_API_TOKEN", "").strip()
    if not token:
        raise ValueError("CURSEFORGE_API_TOKEN is missing")
    headers = {"X-Api-Token": token, "User-Agent": "TavernSigns-Release", "Accept": "application/json"}
    if content_type:
        headers["Content-Type"] = content_type
    conn = http.client.HTTPSConnection("wow.curseforge.com", timeout=90)
    try:
        conn.request("GET" if body is None else "POST", "/api/" + endpoint, body, headers)
        res = conn.getresponse()
        data = res.read()
        if not 200 <= res.status < 300:
            raise RuntimeError(f"CurseForge {endpoint} returned HTTP {res.status}")
        return json.loads(data)
    finally:
        conn.close()


def upload(path, meta):
    boundary = os.urandom(24).hex()
    body = (f'--{boundary}\r\nContent-Disposition: form-data; name="metadata"\r\n\r\n'
            f'{json.dumps(meta)}\r\n--{boundary}\r\n'
            f'Content-Disposition: form-data; name="file"; filename="{path.name}"\r\n'
            'Content-Type: application/zip\r\n\r\n').encode()
    body += path.read_bytes() + f"\r\n--{boundary}--\r\n".encode()
    result = curseforge(f"projects/{PROJECT}/upload-file", body, f"multipart/form-data; boundary={boundary}")
    file_id = int(result["id"])
    if file_id <= 0:
        raise ValueError("Missing CurseForge file ID")
    return file_id


def metadata(edition, tag, body, versions):
    interface = EDITION[edition]
    name = f"{interface // 10000}.{interface // 100 % 100}.{interface % 100}"
    ids = [row["id"] for row in versions if row.get("gameVersionTypeID") == TYPES[edition]
           and row.get("name") == name]
    if len(ids) != 1 or not body.strip():
        raise ValueError(f"Check CurseForge version for {edition} {name} and release notes")
    return {"displayName": f"Tavern Signs {edition} {tag}", "releaseType": "release",
            "gameVersions": ids, "isMarkedForManualRelease": False,
            "changelog": body.strip(), "changelogType": "markdown"}


def verify_asset(path, digest, reference):
    if digest != "sha256:" + hashlib.sha256(path.read_bytes()).hexdigest():
        raise ValueError(f"Digest mismatch for {path.name}")
    # Windows and Linux may compress identical files differently.
    with zipfile.ZipFile(reference) as expected, zipfile.ZipFile(path) as actual:
        if sorted(actual.namelist()) != sorted(expected.namelist()):
            raise ValueError(f"Unrecognized archive layout in {path.name}")
        for item in expected.infolist():
            if (actual.getinfo(item.filename).file_size != item.file_size
                    or actual.read(item.filename) != expected.read(item)):
                raise ValueError(f"{item.filename} differs from tested build in {path.name}")


def prepare_assets(release, sha, folder):
    tag = release["tag_name"]
    files = {edition: ROOT / "build" / f"TavernSigns-{tag[1:]}-{edition}.zip" for edition in EDITION}
    if not all(path.is_file() for path in files.values()):
        raise ValueError("Check release tag against the tested addon version")
    missing = [path for path in files.values()
               if not any(a["name"] == path.name for a in release["assets"])]
    if missing:
        if sha != os.environ["GITHUB_SHA"]:
            raise ValueError("Only attach new assets from the tagged commit")
        subprocess.run(["gh", "release", "upload", tag, "--repo", REPO, *missing], check=True)
        release = github(f"releases/{release['id']}")
    for path in files.values():
        asset, = [a for a in release["assets"] if a["name"] == path.name and a["state"] == "uploaded"]
        subprocess.run(["gh", "release", "download", tag, "--repo", REPO, "--pattern", path.name,
                        "--dir", folder], check=True)
        verify_asset(folder / path.name, asset["digest"], path)
    return {edition: folder / path.name for edition, path in files.items()}


def sync():
    release = github("releases/latest")
    tag = release["tag_name"]
    if release["draft"] or release["prerelease"] or not re.fullmatch(r"v\d+\.\d+\.\d+", tag):
        raise ValueError("Expected a stable vX.Y.Z release")
    if os.getenv("EXPECTED_TAG") and os.environ["EXPECTED_TAG"] != tag:
        print(f"Skipping older release. Latest is {tag}.")
        return
    sha = github(f"commits/{tag}")["sha"]
    if os.getenv("EXPECTED_TAG") and sha != os.environ["GITHUB_SHA"]:
        raise ValueError("The tag moved after release")
    statuses = github(f"commits/{sha}/statuses?per_page=100")
    pending = {}
    for edition in EDITION:
        context = f"curseforge/{tag}/{edition}"
        done = next((s for s in statuses if s["context"] == context and s["state"] == "success"), None)
        if done:
            print(f"Already uploaded {edition} {tag}. {done['target_url']}")
        else:
            pending[edition] = context
    if not pending:
        return

    with tempfile.TemporaryDirectory() as work:
        paths = prepare_assets(release, sha, Path(work))
        versions = curseforge("game/wow/versions")
        # Resolve both editions before making the first irreversible request.
        metas = {e: metadata(e, tag, release["body"] or "", versions) for e in EDITION}
        for edition, context in pending.items():
            current = github("releases/latest")
            if current["id"] != release["id"] or current["tag_name"] != tag:
                raise RuntimeError("The latest release changed while preparing the upload")
            file_id = upload(paths[edition], metas[edition])
            url = f"https://www.curseforge.com/wow/addons/tavern-signs/files/{file_id}"
            print(f"CurseForge accepted {edition} {tag}. {url}", flush=True)
            github(f"statuses/{sha}", "-f", "state=success", "-f", f"context={context}",
                   "-f", f"target_url={url}", "-f", f"description=CurseForge file {file_id}")
            with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as log:
                print(f"[Tavern Signs {edition} {tag}]({url}) submitted.\n", file=log)


if __name__ == "__main__":
    sync()
