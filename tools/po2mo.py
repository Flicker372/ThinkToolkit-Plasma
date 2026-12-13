#!/usr/bin/env python3
"""Minimal .po -> .mo compiler (so gettext/msgfmt is not required).

Usage: po2mo.py input.po output.mo
Supports plain msgid/msgstr pairs with multi-line strings (no plurals/contexts).
"""
import ast
import struct
import sys


def parse_po(path):
    entries = {}
    msgid = msgstr = None
    section = None

    def flush():
        if msgid is not None and msgstr is not None and (msgstr or msgid == ""):
            entries[msgid] = msgstr

    with open(path, encoding="utf-8") as f:
        for raw in f:
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("msgid "):
                flush()
                msgid, msgstr, section = ast.literal_eval(line[6:]), None, "id"
            elif line.startswith("msgstr "):
                msgstr, section = ast.literal_eval(line[7:]), "str"
            elif line.startswith('"'):
                value = ast.literal_eval(line)
                if section == "id":
                    msgid += value
                elif section == "str":
                    msgstr += value
    flush()
    return entries


def write_mo(entries, path):
    keys = sorted(entries)
    ids = [k.encode("utf-8") for k in keys]
    strs = [entries[k].encode("utf-8") for k in keys]
    n = len(keys)
    header_size = 7 * 4
    orig_table = header_size
    trans_table = orig_table + n * 8
    data_start = trans_table + n * 8

    orig_entries, trans_entries, data = [], [], b""
    for s in ids:
        orig_entries.append((len(s), data_start + len(data)))
        data += s + b"\0"
    for s in strs:
        trans_entries.append((len(s), data_start + len(data)))
        data += s + b"\0"

    out = struct.pack("<7I", 0x950412DE, 0, n, orig_table, trans_table, 0, 0)
    out += b"".join(struct.pack("<2I", *e) for e in orig_entries)
    out += b"".join(struct.pack("<2I", *e) for e in trans_entries)
    out += data
    with open(path, "wb") as f:
        f.write(out)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    write_mo(parse_po(sys.argv[1]), sys.argv[2])
