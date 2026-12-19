# Sesler ve müzik: üretilecekler listesi

Oyunda şu an **geçici** sesler var. Bilgisayarda sayısal olarak üretildiler, çalışıyorlar ama sade.
Asıl sesler gelince aynı adla `assets/audio/` altına koyulur, kodda hiçbir şey değişmez.

## Genel kurallar

- **Biçim:** efektler için `.wav` ya da `.ogg`, müzik için `.ogg`. 44.1 kHz yeterli.
- **Hava:** Osmanlı, 16-17. yüzyıl liman şehri. Çalgılar ney, kanun, ud, tanbur, davul, zil, kudüm ve zurna.
  Modern elektronik ses olmasın.
- **Ses düzeyi:** hepsi aşağı yukarı aynı yükseklikte olsun, kimisi bağırıp kimisi fısıldamasın.
- **Başta ve sonda sessizlik olmasın.** Efekt basıldığı anda başlamalı.
- **Telif:** ya kendin üret (Suno, Udio, ElevenLabs Sound Effects vb.) ya da ticari kullanıma izin veren
  kaynaktan al. Lisansını sakla.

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
| `error` | Bir şey yapılamayınca | Kısa, alçak, yumuşak bir "olmaz" sesi. Cezalandırıcı değil | 0.3 sn |

## Ortam sesi (`assets/audio/ambient/`)

| Dosya adı | Nasıl olmalı | Süre |
|---|---|---|
| `liman` | Limanda dalga sesi, uzakta martılar, çok hafif çarşı uğultusu. **Döngü olmalı**: sonu başına dikiş yeri belli olmadan bağlanmalı | 30–60 sn |

## Müzik (`assets/audio/music/`)

Klasöre koyulan bütün `.ogg` dosyaları sırayla, rastgele çalar.
Dosya adı serbest, örneğin `muzik_1.ogg`.

| Parça | Nasıl olmalı | Süre |
|---|---|---|
| Şehir teması 1 | Sakin, huzurlu. Ney ve kanun, arkada hafif ud. Saray bahçesi havası | 2–3 dk |
| Şehir teması 2 | Biraz daha canlı, çarşı havası. Ud, tanbur, hafif darbuka | 2–3 dk |
| Deniz teması | Geniş, ufuk hissi. Ney, rüzgâr ve dalga dokusu | 2–3 dk |

Müzikler arka planda saatlerce çalacak. Yorucu olmamalı, ani yüksek yerleri olmamalı.

Örnek istem (Suno/Udio için):
*"Calm Ottoman court instrumental, ney flute and kanun, soft oud, slow tempo,
peaceful palace garden, no vocals, loopable, 2 minutes"*
