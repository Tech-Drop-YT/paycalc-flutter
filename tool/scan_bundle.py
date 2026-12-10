"""Fails if any of the given words appear inside a file or zip/aab bundle.

    python tool/scan_bundle.py <file> <word> [<word> ...]

Every zip member is read (nested zips too), and each word is searched
case-insensitively as UTF-8/ASCII and as UTF-16LE, because Android binary
XML and resources store strings in UTF-16. Exit code 1 = found, 2 = error.
"""
import io
import sys
import zipfile


def patterns(word):
    w = word.lower()
    return [w.encode("utf-8"), w.encode("utf-16-le")]


def scan(name, data, pats, hits):
    low = data.lower()
    for p in pats:
        if p in low:
            hits.append(name)
            break
    if data[:4] == b"PK\x03\x04":
        try:
            with zipfile.ZipFile(io.BytesIO(data)) as z:
                for info in z.infolist():
                    scan(f"{name}!{info.filename}", z.read(info), pats, hits)
        except zipfile.BadZipFile:
            pass


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    path, words = sys.argv[1], sys.argv[2:]
    try:
        data = open(path, "rb").read()
    except OSError as e:
        print(f"ERROR: {e}")
        return 2
    pats = [p for w in words if w for p in patterns(w)]
    hits = []
    scan(path, data, pats, hits)
    if hits:
        print("FOUND in:")
        for h in hits[:50]:
            print("  " + h)
        return 1
    print(f"OK: none of {words} found in {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
