"""Check the native artifacts before making any registry changes."""

import gzip
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tarfile


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def verify(folder, arch):
    subprocess.run(["sha256sum", "--check", "--strict", "SHA256SUMS"], cwd=folder, check=True)
    source = json.loads((folder / "source.json").read_text())
    require(source["head"] == os.environ["GITHUB_SHA"] and
            source["tree"] == os.environ["SOURCE_TREE"], "Wrong source")
    checks = (folder / "checks.txt").read_text().splitlines()
    require(sum(line.startswith("PASS ") for line in checks) == 25 and
            {"RUNTIME_SMOKE_PASS", "SEED_RUNTIME_ACCEPTANCE_PASS"} <= set(checks),
            "Incomplete production checks")
    require(json.loads((folder / "packages.json").read_text())["below_fixed"] == 0,
            "Unapplied distribution fixes")

    image = folder / "image.tar.gz"
    expected = (folder / "config.txt").read_text().strip()
    with tarfile.open(image, "r:gz") as archive:
        manifest, = json.load(archive.extractfile("manifest.json"))
        require(manifest["RepoTags"] == [f"qualified:{arch}"], "Unexpected archive tags")
        raw = archive.extractfile(manifest["Config"]).read()
        require("sha256:" + hashlib.sha256(raw).hexdigest() == expected, "Config digest mismatch")
        config = json.loads(raw)
        require((config["os"], config["architecture"], config["config"]["User"]) ==
                ("linux", arch, "rails:rails"), "Wrong image platform or user")
        labels = config["config"]["Labels"]
        repo = os.environ["GITHUB_SERVER_URL"] + "/" + os.environ["GITHUB_REPOSITORY"]
        require(labels["org.opencontainers.image.source"] == repo and
                labels["org.opencontainers.image.revision"] == source["head"], "Wrong OCI labels")

        layers = config["rootfs"]["diff_ids"]
        require(layers and len(layers) == len(manifest["Layers"]), "Wrong layer count")
        for name, digest in zip(manifest["Layers"], layers):
            with archive.extractfile(name) as layer:
                data = gzip.GzipFile(fileobj=layer) if layer.peek(2)[:2] == b"\x1f\x8b" else layer
                actual = hashlib.file_digest(data, "sha256").hexdigest()
                require("sha256:" + actual == digest, f"Layer mismatch in {name}")

    subprocess.run(["docker", "load", "--input", image], check=True)
    loaded = subprocess.check_output(
        ["docker", "image", "inspect", "--format", "{{.Id}}", f"qualified:{arch}"], text=True
    ).strip()
    require(loaded == expected, "Loaded image differs from the tested config")
    print(f"{arch} verified {expected}, {len(layers)} layers, {source['files']} files")
    return source


if __name__ == "__main__":
    root = Path(sys.argv[1])
    amd = verify(root / "docker-amd64", "amd64")
    arm = verify(root / "docker-arm64", "arm64")
    require(amd == arm, "Native runners built different source archives")
