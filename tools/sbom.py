"""Generate SPDX metadata for release files, with their measured checksums."""
import hashlib
import json
import os
from datetime import datetime, timezone
from pathlib import Path
import subprocess
import sys


def main():
    dist = Path(sys.argv[1])
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
    epoch = os.environ.get("SOURCE_DATE_EPOCH")
    created = datetime.fromtimestamp(int(epoch), timezone.utc) if epoch else datetime.now(timezone.utc)
    files = []
    relationships = [
        {"spdxElementId": "SPDXRef-DOCUMENT", "relationshipType": "DESCRIBES",
         "relatedSpdxElement": "SPDXRef-Companion"},
    ]
    for index, path in enumerate(sorted(item for item in dist.iterdir()
                                         if item.suffix in {".pkg", ".zip", ".sh"})):
        identifier = f"SPDXRef-Artifact-{index}"
        with path.open("rb") as stream:
            sha256 = hashlib.file_digest(stream, "sha256").hexdigest()
            stream.seek(0)
            sha1 = hashlib.file_digest(stream, "sha1").hexdigest()
        files.append({
            "SPDXID": identifier,
            "fileName": f"./{path.name}",
            "checksums": [{"algorithm": "SHA256", "checksumValue": sha256},
                          {"algorithm": "SHA1", "checksumValue": sha1}],
            "copyrightText": "NOASSERTION",
        })
        relationships.append({"spdxElementId": "SPDXRef-DOCUMENT",
                              "relationshipType": "DESCRIBES", "relatedSpdxElement": identifier})
    data = {
        "spdxVersion": "SPDX-2.3",
        "dataLicense": "CC0-1.0",
        "SPDXID": "SPDXRef-DOCUMENT",
        "name": "WhateverXe-Graphics-Enhanced-1.0.0",
        "documentNamespace": f"https://github.com/rodrigosalesf/WhateverXe-Graphics-Enhanced/spdx/{revision}/{created.timestamp():.0f}",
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
