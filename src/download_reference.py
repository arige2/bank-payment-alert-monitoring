"""Download the public sanctions lists into data/raw/reference.

Each list comes from its official publisher:
  - OFAC SDN list                  (US Treasury)
  - UK Sanctions List              (UK government)
  - UN Security Council list       (United Nations)

These lists name real people and companies. The payments in this project are
synthetic (made up), so never link a real name from a list to a payment.

Run from the project folder:  python src/download_reference.py
A list that is already here is skipped. To get a newer copy, delete it first.
"""

import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path
from xml.etree import ElementTree

import requests

REFERENCE_FOLDER = Path(__file__).resolve().parent.parent / "data" / "raw" / "reference"
MANIFEST_FILE = REFERENCE_FOLDER / "manifest.json"
CHUNK_BYTES = 1024 * 1024

# "root" is the first tag we expect inside the file. It proves that we got the
# list and not an error page or a sign-in page.
SOURCES = [
    {
        "name": "ofac_sdn",
        "publisher": "US Treasury, Office of Foreign Assets Control (OFAC)",
        "url": "https://sanctionslistservice.ofac.treas.gov/api/PublicationPreview/exports/SDN.XML",
        "file": "ofac_sdn.xml",
        "root": "sdnList",
    },
    {
        "name": "uk_sanctions_list",
        "publisher": "UK Foreign, Commonwealth & Development Office (FCDO)",
        "url": "https://sanctionslist.fcdo.gov.uk/docs/UK-Sanctions-List.xml",
        "file": "uk_sanctions_list.xml",
        "root": "Designations",
    },
    {
        "name": "un_consolidated",
        "publisher": "United Nations Security Council",
        "url": "https://scsanctions.un.org/resources/xml/en/consolidated.xml",
        "file": "un_consolidated.xml",
        "root": "CONSOLIDATED_LIST",
    },
]


def get_root_tag(path):
    """Return the name of the first XML tag, without its namespace."""
    for _, element in ElementTree.iterparse(path, events=("start",)):
        return element.tag.split("}")[-1]


def download(session, source):
    """Download one list, check it, and return its manifest entry."""
    target = REFERENCE_FOLDER / source["file"]
    part_file = target.with_name(target.name + ".part")
    sha256 = hashlib.sha256()

    with session.get(source["url"], stream=True, timeout=120) as response:
        response.raise_for_status()  # blocked (403) or missing (404) stops here
        expected_size = response.headers.get("content-length")
        with open(part_file, "wb") as output:
            for chunk in response.iter_content(CHUNK_BYTES):
                output.write(chunk)
                sha256.update(chunk)

    size = part_file.stat().st_size
    if expected_size and size != int(expected_size):
        raise ValueError(f"got {size:,} bytes, expected {int(expected_size):,}")
    root = get_root_tag(part_file)
    if root != source["root"]:
        raise ValueError(f"expected an XML file starting with {source['root']}, got {root}")

    part_file.rename(target)
    return {
        "publisher": source["publisher"],
        "source_url": source["url"],
        "file": source["file"],
        "downloaded_at_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "size_bytes": size,
        "sha256": sha256.hexdigest(),
    }


def main():
    REFERENCE_FOLDER.mkdir(parents=True, exist_ok=True)
    manifest = json.loads(MANIFEST_FILE.read_text()) if MANIFEST_FILE.exists() else {}
    failed = []

    with requests.Session() as session:
        session.trust_env = False  # do not read saved logins such as ~/.netrc
        session.headers["Accept-Encoding"] = "identity"  # so the size can be checked
        for source in SOURCES:
            name = source["name"]
            if name in manifest and (REFERENCE_FOLDER / source["file"]).exists():
                print(f"{name}: already here, skipping")
                continue
            # One list failing must not stop the others.
            try:
                manifest[name] = download(session, source)
            except (requests.RequestException, ValueError, ElementTree.ParseError) as error:
                print(f"{name}: FAILED - {error}")
                failed.append(name)
                continue
            MANIFEST_FILE.write_text(json.dumps(manifest, indent=2) + "\n")
            print(f"{name}: saved {manifest[name]['size_bytes']:,} bytes")

    if failed:
        raise SystemExit(f"Not downloaded: {', '.join(failed)}")


if __name__ == "__main__":
    main()
