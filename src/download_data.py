"""Download HI-Small_Trans.csv (IBM synthetic anti-money-laundering data).

Source: https://www.kaggle.com/datasets/ealtman2019/ibm-transactions-for-anti-money-laundering-aml
The file is public, so no Kaggle account or token is used.

Run from the project folder:  python src/download_data.py
"""

import base64
import hashlib
from pathlib import Path

import requests

DATASET = "ealtman2019/ibm-transactions-for-anti-money-laundering-aml"
FILE_NAME = "HI-Small_Trans.csv"
API = "https://www.kaggle.com/api/v1/datasets"

RAW_FOLDER = Path(__file__).resolve().parent.parent / "data" / "raw"
CHUNK_BYTES = 1024 * 1024  # 1 MB at a time, so the file never fills memory


def get_expected_size(session):
    """Ask Kaggle for the dataset's file list and return our file's size in bytes."""
    response = session.get(f"{API}/list/{DATASET}", timeout=60)
    response.raise_for_status()
    for file in response.json()["datasetFiles"]:
        if file["name"] == FILE_NAME:
            return file["totalBytes"]
    raise SystemExit(f"{FILE_NAME} is not in the dataset {DATASET}")


def get_expected_md5(response):
    """Read the MD5 checksum that the storage server sends, if there is one."""
    for part in response.headers.get("x-goog-hash", "").split(","):
        name, _, value = part.strip().partition("=")
        if name == "md5":
            return base64.b64decode(value).hex()
    return None


def download(session, target, expected_size):
    """Save to a .part file first, and rename it only when it is complete."""
    part_file = target.with_name(target.name + ".part")
    md5 = hashlib.md5()

    url = f"{API}/download/{DATASET}/{FILE_NAME}"
    with session.get(url, stream=True, timeout=60) as response:
        if response.status_code in (401, 403):
            raise SystemExit("Kaggle is asking for a sign-in. Stopping here.")
        response.raise_for_status()
        # A web page instead of a CSV means we were sent to a login page.
        if "text/html" in response.headers.get("content-type", ""):
            raise SystemExit("Kaggle sent a web page, not the file. Stopping here.")

        expected_md5 = get_expected_md5(response)
        with open(part_file, "wb") as output:
            for chunk in response.iter_content(CHUNK_BYTES):
                output.write(chunk)
                md5.update(chunk)

    actual_size = part_file.stat().st_size
    if actual_size != expected_size:
        raise SystemExit(f"Wrong size: got {actual_size:,}, expected {expected_size:,} bytes")
    if expected_md5 is None:
        print("The server sent no checksum, so only the size was checked.")
    elif md5.hexdigest() != expected_md5:
        raise SystemExit("Checksum does not match: the download is damaged.")
    else:
        print("Checksum matches.")

    part_file.rename(target)


def main():
    target = RAW_FOLDER / FILE_NAME
    if target.exists():
        print(f"Already here, skipping: {target} ({target.stat().st_size:,} bytes)")
        return

    RAW_FOLDER.mkdir(parents=True, exist_ok=True)
    with requests.Session() as session:
        session.trust_env = False  # do not read saved logins such as ~/.netrc
        expected_size = get_expected_size(session)
        print(f"Downloading {FILE_NAME} ({expected_size:,} bytes)...")
        download(session, target, expected_size)
    print(f"Saved to {target}")


if __name__ == "__main__":
    main()
