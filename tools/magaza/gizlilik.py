"""data/privacy.json'dan docs/magaza/gizlilik.html üretir: Play Store'un istediği gizlilik sayfası.
Çalıştırma: python3 tools/magaza/gizlilik.py"""
from html import escape
import json
from pathlib import Path

root = Path(__file__).resolve().parents[2]
d = json.loads((root / "data/privacy.json").read_text())
body = "\n".join("<h2>%s</h2>\n<p>%s</p>" % (escape(t), escape(x)) for t, x in d["sections"])
(root / "docs/magaza/gizlilik.html").write_text("""<!DOCTYPE html>
<html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Payitaht gizlilik politikası</title>
<style>body{max-width:42rem;margin:2rem auto;padding:0 1.2rem;font:18px/1.6 Georgia,serif;color:#1b2a41;background:#fbf6ea}h1,h2{line-height:1.25}h2{font-size:1.25rem;margin-top:2rem}</style>
</head><body>
<h1>Payitaht gizlilik politikası</h1>
<p>Son güncelleme: %s</p>
%s
</body></html>
""" % (d["updated"], body))
