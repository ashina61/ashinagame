"""Arayüz düğme simgeleri (SVG yer tutucu, 96x96).

Aynı adla bir PNG gelirse (assets/ui/icons/<ad>.png) oyun otomatik onu kullanır.
Çalıştırma: python3 tools/art/ui_icons.py
"""
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets/ui/icons"
INK = "#3b2a1c"
GOLD = "#e2b456"
CREAM = "#f3e6c8"
RED = "#b8362b"
SEA = "#3f8fa8"
GREEN = "#6b8a45"
STONE = "#d8c6a3"
ROOF = "#a85e46"


def svg(body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">'
            f'<g stroke="{INK}" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">{body}</g></svg>')


ICONS = {
    # ada: deniz üstünde yeşil ada, palmiye ve küçük ev
    "ada": f'<ellipse cx="48" cy="66" rx="40" ry="16" fill="{SEA}"/>'
           f'<path d="M14 64c6-14 20-20 34-20s28 6 34 20c-10 6-58 6-68 0z" fill="{GREEN}"/>'
           f'<path d="M30 46v-14m0 0c-6-4-12-2-14 2m14-2c6-4 12-2 14 2m-14-2c-2-6 0-10 4-12" fill="none"/>'
           f'<path d="M52 52v-10h16v10z" fill="{STONE}"/><path d="M50 43l10-8 10 8z" fill="{ROOF}"/>',
    # şehir: kubbe ve iki ev
    "sehir": f'<path d="M14 76V52h20v24z" fill="{STONE}"/><path d="M11 53l13-11 13 11z" fill="{ROOF}"/>'
             f'<path d="M62 76V52h20v24z" fill="{STONE}"/><path d="M59 53l13-11 13 11z" fill="{ROOF}"/>'
             f'<path d="M30 78V46h36v32z" fill="{STONE}"/><path d="M30 47c0-14 8-22 18-22s18 8 18 22z" fill="#6f6a66"/>'
             f'<path d="M48 25v-10" fill="none"/><circle cx="48" cy="12" r="3" fill="{GOLD}"/><path d="M43 78V64c0-4 10-4 10 0v14" fill="{INK}"/>',
    # dünya: pusula gülü
    "dunya": f'<circle cx="48" cy="48" r="36" fill="{SEA}"/><circle cx="48" cy="48" r="28" fill="none" stroke="{CREAM}" stroke-width="2"/>'
             f'<path d="M48 12l8 36-8 36-8-36z" fill="{CREAM}"/><path d="M48 12l8 36h-16z" fill="{RED}"/>'
             f'<path d="M12 48l36-7 36 7-36 7z" fill="{GOLD}"/><circle cx="48" cy="48" r="5" fill="{INK}"/>',
    # divan: sütunlu yapı ve kubbe
    "divan": f'<path d="M14 80h68v-8H14z" fill="{STONE}"/><path d="M20 72V44m14 28V44m14 28V44m14 28V44m14 28V44" fill="none" stroke-width="5"/>'
             f'<path d="M12 44h72L48 22z" fill="{ROOF}"/><path d="M36 30c0-8 6-13 12-13s12 5 12 13" fill="#6f6a66"/><circle cx="48" cy="12" r="3" fill="{GOLD}"/>',
    # medrese: açık kitap ve kalem
    "medrese": f'<path d="M48 30c-10-8-24-8-36-4v46c12-4 26-4 36 4z" fill="{CREAM}"/>'
               f'<path d="M48 30c10-8 24-8 36-4v46c-12-4-26-4-36 4z" fill="#e8d6ad"/>'
               f'<path d="M20 38c8-2 16-2 22 2M20 48c8-2 16-2 22 2M20 58c8-2 16-2 22 2M54 40c6-4 14-4 22-2M54 50c6-4 14-4 22-2" fill="none" stroke-width="2"/>'
               f'<path d="M70 12l10 4-16 36-6 2 0-6z" fill="{GOLD}"/>',
    # seferler: çapraz kılıçlar
    "seferler": f'<path d="M16 14l8 2 42 46-6 6-46-42z" fill="{CREAM}"/><path d="M80 14l-8 2-42 46 6 6 46-42z" fill="{CREAM}"/>'
                f'<path d="M54 60l14 14M42 60L28 74" fill="none" stroke-width="9"/>'
                f'<path d="M54 60l14 14M42 60L28 74" fill="none" stroke="{GOLD}" stroke-width="4"/>'
                f'<circle cx="72" cy="78" r="5" fill="{GOLD}"/><circle cx="24" cy="78" r="5" fill="{GOLD}"/>',
    # raporlar: mühürlü ferman
    "raporlar": f'<path d="M22 18h46c6 0 8 4 8 8v52H30c-6 0-8-4-8-8z" fill="{CREAM}"/>'
                f'<path d="M22 18c-6 0-8 4-8 8h16" fill="#e8d6ad"/>'
                f'<path d="M34 34h30M34 44h30M34 54h18" fill="none" stroke-width="2.5"/>'
                f'<circle cx="62" cy="68" r="10" fill="{RED}"/><path d="M58 68h8m-4-4v8" fill="none" stroke="{CREAM}" stroke-width="2"/>',
    # ayarlar: çark
    "ayarlar": f'<path d="M44 10h8l2 10 7 3 8-6 6 6-6 8 3 7 10 2v8l-10 2-3 7 6 8-6 6-8-6-7 3-2 10h-8l-2-10-7-3-8 6-6-6 6-8-3-7-10-2v-8l10-2 3-7-6-8 6-6 8 6 7-3z" fill="{STONE}"/>'
               f'<circle cx="48" cy="48" r="12" fill="{GOLD}"/>',
    # kapat: çarpı
    "kapat": f'<path d="M24 24l48 48M72 24L24 72" fill="none" stroke-width="14"/><path d="M24 24l48 48M72 24L24 72" fill="none" stroke="{CREAM}" stroke-width="7"/>',
    # bilgi: soru işareti
    "bilgi": f'<path d="M32 34c0-10 8-16 16-16s16 6 16 15c0 12-14 12-14 24" fill="none" stroke-width="14"/>'
             f'<path d="M32 34c0-10 8-16 16-16s16 6 16 15c0 12-14 12-14 24" fill="none" stroke="{CREAM}" stroke-width="7"/>'
             f'<circle cx="50" cy="76" r="8" fill="{CREAM}"/>',
    # yükselt: yukarı ok
    "yukselt": f'<path d="M48 12l30 32H60v38H36V44H18z" fill="{GOLD}"/><path d="M48 22l18 18" fill="none" stroke="#fff3cf" stroke-width="3"/>',
    # inşa: çekiç
    "insa": f'<path d="M24 76l34-34 8 8-34 34z" fill="#a67850"/><path d="M48 18l22-4 14 14-4 22-12-6-8-8z" fill="{STONE}"/>'
            f'<path d="M50 34l14 14" fill="none"/>',
    # yönet: anahtar ve tomar
    "yonet": f'<circle cx="36" cy="36" r="16" fill="{GOLD}"/><circle cx="36" cy="36" r="6" fill="{INK}"/>'
             f'<path d="M47 47l30 30m-10-10l8-8m-16 0l8-8" fill="none" stroke-width="7"/><path d="M47 47l30 30" fill="none" stroke="{GOLD}" stroke-width="3"/>',
    # iptal: daire içinde çizgi
    "iptal": f'<circle cx="48" cy="48" r="32" fill="{RED}"/><path d="M28 48h40" fill="none" stroke="{CREAM}" stroke-width="10"/>',
    # git: gemi
    "git": f'<path d="M14 60h68l-12 18H26z" fill="#a67850"/><path d="M48 14v46" fill="none"/>'
           f'<path d="M50 18c16 6 22 20 22 36H50z" fill="{CREAM}"/><path d="M46 24c-10 6-16 16-16 30h16z" fill="#e8d6ad"/>'
           f'<path d="M48 14l12 4-12 4" fill="{RED}"/>',
    # saldır: kalkan ve kılıç
    "saldir": f'<path d="M48 12l30 10v22c0 20-14 32-30 40C32 76 18 64 18 44V22z" fill="{RED}"/>'
              f'<path d="M48 22v52" fill="none" stroke="{CREAM}" stroke-width="5"/><path d="M34 38h28" fill="none" stroke="{GOLD}" stroke-width="6"/>',
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, body in ICONS.items():
        (OUT / f"{name}.svg").write_text(svg(body))
    print(len(ICONS), "simge")


if __name__ == "__main__":
    main()
