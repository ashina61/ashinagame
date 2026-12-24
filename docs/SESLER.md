# Sesler ve müzik

Oyundaki bütün sesler `tools/audio` altındaki betiklerle **hesaplanarak** üretildi. Hiçbir kayıt,
örnek ya da hazır ses kullanılmadı; telifi oyunundur, mağaza için ayrıca izin gerekmez.

- `tools/audio/calgi.py`: sazlar (kanun, ud, tanbur, ney, zurna, kudüm, davul, zil, çan) ve taş avlu yankısı.
  Perdeler 53 komalı: Rast, Hicaz ve Uşşak kendi aralıklarıyla çalınır.
- `tools/audio/efekt.py`: 25 kısa ses ve liman ortam sesi (yaklaşık 8 saniye sürer).
- `tools/audio/muzik.py`: üç beste. `saray` (Hicaz, ney ve kanun), `carsi` (Rast, ud ve kudüm),
  `deniz` (Uşşak, ney, tanbur ve su).

Bir sesi değiştirmek için betikteki notaları değiştirip yeniden çalıştırmak ya da aynı adla yeni bir
dosya koymak yeter; kodda hiçbir şey değişmez. `.wav` ve `.ogg` aynı adla yan yana durursa `.wav` çalar.

## Dışarıdan ses konacaksa

- **Biçim:** efektler `.wav` ya da `.ogg`, müzik `.ogg`, 44.1 kHz.
- **Hava:** Osmanlı, 16-17. yüzyıl liman şehri. Modern elektronik ses olmasın.
- **Ses düzeyi:** hepsi aşağı yukarı aynı. Başta sessizlik olmasın.
- **Telif:** ticari kullanıma izin veren kaynak; lisansı saklanır.

## Efektler (`assets/audio/sfx/`)

| Dosya adı | Ne zaman çalar | Nasıl olmalı | Süre |
|---|---|---|---|
| `tap` | Her düğmeye basınca | Yumuşak, kısa tahta tık sesi. Rahatsız etmeyecek kadar hafif | 0.05–0.1 sn |
| `open` | Pencere açılınca | Kâğıt ya da parşömen açılma hışırtısı | 0.2 sn |
| `close` | Pencere kapanınca | Kâğıt kapanma, `open`'dan biraz kısa | 0.15 sn |
| `build` | İnşaat başlayınca | 2–3 çekiç vuruşu, taşa ya da tahtaya | 0.5 sn |
| `build_done` | İnşaat bitince | Küçük bir çan ve altında tok bir davul vuruşu, sevindirici | 1–2 sn |
| `train` | Asker yetiştirme başlayınca | İki davul vuruşu ve kısa bir borazan ya da zurna sesi | 0.8 sn |
| `research` | Araştırma alınınca | Kanun ya da ud ile yükselen 3–4 notalık kısa bir dizi, bilgelik hissi | 1 sn |
| `coins` | Akçe kazanılınca (korsan seferi vb.) | Gümüş sikkelerin şıngırtısı | 0.5 sn |
| `reward` | Görev ya da günlük ödül alınınca | Çan ve sikke sesi birlikte, coşkulu | 1–1.5 sn |
| `ship` | Gemi limana varınca | Dalga sesi ve uzaktan bir gemi düdüğü ya da çan | 1–1.5 sn |
| `victory` | Savaş kazanılınca | Mehter havası: davul, zurna, zil. Kısa ve zafer kokan | 2 sn |
| `defeat` | Savaş kaybedilince | Ağır, inen notalarla ney ya da zurna, tek davul | 2 sn |
| `alert` | Düşman saldırısı yola çıkınca | Hızlı davul vuruşları ve uyarıcı bir zurna | 1–1.5 sn |
| `notify` | Mektup ya da hafiye raporu gelince | İki küçük zil, nazik | 0.8 sn |
| `study` | Medrese sayfası açılınca | Sayfa hışırtısı ve kısa bir ud cümlesi | 1.5 sn |
| `muster` | Kışla sayfası açılınca | Kudüm yürüyüşü ve hafif kılıç sesi | 1.5 sn |
| `court` | Divanhane sayfası açılınca | Üç notalık kanun ve tanbur | 2 sn |
| `error` | Bir şey yapılamayınca | Kısa, alçak, yumuşak bir "olmaz" sesi. Cezalandırıcı değil | 0.3 sn |
| `kilic`, `tufek`, `oklar`, `top` | Savaş izlenirken vuruşlarda ve atışlarda | Kılıç çınlaması, tüfek, ok yağmuru, top | 0.3–1.5 sn |
| `yikim`, `suya` | Sur çökünce; gülle suya düşünce | Taş yığını gürültüsü; su sıçraması | 0.5–2 sn |
| `nara` | Yürüyüş başlarken ve zaferde | Uzaktan asker narası | 1–2 sn |

## Ortam sesi (`assets/audio/ambient/`)

| Dosya adı | Nasıl olmalı | Süre |
|---|---|---|
| `liman` | Limanda dalga sesi, uzakta martılar, çok hafif çarşı uğultusu. **Döngü olmalı**: sonu başına dikiş yeri belli olmadan bağlanmalı | 30–60 sn |

## Müzik (`assets/audio/music/`)

Klasöre koyulan bütün `.ogg` dosyaları karışık sırayla çalar; hepsi çalmadan hiçbiri tekrar etmez.
Müzikler arka planda saatlerce çalar: yorucu olmamalı, ani yüksek yerleri olmamalı.
