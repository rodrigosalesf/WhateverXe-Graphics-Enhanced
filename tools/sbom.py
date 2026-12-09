"""Generate SPDX metadata for release files, with their measured checksums."""
import argparse
import hashlib
import json
import os
from datetime import datetime, timezone
from pathlib import Path
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--source", action="store_true")
    options = parser.parse_args()
    dist = options.output
    dist.mkdir(parents=True, exist_ok=True)
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
    epoch = os.environ.get("SOURCE_DATE_EPOCH")
    created = datetime.fromtimestamp(int(epoch), timezone.utc) if epoch else datetime.now(timezone.utc)
    files = []
    relationships = [
        {"spdxElementId": "SPDXRef-DOCUMENT", "relationshipType": "DESCRIBES",
         "relatedSpdxElement": "SPDXRef-Companion"},
    ]
    if options.source:
        listed = subprocess.check_output(["git", "ls-files", "-z"]).decode().strip("\0")
        paths = [Path(name) for name in listed.split("\0") if name]
    else:
        paths = sorted(item for item in dist.iterdir() if item.suffix in {".pkg", ".zip", ".sh"})
    for index, path in enumerate(paths):
        identifier = f"SPDXRef-File-{index}"
        sha256 = hashlib.sha256()
        sha1 = hashlib.sha1(usedforsecurity=False)
        with path.open("rb") as stream:
            for chunk in iter(lambda: stream.read(128 * 1024), b""):
                sha256.update(chunk)
                sha1.update(chunk)
        files.append({
            "SPDXID": identifier,
            "fileName": f"./{path.as_posix() if options.source else path.name}",
            "checksums": [{"algorithm": "SHA256", "checksumValue": sha256.hexdigest()},
                          {"algorithm": "SHA1", "checksumValue": sha1.hexdigest()}],
            "copyrightText": "NOASSERTION",
        })
        relationships.append({"spdxElementId": "SPDXRef-DOCUMENT",
                              "relationshipType": "DESCRIBES", "relatedSpdxElement": identifier})
    scope = "source" if options.source else "release"
    data = {
        "spdxVersion": "SPDX-2.3",
        "dataLicense": "CC0-1.0",
        "SPDXID": "SPDXRef-DOCUMENT",
        "name": f"WhateverXe-Graphics-Enhanced-1.0.0-{scope}",
        "documentNamespace": f"https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/spdx/{scope}/{revision}/{created.timestamp():.0f}",
        "creationInfo": {"creators": ["Tool: WhateverXe-Graphics-Enhanced release tooling"],
                         "created": created.strftime("%Y-%m-%dT%H:%M:%SZ")},
        "packages": [{
            "SPDXID": "SPDXRef-Companion",
            "name": "WhateverXe-Graphics-Enhanced",
            "versionInfo": "1.0.0",
            "downloadLocation": "NOASSERTION",
            "filesAnalyzed": False,
            "licenseDeclared": "BSD-3-Clause",
            "copyrightText": "NOASSERTION",
            "comment": "Swift and C++ code use Apple SDK platform frameworks. WhateverXe, Lilu, and "
                       "WhateverXe Graphics are external runtime inputs and are absent from this distribution.",
            "sourceInfo": f"Git commit {revision}",
        }],
        "files": files,
        "relationships": relationships,
    }
    (dist / "SBOM.json").write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")


if __name__ == "__main__":
    main()
