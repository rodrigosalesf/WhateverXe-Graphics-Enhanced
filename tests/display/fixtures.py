"""Generate synthetic characterization data for host and SDK regression tests."""
from pathlib import Path
import struct
import sys


def xyz(x, y, z):
    return b"XYZ " + bytes(4) + struct.pack(">iii", *(round(v * 65536) for v in (x, y, z)))


def text(value):
    encoded = value.encode("utf-16-be")
    return b"mluc" + bytes(4) + struct.pack(">II4sII", 1, 12, b"enUS", len(encoded), 28) + encoded


def profile():
    curve = b"curv" + bytes(4) + struct.pack(">IH", 1, round(2.2 * 256))
    tags = {
        b"desc": text("WXGE synthetic test profile"),
        b"cprt": text("Test fixture"),
        b"wtpt": xyz(0.9642, 1, 0.8249),
        b"rXYZ": xyz(0.4361, 0.2225, 0.0139),
        b"gXYZ": xyz(0.3851, 0.7169, 0.0971),
        b"bXYZ": xyz(0.1431, 0.0606, 0.7141),
        b"rTRC": curve,
        b"gTRC": curve,
        b"bTRC": curve,
    }
    header = bytearray(128)
    header[8:12] = bytes.fromhex("04300000")
    header[12:24] = b"mntrRGB XYZ "
    header[24:36] = struct.pack(">6H", 2026, 12, 9, 0, 0, 0)
    header[36:40] = b"acsp"
    header[68:80] = xyz(0.9642, 1, 0.8249)[8:]
    table = bytearray(struct.pack(">I", len(tags)))
    data = bytearray()
    for name, value in tags.items():
        offset = 128 + 4 + 12 * len(tags) + len(data)
        table += struct.pack(">4sII", name, offset, len(value))
        data += value + bytes(-len(value) % 4)
    struct.pack_into(">I", header, 0, len(header) + len(table) + len(data))
    return header + table + data


def write_fixtures(output):
    original = profile()
    (output / "valid.icc").write_bytes(original)
    for name, offset, value in (
        ("video-gamma", 132, b"vcgt"),
        ("alternate-pipeline", 132, b"A2B0"),
        ("non-display", 12, b"prtr"),
        ("non-rgb", 16, b"CMYK"),
        ("duplicate-white-point", 132, b"wtpt"),
        ("missing-red-curve", 132 + 6 * 12, b"xxxx"),
        ("offset-overflow", 136, bytes.fromhex("fffffffc")),
        ("length-overflow", 140, bytes.fromhex("ffffffff")),
        ("count-overflow", 128, bytes.fromhex("ffffffff")),
    ):
        modified = original.copy()
        modified[offset:offset + len(value)] = value
        (output / f"{name}.icc").write_bytes(modified)
    (output / "truncated.icc").write_bytes(original[:-1])


if __name__ == "__main__":
    write_fixtures(Path(sys.argv[1]))
