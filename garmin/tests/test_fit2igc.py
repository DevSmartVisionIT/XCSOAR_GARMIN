import struct
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import fit2igc  # noqa: E402


def definition(local, number, fields, developer=()):
    head = 0x40 | local | (0x20 if developer else 0)
    out = struct.pack("<BBBHB", head, 0, 0, number, len(fields))
    out += b"".join(struct.pack("BBB", *f) for f in fields)
    if developer:
        out += struct.pack("B", len(developer)) + b"".join(struct.pack("BBB", *f) for f in developer)
    return out


def sample():
    body = definition(0, 206, [(0, 1, 2), (1, 1, 2), (2, 1, 2), (3, 10, 7)])
    body += struct.pack("<BBBB10s", 0, 0, 0, 0x88, b"press_alt")
    body += definition(1, 20, [(253, 4, 0x86), (0, 4, 0x85), (1, 4, 0x85), (2, 2, 0x84)],
                       [(0, 4, 0)])
    lat = round(-27.9 * 2 ** 31 / 180)
    lon = round(-53.3 * 2 ** 31 / 180)
    body += struct.pack("<BIiiHf", 1, 0, lat, lon, (600 + 500) * 5, 561.4)
    body += struct.pack("<BIiiHf", 1, 1, 0x7FFFFFFF, 0x7FFFFFFF, 0xFFFF, 562.0)
    return struct.pack("<BBHI4s", 12, 16, 2132, len(body), b".FIT") + body + b"\0\0"


class Fit2IgcTest(unittest.TestCase):
    def test_position_pressure_and_gps_altitude(self):
        text = fit2igc.igc(fit2igc.fixes(sample()))
        records = [line for line in text.split("\r\n") if line.startswith("B")]
        self.assertEqual(records, ["B0000002754000S05318000WA0056100600"])
        self.assertIn("HFDTEDATE:311289,01", text)
        self.assertNotIn("\r\nG", text)

    def test_file_without_positions_is_refused(self):
        with self.assertRaises(ValueError):
            fit2igc.igc([])


if __name__ == "__main__":
    unittest.main()
