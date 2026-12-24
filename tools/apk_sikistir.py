#!/usr/bin/env python3
"""Shrinks an exported APK: Godot stores every .ctex as it is, but the big paintings that are
compressed for the graphics chip (*.etc2.ctex) still lose about half their size in a zip.
Android unpacks them by itself when the game opens the file.

  python3 tools/apk_sikistir.py game.apk --keystore debug.keystore [--alias A --password P --apksigner PATH]

The signature is made anew, so give the key the APK was signed with."""
import argparse, os, shutil, subprocess, zipfile

ap = argparse.ArgumentParser()
ap.add_argument("apk")
ap.add_argument("--keystore", required=True)
ap.add_argument("--alias", default="androiddebugkey")
ap.add_argument("--password", default="android")
ap.add_argument("--apksigner", default="apksigner")
a = ap.parse_args()

before = os.path.getsize(a.apk)
tmp = a.apk + ".tmp"
with zipfile.ZipFile(a.apk) as src, zipfile.ZipFile(tmp, "w") as out:
    for i in src.infolist():
        if i.filename.startswith("META-INF/") and i.filename.endswith((".SF", ".RSA", ".DSA", ".EC", ".MF")):
            continue
        n = zipfile.ZipInfo(i.filename, i.date_time)
        n.external_attr = i.external_attr
        n.compress_type = zipfile.ZIP_DEFLATED if i.filename.endswith(".etc2.ctex") else i.compress_type
        if n.compress_type == zipfile.ZIP_STORED:
            # Stored files start on a 4-byte boundary (libraries on 16 KB), as zipalign would have it.
            step = 16384 if n.filename.endswith(".so") else 4
            at = out.fp.tell() + 30 + len(n.filename.encode())
            pad = -at % step
            if pad:
                pad += 0 if pad >= 4 else step   # an extra field is at least 4 bytes long
                n.extra = b"\x35\xd9" + (pad - 4).to_bytes(2, "little") + b"\0" * (pad - 4)
        out.writestr(n, src.read(i), compresslevel=9)
shutil.move(tmp, a.apk)
subprocess.run([a.apksigner, "sign", "--ks", a.keystore, "--ks-key-alias", a.alias,
    "--ks-pass", "pass:" + a.password, "--key-pass", "pass:" + a.password, a.apk], check=True)
subprocess.run([a.apksigner, "verify", a.apk], check=True)
if os.path.exists(a.apk + ".idsig"):
    os.remove(a.apk + ".idsig")
print("%.1f MB -> %.1f MB" % (before / 1e6, os.path.getsize(a.apk) / 1e6))
