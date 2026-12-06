#!/usr/bin/env python3
"""
UZHAVAN360 Official Indian LGD Location Master Importer

Imports verified administrative hierarchy records (Country -> State -> District ->
Taluk -> Panchayat / Village) from an official Local Government Directory (LGD)
CSV file exported from https://lgdirectory.gov.in/ into PostgreSQL / Supabase.

Usage:
  export SUPABASE_URL="https://<project-ref>.supabase.co"
  export SUPABASE_SERVICE_ROLE_KEY="<service-role-key>"
  python scripts/import_lgd_locations.py --csv lgd_tamilnadu_villages.csv

Required CSV columns:
  lgd_code,country,state,district,taluk,panchayat_village,pincode
"""

import argparse
import csv
import json
import os
import sys
import urllib.error
import urllib.request


def load_csv_rows(csv_path: str) -> list[dict]:
    records = []
    with open(csv_path, mode="r", encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        required = {"lgd_code", "district", "taluk", "panchayat_village"}
        if not reader.fieldnames or not required.issubset(set(reader.fieldnames)):
            raise ValueError(
                f"CSV must contain columns: {sorted(required)}. Found: {reader.fieldnames}"
            )

        for row in reader:
            lgd_code = (row.get("lgd_code") or "").strip()
            district = (row.get("district") or "").strip()
            taluk = (row.get("taluk") or "").strip()
            panchayat = (row.get("panchayat_village") or "").strip()
            if not (lgd_code and district and taluk and panchayat):
                continue

            records.append(
                {
                    "lgd_code": lgd_code,
                    "country": (row.get("country") or "India").strip(),
                    "state": (row.get("state") or "Tamil Nadu").strip(),
                    "district": district,
                    "taluk": taluk,
                    "panchayat_village": panchayat,
                    "pincode": (row.get("pincode") or "").strip() or None,
                    "is_verified_lgd": True,
                }
            )
    return records


def upsert_batch(supabase_url: str, service_key: str, batch: list[dict]) -> None:
    endpoint = f"{supabase_url.rstrip('/')}/rest/v1/locations?on_conflict=country,state,district,taluk,panchayat_village"
    payload = json.dumps(batch).encode("utf-8")
    req = urllib.request.Request(
        endpoint,
        data=payload,
        method="POST",
        headers={
            "apikey": service_key,
            "Authorization": f"Bearer {service_key}",
            "Content-Type": "application/json",
            "Prefer": "resolution=merge-duplicates,return=minimal",
        },
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        if resp.status not in (200, 201, 204):
            raise RuntimeError(f"Unexpected HTTP status {resp.status}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Import LGD locations into UZHAVAN360")
    parser.add_argument("--csv", required=True, help="Path to LGD CSV file")
    parser.add_argument("--batch-size", type=int, default=200)
    args = parser.parse_args()

    supabase_url = os.environ.get("SUPABASE_URL", "").strip()
    service_key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()
    if not supabase_url or not service_key:
        print("Error: Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY.", file=sys.stderr)
        return 1

    records = load_csv_rows(args.csv)
    print(f"Loaded {len(records)} verified LGD records from {args.csv}")

    for i in range(0, len(records), args.batch_size):
        chunk = records[i : i + args.batch_size]
        upsert_batch(supabase_url, service_key, chunk)
        print(f"Imported records {i + 1}..{i + len(chunk)}")

    print("LGD Location Master import completed successfully.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
