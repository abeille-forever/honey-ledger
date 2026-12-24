"""Build a Honey Ledger release and upload it to CurseForge.

Used by .github/workflows/release.yml when a tag like v0.4.5 is pushed.
It can also be run by hand:  python .github/scripts/release.py v0.4.5 --dry-run

Steps:
  1. check that the tag matches "## Version" in HoneyLedger/HoneyLedger.toc;
  2. take this version's notes from HoneyLedger/CHANGELOG.md (they must exist);
  3. build dist/HoneyLedger-<version>.zip, dist/notes.md (this version, for GitHub)
     and dist/curseforge.md (this version and the older ones, for CurseForge);
  4. unless --dry-run, upload the zip to CurseForge.

The CurseForge game versions come from "## Interface" in the .toc
(16002 -> "1.60.2"), so there is nothing else to keep up to date.
0.x versions are uploaded as Beta, 1.0.0 and later as Release.

Environment for the upload: CF_API_KEY (CurseForge API token, a GitHub secret)
and CF_PROJECT_ID (the project number shown on the CurseForge project page).
"""
import json, os, re, sys, uuid, zipfile, urllib.request, urllib.error

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ADDON = os.path.join(ROOT, "HoneyLedger")
DIST = os.path.join(ROOT, "dist")
CHANGELOG_URL = "https://github.com/abeille-forever/honey-ledger/blob/main/HoneyLedger/CHANGELOG.md"
SHOWN_VERSIONS = 15     # how many versions the CurseForge changelog shows
API = os.environ.get("CF_API_BASE", "https://wow.curseforge.com")


def fail(msg):
    print("ERROR: " + msg)
    sys.exit(1)


def read_toc():
    text = open(os.path.join(ADDON, "HoneyLedger.toc"), encoding="utf-8").read()
    version = re.search(r"^## Version:\s*(\S+)", text, re.M)
    interface = re.search(r"^## Interface:\s*(.+)$", text, re.M)
    if not version or not interface:
        fail("HoneyLedger.toc needs '## Version' and '## Interface' lines")
    numbers = [int(n) for n in re.findall(r"\d+", interface.group(1))]
    return version.group(1), numbers


def interface_to_game_version(n):
    """WoW encodes 1.60.2 as 16002: major * 10000 + minor * 100 + patch."""
    return "%d.%d.%d" % (n // 10000, (n // 100) % 100, n % 100)


def changelog(version):
    """Return (notes of this version, notes to show on CurseForge).

    CurseForge gets this version first, then the older ones, so players can catch up in one place.
    """
    text = open(os.path.join(ADDON, "CHANGELOG.md"), encoding="utf-8").read()
    parts = re.split(r"^(?=## \[)", text, flags=re.M)[1:]
    names = [re.match(r"## \[([^\]]+)\]", p).group(1) for p in parts]
    if version not in names:
        fail("no notes for %s in CHANGELOG.md: add a '## [%s] - YYYY-MM-DD' section first" % (version, version))
    first = names.index(version)
    head, _, body = parts[first].partition("\n")
    if not re.fullmatch(r"## \[[^\]]+\] - \d{4}-\d\d-\d\d", head.strip()):
        fail("the title of %s in CHANGELOG.md must look like '## [%s] - YYYY-MM-DD'" % (version, version))
    if not body.strip():
        fail("the notes of %s in CHANGELOG.md are empty" % version)
    link = "[Full changelog](%s)" % CHANGELOG_URL
    shown = "\n\n".join(p.strip() for p in parts[first:first + SHOWN_VERSIONS])
    return body.strip() + "\n\n" + link, shown + "\n\n" + link


def build_zip(version):
    os.makedirs(DIST, exist_ok=True)
    path = os.path.join(DIST, "HoneyLedger-%s.zip" % version)
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        for root, _, files in os.walk(ADDON):
            for name in sorted(files):
                full = os.path.join(root, name)
                z.write(full, os.path.join("HoneyLedger", os.path.relpath(full, ADDON)))
    return path


def request(method, url, token, body=None, content_type=None):
    req = urllib.request.Request(url, data=body, method=method)
    req.add_header("X-Api-Token", token)
    if content_type:
        req.add_header("Content-Type", content_type)
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.loads(r.read().decode("utf-8") or "null")
    except urllib.error.HTTPError as e:
        fail("CurseForge answered %s on %s: %s" % (e.code, url, e.read().decode("utf-8", "replace")[:500]))
    except urllib.error.URLError as e:
        fail("could not reach %s: %s" % (url, e.reason))


def game_version_ids(token, names):
    known = request("GET", API + "/api/game/versions", token)
    by_name = {}
    for v in known:
        by_name.setdefault(v["name"], v["id"])
    ids = []
    for name in names:
        if name in by_name:
            ids.append(by_name[name])
        else:
            print("warning: CurseForge has no game version named %s, skipped" % name)
    if not ids:
        close = sorted(n for n in by_name if n.split(".")[0] == names[0].split(".")[0])[-15:]
        fail("none of %s exist on CurseForge. Closest names: %s" % (names, close))
    return ids


def upload(path, version, notes, ids, token, project):
    metadata = {
        "displayName": "Honey Ledger %s" % version,
        "changelog": notes,
        "changelogType": "markdown",
        "gameVersions": ids,
        "releaseType": "beta" if version.startswith("0.") else "release",
    }
    boundary = uuid.uuid4().hex
    data = open(path, "rb").read()
    body = b"".join([
        b"--%s\r\n" % boundary.encode(),
        b'Content-Disposition: form-data; name="metadata"\r\n\r\n',
        json.dumps(metadata).encode("utf-8"), b"\r\n",
        b"--%s\r\n" % boundary.encode(),
        b'Content-Disposition: form-data; name="file"; filename="%s"\r\n' % os.path.basename(path).encode(),
        b"Content-Type: application/zip\r\n\r\n", data, b"\r\n",
        b"--%s--\r\n" % boundary.encode(),
    ])
    url = "%s/api/projects/%s/upload-file" % (API, project)
    result = request("POST", url, token, body, "multipart/form-data; boundary=" + boundary)
    print("uploaded to CurseForge as %s, file id %s" % (metadata["releaseType"], (result or {}).get("id")))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    dry = "--dry-run" in sys.argv
    if len(args) != 1:
        fail("usage: release.py v<version> [--dry-run]")
    tag = args[0]
    version, interfaces = read_toc()
    if tag != "v" + version:
        fail("tag %s does not match the .toc version %s (expected tag v%s)" % (tag, version, version))
    notes, history = changelog(version)
    names = [interface_to_game_version(n) for n in interfaces]
    path = build_zip(version)
    open(os.path.join(DIST, "notes.md"), "w", encoding="utf-8").write(notes + "\n")
    open(os.path.join(DIST, "curseforge.md"), "w", encoding="utf-8").write(history + "\n")
    print("version %s, game versions %s, built %s" % (version, ", ".join(names), os.path.relpath(path, ROOT)))
    if dry:
        print("dry run: nothing uploaded")
        return
    token, project = os.environ.get("CF_API_KEY"), os.environ.get("CF_PROJECT_ID")
    if not token or not project:
        fail("CF_API_KEY and CF_PROJECT_ID must be set (GitHub: Settings > Secrets and variables > Actions)")
    upload(path, version, history, game_version_ids(token, names), token, project)


if __name__ == "__main__":
    main()
