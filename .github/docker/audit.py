import collections, functools, hashlib, json, subprocess, sys
from pathlib import Path

evidence, tracker_path = map(Path, sys.argv[1:3])
tracker_bytes = tracker_path.read_bytes()
tracker = json.loads(tracker_bytes)
os_release = dict(line.split("=", 1) for line in (evidence / "os-release.txt").read_text().splitlines() if "=" in line)
release = os_release["VERSION_CODENAME"].strip('"')
packages = {}
for line in (evidence / "packages.tsv").read_text().splitlines():
    binary, source, version, binary_version = line.split("\t")
    assert all((binary, source, version, binary_version))
    packages.setdefault((source, version), []).append(binary)
assert len(packages) > 40 and tracker and set(tracker).intersection(key[0] for key in packages)

@functools.lru_cache(None)
def below(installed, fixed):
    result = subprocess.run(["dpkg", "--compare-versions", installed, "lt", fixed], check=False)
    assert result.returncode in (0, 1)
    return result.returncode == 0

counts = collections.Counter()
findings = []
for (source, installed), binaries in sorted(packages.items()):
    for cve, item in tracker.get(source, {}).items():
        current = item.get("releases", {}).get(release)
        if not current:
            continue
        state = current.get("status")
        fixed = current.get("fixed_version")
        if state == "resolved" and fixed and fixed != "0" and below(installed, fixed):
            category = "below_fixed"
        elif state in ("open", "undetermined"):
            category = state
        else:
            continue
        counts[category] += 1
        findings.append({"source_package": source, "installed": installed, "cve": cve, "category": category, "tracker": current})
summary = {"release": release, "source_version_pairs": len(packages), "binary_packages": sum(map(len, packages.values())), "tracker_sha256": hashlib.sha256(tracker_bytes).hexdigest(), "counts": {key: counts[key] for key in ("below_fixed", "open", "undetermined")}, "scope": "Debian package and CVE comparison"}
(evidence / "os-findings.json").write_text(json.dumps({"summary": summary, "findings": findings}, indent=2))
print(json.dumps(summary, indent=2))
