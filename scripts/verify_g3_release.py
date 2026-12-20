"""Verify the published G3 source snapshot and firmware without rebuilding."""
from pathlib import Path
import hashlib
import json
from record_g1r_inputs import snapshot

ROOT = Path(__file__).resolve().parents[1]
manifest = json.loads((ROOT / "reports/g3_release_manifest.json").read_text(encoding="utf-8"))
actual = snapshot()
if actual != manifest["inputs"]:
    raise SystemExit("G3 release source or project metadata no longer matches the published snapshot.")
for entry in manifest["artifacts"]:
    path = ROOT / entry["path"]
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if path.stat().st_size != entry["bytes"] or digest != entry["sha256"]:
        raise SystemExit(f"Firmware mismatch: {entry['path']}")
    print(f"PASS {entry['path']}")
print(f"PASS {len(actual['source_sha256'])} build inputs and semantic project hash.")
print("Published V11-G3 source + firmware identity verified. This is not a fresh FPGA build or board test.")
