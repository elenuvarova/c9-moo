#!/usr/bin/env python3
"""Lists what a build carries: the files inside a Godot 4 pack.

Usage: tools/pck_list.py <index.pck | Moo.exe | Moo.zip> [--check]

Reads a .pck, an .exe with the pack embedded, or the macOS .zip (the pack inside the .app).
--check exits 1 if the pack holds anything that is not the game: tests, tools, docs, developer
scenes, or a folder nobody listed (a picture dropped into a git-ignored folder is imported by
Godot and would be exported with "all resources"). tools/export.sh runs it on every build.
"""
import struct
import sys
import zipfile

# Everything the game is made of. A path outside these is a stowaway.
ALLOWED = (".godot/", "assets/", "data/", "scenes/", "scripts/", "project.binary", "NOTICES.txt", "build.txt")
DEVELOPER = ("scenes/dev/", "scripts/dev/")


def pack_bytes(path):
    if path.endswith(".zip"):
        with zipfile.ZipFile(path) as z:
            names = [n for n in z.namelist() if n.endswith(".pck")]
            if len(names) != 1:
                sys.exit("%s: expected one .pck inside, found %d" % (path, len(names)))
            return z.read(names[0])
    with open(path, "rb") as f:
        return f.read()


def pack_start(data):
    if data[:4] == b"GDPC":
        return 0
    # An embedded pack ends the file with its size and the magic again.
    if data[-4:] == b"GDPC":
        return len(data) - 12 - struct.unpack("<Q", data[-12:-4])[0]
    return -1


def files(path):
    data = pack_bytes(path)
    base = pack_start(data)
    if base < 0 or data[base:base + 4] != b"GDPC":
        sys.exit("%s: no Godot pack found" % path)
    version, major, minor, patch, flags = struct.unpack_from("<5I", data, base + 4)
    if flags & 1:
        sys.exit("%s: the pack directory is encrypted" % path)
    if version >= 3:
        pos = base + struct.unpack_from("<Q", data, base + 32)[0]
    else:
        pos = base + 32 + 16 * 4
    count = struct.unpack_from("<I", data, pos)[0]
    pos += 4
    out = []
    for _ in range(count):
        n = struct.unpack_from("<I", data, pos)[0]
        pos += 4
        name = data[pos:pos + n].rstrip(b"\x00").decode("utf-8")
        pos += n
        size = struct.unpack_from("<Q", data, pos + 8)[0]
        pos += 8 + 8 + 16 + 4  # offset, size, md5, flags
        out.append((name[6:] if name.startswith("res://") else name, size))
    return (version, "%d.%d.%d" % (major, minor, patch)), sorted(out)


def stowaways(listed):
    return [name for name, _ in listed if not name.startswith(ALLOWED) or name.startswith(DEVELOPER)]


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    if len(args) != 1:
        sys.exit(__doc__)
    (version, engine), listed = files(args[0])
    if "--check" in argv:
        bad = stowaways(listed)
        if bad:
            print("%s carries %d file(s) that are not the game:" % (args[0], len(bad)), file=sys.stderr)
            for name in bad:
                print("  " + name, file=sys.stderr)
            sys.exit(1)
        if len(listed) < 50:
            sys.exit("%s holds only %d files: not a whole game" % (args[0], len(listed)))
        print("%s: %d files, nothing but the game (pack v%d, Godot %s)" % (args[0], len(listed), version, engine))
        return
    for name, size in listed:
        print("%9d %s" % (size, name))


if __name__ == "__main__":
    main(sys.argv[1:])
