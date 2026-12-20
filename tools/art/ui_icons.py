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
    # --- sekmeler ve listeler ---
    # iktisat: terazi ve sikke
    "iktisat": f'<path d="M48 14v62M26 78h44" fill="none" stroke-width="5"/><path d="M18 30h60" fill="none" stroke-width="5"/>'
               f'<path d="M18 30l-10 22h20zM78 30l-10 22h20z" fill="{CREAM}"/><path d="M8 52c0 8 20 8 20 0M68 52c0 8 20 8 20 0" fill="{GOLD}"/>'
               f'<circle cx="48" cy="14" r="6" fill="{GOLD}"/>',
    # ilim: usturlap
    "ilim": f'<circle cx="48" cy="52" r="32" fill="{GOLD}"/><circle cx="48" cy="52" r="24" fill="{CREAM}"/>'
            f'<path d="M48 28v48M24 52h48M31 35l34 34" fill="none" stroke-width="2.5"/><circle cx="48" cy="52" r="5" fill="{INK}"/>'
            f'<path d="M42 20h12v-8H42z" fill="{GOLD}"/>',
    # denizcilik: çapa
    "denizcilik": f'<g fill="none"><circle cx="48" cy="18" r="8" stroke-width="10"/><path d="M48 26v54M32 38h32M16 54c2 18 16 26 32 26s30-8 32-26" stroke-width="11"/>'
                  f'<circle cx="48" cy="18" r="8" stroke="{GOLD}" stroke-width="5"/><path d="M48 26v54M32 38h32M16 54c2 18 16 26 32 26s30-8 32-26" stroke="{GOLD}" stroke-width="6"/></g>'
                  f'<path d="M8 60l8-14 10 10zM88 60l-8-14-10 10z" fill="{GOLD}"/>',
    # harp: sorguçlu miğfer
    "harp": f'<path d="M18 62c0-24 12-38 30-38s30 14 30 38z" fill="#b9b2a6"/><path d="M14 62h68v8H14z" fill="#8d8579"/>'
            f'<path d="M44 70v14h8V70" fill="#8d8579"/><path d="M48 24V10" fill="none" stroke-width="4"/><path d="M48 10c8-6 16-2 18 4-8-2-12 0-18 2" fill="{RED}"/>'
            f'<path d="M30 46c6-10 14-14 18-14" fill="none" stroke="#fff" stroke-opacity="0.6" stroke-width="3"/>',
    # kaynaklar: dolu çuval
    "kaynaklar": f'<path d="M34 26c-16 10-22 28-18 42 4 12 60 12 64 0 4-14-2-32-18-42z" fill="#c9a56b"/>'
                 f'<path d="M34 26l-6-12h40l-6 12z" fill="#b08a52"/><path d="M32 26h32" fill="none" stroke-width="5"/>'
                 f'<circle cx="48" cy="54" r="10" fill="{GOLD}"/>',
    # piyade: kalkan ve mızrak
    "piyade": f'<path d="M66 8v80" fill="none" stroke-width="5"/><path d="M60 16l6-12 6 12z" fill="#b9b2a6"/>'
              f'<path d="M16 26h40v24c0 16-10 26-20 32-10-6-20-16-20-32z" fill="{RED}"/><path d="M36 30v48M20 44h32" fill="none" stroke="{GOLD}" stroke-width="4"/>',
    # okçu: yay ve ok
    "okcu": f'<path d="M30 10c28 12 28 64 0 76" fill="none" stroke="#8a5a32" stroke-width="7"/><path d="M30 10v76" fill="none" stroke-width="2"/>'
            f'<path d="M14 48h66" fill="none" stroke-width="4"/><path d="M80 48l-12-7v14z" fill="#b9b2a6"/><path d="M14 48l-6-6m6 6l-6 6" fill="none" stroke="{RED}" stroke-width="4"/>',
    # topçu: top
    "topcu": f'<path d="M14 40l52-14 8 22-52 14z" fill="#6f6a66"/><circle cx="72" cy="37" r="6" fill="{INK}"/>'
             f'<circle cx="34" cy="66" r="16" fill="#a67850"/><circle cx="34" cy="66" r="5" fill="{INK}"/><path d="M34 50v32M18 66h32" fill="none" stroke-width="2"/>',
    # süvari: at başı
    "suvari": f'<path d="M30 84c-2-20 2-34 10-44l-6-18 12 10c14-2 26 6 32 20l-6 8-12-6c-2 10 0 20 4 30z" fill="#a0683e"/>'
              f'<path d="M40 40c-6-6-6-16-4-22M50 30c2 10 0 20-6 28" fill="none" stroke="{INK}" stroke-width="3"/><circle cx="58" cy="38" r="3" fill="{INK}"/>',
    # destek: çadır ve kazan
    "destek": f'<path d="M14 76l34-56 34 56z" fill="{CREAM}"/><path d="M48 20v56M38 76l10-22 10 22" fill="#c9a56b"/>'
              f'<path d="M48 20l6-10" fill="none"/><path d="M54 10l10 4-10 4" fill="{RED}"/>',
    # gemi (filo)
    "gemi": f'<path d="M10 58h76l-12 22H22z" fill="#a67850"/><path d="M36 58V14M60 58V20" fill="none"/>'
            f'<path d="M38 18c12 6 16 20 16 36H38z" fill="{CREAM}"/><path d="M62 24c10 6 12 18 12 30H62z" fill="{CREAM}"/>'
            f'<path d="M36 14l10 3-10 3" fill="{RED}"/><path d="M4 84c8-4 14-4 22 0s14 4 22 0 14-4 22 0 14 4 22 0" fill="none" stroke="{SEA}" stroke-width="4"/>',
    # hafiye: göz
    "hafiye": f'<path d="M8 48c12-18 26-26 40-26s28 8 40 26c-12 18-26 26-40 26S20 66 8 48z" fill="{CREAM}"/>'
              f'<circle cx="48" cy="48" r="14" fill="{SEA}"/><circle cx="48" cy="48" r="6" fill="{INK}"/><circle cx="44" cy="44" r="2" fill="#fff" stroke="none"/>',
    # onay: tik
    "onay": f'<path d="M18 50l20 20 40-44" fill="none" stroke-width="14"/><path d="M18 50l20 20 40-44" fill="none" stroke="{GREEN}" stroke-width="7"/>',
    # kilit
    "kilit": f'<path d="M30 42V30c0-12 8-18 18-18s18 6 18 18v12" fill="none" stroke-width="8"/><path d="M30 42V30c0-12 8-18 18-18s18 6 18 18v12" fill="none" stroke="#b9b2a6" stroke-width="3"/>'
             f'<path d="M20 42h56v40H20z" fill="{GOLD}"/><circle cx="48" cy="58" r="5" fill="{INK}"/><path d="M48 60v10" fill="none" stroke-width="4"/>',
    # kalem: divit
    "kalem": f'<path d="M20 76l4-16 44-44 12 12-44 44z" fill="{GOLD}"/><path d="M20 76l4-16 12 12z" fill="{CREAM}"/><path d="M60 24l12 12" fill="none"/>',
    # ödül: sandık
    "odul": f'<path d="M14 44h68v36H14z" fill="#a67850"/><path d="M14 44c0-14 10-24 34-24s34 10 34 24z" fill="#8a5a32"/>'
            f'<path d="M14 44h68M14 58h68" fill="none" stroke="{GOLD}" stroke-width="4"/><path d="M42 50h12v14H42z" fill="{GOLD}"/>',
    # geri: sola ok
    "geri": f'<path d="M14 48l30-28v18h38v20H44v18z" fill="{CREAM}"/>',
    # ses
    "ses": f'<path d="M14 38h16l20-18v56L30 58H14z" fill="{CREAM}"/><path d="M60 34c6 8 6 20 0 28M70 26c10 12 10 32 0 44" fill="none" stroke-width="5"/>',
    # bayrak (sancak)
    "sancak": f'<path d="M22 10v78" fill="none" stroke-width="5"/><path d="M24 14c20-8 32 8 54 0v34c-22 8-34-8-54 0z" fill="{RED}"/>'
              f'<circle cx="46" cy="30" r="8" fill="{CREAM}" stroke="none"/><circle cx="49" cy="29" r="6.5" fill="{RED}" stroke="none"/>',
    # anlaşma: el sıkışma yerine mühürlü iki tomar
    "anlasma": f'<path d="M12 30h44v44H12z" fill="{CREAM}"/><path d="M40 22h44v44H40z" fill="#e8d6ad"/>'
               f'<path d="M48 34h28M48 44h28M48 54h18" fill="none" stroke-width="2.5"/><circle cx="30" cy="66" r="10" fill="{RED}"/>',
    # süre: kum saati
    "sure": f'<path d="M26 12h44v8H26zM26 76h44v8H26z" fill="{GOLD}"/>'
            f'<path d="M30 20h36c0 18-14 22-14 28s14 10 14 28H30c0-18 14-22 14-28S30 38 30 20z" fill="{CREAM}"/>'
            f'<path d="M36 30h24c-2 8-12 10-12 14 0-4-10-6-12-14zM34 74c2-10 14-12 14-18 0 6 12 8 14 18z" fill="#d9a54f" stroke="none"/>',
    # el: tutorial için işaret eden el (aşağıyı gösterir)
    "el": f'<path d="M40 86V50c0-6 10-6 10 0V32c0-6 10-6 10 0v6c0-6 10-6 10 0v6c0-6 10-6 10 0v22c0 12-8 20-20 20z" transform="rotate(180 56 59)" fill="{CREAM}"/>'
          f'<path d="M50 40v-10M60 40v-6M70 40v-4" transform="rotate(180 56 59)" fill="none" stroke-width="2"/>',
    # memnuniyet: açmış gül
    "memnuniyet": f'<circle cx="48" cy="44" r="30" fill="#d9478a"/>'
                  f'<path d="M48 22c10 4 14 14 8 22-6 8-18 6-20-2-2-8 4-14 12-12" fill="none" stroke-width="3"/>'
                  f'<path d="M30 40c-2 12 6 22 18 22s20-10 18-22" fill="none" stroke-width="3"/>'
                  f'<path d="M48 74v14" fill="none" stroke-width="5"/><path d="M48 84c-8-2-14-8-16-14 8 0 14 6 16 14z" fill="{GREEN}"/>',
    # yolsuzluk: delik kese, akçe dökülüyor
    "yolsuzluk": f'<path d="M30 30c-14 12-18 30-12 42 6 10 18 14 30 14s24-4 30-14c6-12 2-30-12-42z" fill="#b08a52"/>'
                 f'<path d="M34 30l-6-14h40l-6 14z" fill="#8a6a3a"/><path d="M30 30h36" fill="none" stroke-width="4"/>'
                 f'<path d="M58 60l8 8-6 6" fill="none" stroke-width="3"/>'
                 f'<circle cx="74" cy="80" r="6" fill="{GOLD}"/><circle cx="84" cy="70" r="5" fill="{GOLD}"/>',
    # artış: yukarı ok ve insanlar
    "artis": f'<circle cx="36" cy="40" r="10" fill="{STONE}"/><path d="M20 76c0-14 8-22 16-22s16 8 16 22z" fill="{STONE}"/>'
             f'<path d="M70 78V34m-14 14l14-14 14 14" fill="none" stroke="#3f9a4a" stroke-width="8"/>'
             f'<path d="M70 78V34m-14 14l14-14 14 14" fill="none" stroke="#7fd08a" stroke-width="3"/>',
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, body in ICONS.items():
        (OUT / f"{name}.svg").write_text(svg(body))
    print(len(ICONS), "simge")


if __name__ == "__main__":
    main()
