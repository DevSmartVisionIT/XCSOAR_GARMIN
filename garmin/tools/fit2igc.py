"""Turns the watch's FIT activity into a backup IGC file.

Usage: python fit2igc.py flight.fit [flight.igc]

The result is NOT from an IGC-approved recorder and carries no signature (no G
record). Keep the file from your approved logger as the official one.
"""
import struct
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

FIT_EPOCH = datetime(1989, 12, 31, tzinfo=timezone.utc)
# FIT base type number -> (struct code, invalid value)
BASE = {0: ("B", 0xFF), 1: ("b", 0x7F), 2: ("B", 0xFF), 3: ("h", 0x7FFF), 4: ("H", 0xFFFF),
        5: ("i", 0x7FFFFFFF), 6: ("I", 0xFFFFFFFF), 8: ("f", None), 9: ("d", None),
        10: ("B", 0), 11: ("H", 0), 12: ("I", 0)}


def _value(raw, base, endian):
    code, invalid = BASE.get(base & 0x1F, (None, None))
    if code is None or len(raw) < struct.calcsize(code):
        return None
    value = struct.unpack_from(endian + code, raw)[0]
    if code in "fd":
        return None if value != value else value
    return None if value == invalid else value


def messages(data):
    """Yields (global message number, {field: value}, {developer name: value})."""
    header = data[0]
    end = header + struct.unpack_from("<I", data, 4)[0]
    at = header
    kinds, names = {}, {}
    clock = None
    while at < end:
        head = data[at]
        at += 1
        compressed = head & 0x80
        local = (head >> 5) & 3 if compressed else head & 0x0F
        if not compressed and head & 0x40:  # Definition message.
            endian = ">" if data[at + 1] else "<"
            number = struct.unpack_from(endian + "H", data, at + 2)[0]
            count = data[at + 4]
            at += 5
            fields = [tuple(data[at + i * 3:at + i * 3 + 3]) for i in range(count)]
            at += count * 3
            extra = []
            if head & 0x20:
                count = data[at]
                at += 1
                extra = [tuple(data[at + i * 3:at + i * 3 + 3]) for i in range(count)]
                at += count * 3
            kinds[local] = (number, endian, fields, extra)
            continue
        number, endian, fields, extra = kinds[local]
        values, developer, text = {}, {}, {}
        for field, size, base in fields:
            raw = data[at:at + size]
            at += size
            values[field] = _value(raw, base, endian)
            text[field] = raw.split(b"\0")[0].decode("utf-8", "replace")
        for field, size, index in extra:
            raw = data[at:at + size]
            at += size
            if (index, field) in names:
                name, base = names[(index, field)]
                developer[name] = _value(raw, base, endian)
        if number == 206:  # Field description: names the developer fields.
            names[(values.get(0), values.get(1))] = (text.get(3, ""), values.get(2))
        if values.get(253) is not None:
            clock = values[253]
        elif compressed and clock is not None:
            offset = head & 0x1F
            clock = (clock & ~0x1F) + offset + (32 if offset < (clock & 0x1F) else 0)
            values[253] = clock
        yield number, values, developer


def fixes(data):
    """[(utc time, latitude, longitude, pressure altitude or None, GPS altitude or None)]"""
    found = []
    for number, values, developer in messages(data):
        if number != 20 or None in (values.get(253), values.get(0), values.get(1)):
            continue
        altitude = values.get(78, values.get(2))
        found.append((FIT_EPOCH + timedelta(seconds=values[253]),
                      values[0] * 180 / 2 ** 31, values[1] * 180 / 2 ** 31,
                      developer.get("press_alt"),
                      None if altitude is None else altitude / 5 - 500))
    return found


def _angle(value, width, positive, negative):
    thousandths = round(abs(value) * 60000)
    degrees, minutes = divmod(thousandths, 60000)
    return "%0*d%05d%s" % (width, degrees, minutes, positive if value >= 0 else negative)


def _altitude(value):
    return "00000" if value is None else "%05d" % max(-9999, min(99999, round(value)))


def igc(points):
    if not points:
        raise ValueError("No GPS positions in this file.")
    lines = [
        "AXXXXCF XCFlight watch backup",
        "HFDTEDATE:%s,01" % points[0][0].strftime("%d%m%y"),
        "HFPLTPILOTINCHARGE:",
        "HFGTYGLIDERTYPE:",
        "HFGIDGLIDERID:",
        "HFDTM100GPSDATUM:WGS-1984",
        "HFFTYFRTYPE:Garmin,Forerunner 170 XCFlight (not IGC approved)",
        "HFALGALTGPS:GEO",
        "HFALPALTPRESSURE:ISA",
        "LXXXBackup from a watch. No signature, not valid for FAI claims.",
    ]
    for time, lat, lon, pressure, gps in points:
        lines.append("B%s%s%s%s%s%s" % (
            time.strftime("%H%M%S"), _angle(lat, 2, "N", "S"), _angle(lon, 3, "E", "W"),
            "A" if gps is not None else "V", _altitude(pressure), _altitude(gps)))
    return "\r\n".join(lines) + "\r\n"


def main(argv):
    if len(argv) not in (2, 3):
        print(__doc__)
        return 2
    source = Path(argv[1])
    target = Path(argv[2]) if len(argv) == 3 else source.with_suffix(".igc")
    points = fixes(source.read_bytes())
    target.write_text(igc(points), encoding="ascii", newline="")
    without = sum(1 for point in points if point[3] is None)
    print("%s: %d fixes" % (target, len(points)))
    if without:
        print("Warning: %d fixes without pressure altitude (written as 00000)." % without)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
