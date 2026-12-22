"""Make a small, repeatable sample of HI-Small_Trans.csv for quick testing.

WARNING: the sample is NOT representative of the full data.
It keeps EVERY laundering row but only some of the normal rows, so its
laundering rate is much higher than the real one. Use it to test code.
Never report its laundering rate as a result: use the full file for that.

Run from the project folder:  python src/make_sample.py
"""

import csv
from pathlib import Path

import pandas as pd

DATA_FOLDER = Path(__file__).resolve().parent.parent / "data"
RAW_FILE = DATA_FOLDER / "raw" / "HI-Small_Trans.csv"
SAMPLE_FILE = DATA_FOLDER / "sample" / "HI-Small_Trans_sample.csv"

SAMPLE_ROWS = 100_000
SEED = 42  # the same seed picks the same rows every time
CHUNK_ROWS = 500_000  # read in pieces, so the full file never fills memory
LABEL = "Is Laundering"


def choose_rows(labels):
    """Return the row numbers to keep: all laundering rows + random normal rows."""
    laundering = labels[labels == 1]
    normal = labels[labels == 0]
    normal_needed = SAMPLE_ROWS - len(laundering)
    picked_normal = normal.sample(n=normal_needed, random_state=SEED)
    return laundering.index.union(picked_normal.index)


def main():
    # Pass 1: read only the label column, which is small.
    labels = pd.read_csv(RAW_FILE, usecols=[LABEL])[LABEL]
    keep = choose_rows(labels)

    # The file has two columns called "Account". pandas would rename the second
    # one "Account.1", so we save the original header and write that instead.
    with open(RAW_FILE, newline="") as file:
        original_header = next(csv.reader(file))

    # Pass 2: read everything as text (bank codes such as "010" keep their
    # leading zero) and keep only the chosen rows, in their original order.
    chunks = pd.read_csv(RAW_FILE, dtype=str, keep_default_na=False, chunksize=CHUNK_ROWS)
    sample = pd.concat(chunk[chunk.index.isin(keep)] for chunk in chunks)

    SAMPLE_FILE.parent.mkdir(parents=True, exist_ok=True)
    sample.to_csv(SAMPLE_FILE, index=False, header=original_header)

    full_laundering = int((labels == 1).sum())
    sample_laundering = int((sample[LABEL] == "1").sum())
    print(f"Full file: {len(labels):,} rows, {full_laundering:,} laundering "
          f"({full_laundering / len(labels):.4%})")
    print(f"Sample:    {len(sample):,} rows, {sample_laundering:,} laundering "
          f"({sample_laundering / len(sample):.4%}) <- higher on purpose")
    print(f"Saved to {SAMPLE_FILE}")


if __name__ == "__main__":
    main()
