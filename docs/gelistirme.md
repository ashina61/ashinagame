# Geliştirme notları

Payitaht **Godot 4.7.2** ile açılır ve test edilir (4.5'ten yükseltildi; her
betiğin yanındaki `.uid` dosyaları 4.4+ gereğidir, depoda kalır). Android'de
`AndroidRuntime` ve `JavaClassWrapper` (4.4+) çentik ayarı için kullanılır.

## Klasörler

| Yol | İçerik |
| --- | --- |
| `data/buildings.json` | Bina tanımları: ad, kategori, arsa türü, en üst seviye, süre formülü, kademe görselleri |
| `data/city_layout.json` | 24 arsanın konumu, türü (`land`, `coast`, `wall`) ve başlangıç binası (yalnız Divan) |
| `data/economy.json` | Başlangıç kaynakları, vergi, işçi üretimi, depo, memnuniyet ve nüfus artışı katsayıları |
| `data/island.json` | Ada: 16 şehir yeri, komşu şehirler, koru ve taş ocağı, abide |
| `scripts/ui/city_dialog.gd` | İnşa menüsü, Divan (nüfus, vergi, işçi) ve ada ocağı (işçi, bağış) pencereleri |
| `data/research.json` | Araştırma dalları (İktisat, İlim, Denizcilik, Harp), maliyetler, etkiler, kilitler |
| `scripts/island_map.gd` | Dikey ada görünümü |
| `scripts/city_growth.gd`, `city_life.gd`, `city_air.gd` | Divan'la çoğalan evler ve ağaçlar; halk, eylem, gemiler; duman, martı, bulut |
| `scripts/ui/bars.gd`, `map_sign.gd` | Barların ve harita levhalarının tek tasarım dili |
| `scripts/core/game_data.gd` | `GameData` autoload'u: veri dosyalarını okur, değişmez |
| `scripts/core/game_state.gd` | `GameState` autoload'u: şehir durumu, inşaat kuyruğu, kayıt |

## Zaman ve kayıt

- İnşaat süresi: `base_seconds × time_growth^(hedef seviye − 1)` saniye.
- Görsel kademeler `tier_levels` ile belirlenir (on görünüm: 1, 2, 4, 6, 8, 10, 12, 14, 17, 20). Bir kademenin
  görseli yoksa en yüksek çizilmiş kademe kullanılır. Görselin dayanak noktası
  doku boyutundan hesaplanır; 256 ve 512 piksellik görseller aynı tabana oturur.
- İşler Unix zaman damgasıyla saklanır; oyun kapalıyken geçen süre açılışta işlenir.
- Kayıt `user://payitaht_save.json` dosyasına, önce `.tmp` dosyasına yazılıp
  yeniden adlandırılarak yapılır. Uygulama arka plana geçince ve kapanınca da kaydedilir.
- İki yedek durur: `.yedek` (son sağlam kayıt, 10 dakikada bir) ve `.yedek2` (bir önceki). Bozuk kayıt `.bozuk`
  adıyla saklanır, oyun yedekten açılır ve Vezir hangi zamana dönüldüğünü söyler. Üçü de okunmazsa yeni oyun başlar.
- Saat: telefonun saati geri alınırsa kayıttaki bütün anlar geri kayar. Şehrin fazladan yaşadığı süre `time_debt`
  içinde borç kalır; oyuncu yokken şehir o kadar üretmeden bekler. İleri-geri oynamak kazandırmaz (`tests/fair_smoke.gd`).
- Süreli bonuslar (Berat, ferman, bayram) `GameState.clock()` ile sorulur ve bitişlerinde hesap bölünür; oyun kapalıyken
  de son saniyesine kadar işler. İnşaat ve talim, bitince sayılır; iptal edilen iş görev ve ödül saymaz.

## Ekonomi (Aşama 1)

- Maliyet: `base × growth^(hedef − from_level)`, 5'in katına yuvarlanır; mermer 6. seviyeden itibaren.
- Akçe: işçi olmayan her vatandaş saatte `tax_per_citizen_hour` öder; akçe depoya bağlı değildir.
- Kereste ve mermer: ada ocaklarında çalışan her işçi saatte `per_worker_hour` kadar üretir. Bir ocağa
  gidebilecek işçi sayısı ocağın seviyesine bağlıdır (`site_levels`).
- Ocak seviyesi bağışla artar: oyuncu kereste bağışlar, komşular saatte `neighbor_donation_per_hour` ekler.
- Depo: `base_storage` + Ambar etkisi; kereste ve mermer sınırı aşamaz.
- Nüfus: Divan'ın `housing` etkisine kadar büyür; artış = memnuniyet × `growth_per_happiness_hour`.
  Memnuniyet = `base_happiness` + Saray etkisi − nüfus.
- Kapalıyken geçen süre 5 dakikalık adımlarla işlenir; aradaki inşaatlar bittiği anda devreye girer.
- Her binadan şehirde bir tane olur. İnşaat iptal edilirse bedelin tamamı geri verilir.

## Araştırma (Aşama 3)

- Medrese seviyesi âlim yerini belirler (`scholars` etkisi); her âlim saatte `science_per_scholar_hour` ilim üretir.
- Araştırma, ilim yetince anında tamamlanır; dal içinde sıra zorunludur. `locked` alanı olan araştırmalar
  ilgili aşama gelene kadar kapalıdır.
- Etki anahtarları: `tax_pct`, `wood_pct`, `marble_pct`, `science_pct`, `storage_pct`, `build_time_pct`,
  `happiness`; bina kilidi `buildings.json` içindeki `requires` alanıyla.
- Kahvehane ve Hamam memnuniyet verir; görselleri gelene kadar gri kutu olarak görünür.

## Deniz ve sancaklar (Aşama 4)

- Dünya `data/world.json` içinde: 9x9 ızgarada 14 ada, her adanın özel kaynağı (mermer, kahve, çini,
  güherçile) ve yuva yerleşimi. Oyuncunun ilk şehri Zeytinli Ada'dadır.
- Şayka İskele'den alınır (`economy.json` `ships`); her şayka 500 birim taşır, fiyatı her alımda artar.
- Seferler: kaynak gönderme ve sancak kurma. Süre aynı adada `same_island`, başka adaya
  `base + per_tile × uzaklık` saniye; Pusula araştırması süreyi kısaltır. Şaykalar dönüşte serbest kalır.
- Sancak kurma kuralları `scripts/core/settle.gd`, sayfaları `scripts/ui/settle_page.gd`, sayıları `economy.json` `colony`:
  - **Sancak Nizamı** (Denizcilik) araştırılınca Payitaht Sarayı ve Sancakbeyi Konağı açılır. Sancak sayısı Saray seviyesi kadardır.
  - 50 işsiz halk, 2 şayka, 1.000 kereste ve 3.000 akçe gider; kerestenin 300'ü yeni şehrin ambarına konur.
  - Yanlarına mal verilebilir: her 500 mala bir şayka daha gerekir, yeni ambarın sınırı aşılamaz, yükleme süresi eklenir.
  - Yer, yükleme başlarken ayrılır. Varışta doluysa halk, bedel ve yük geri döner.
  - **Başkent taşıma:** Konağı sancak sayısı kadar yüksek olan şehir 10.000 akçeyle başkent olur; Konak Saray'a döner,
    eski Saray yıkılır, eski başkent sancak kalır. Başkent her zaman `cities[0]`'dır.
  - Başkent dışındaki şehir terk edilebilir (`Realm.abandon`); yolda seferi, içeride hafiyesi ya da düşmanı varken edilemez.
- Bedesten: kaynak alım ve satımı; satış fiyatı alışın `sell_ratio` katı, işlem sınırı seviyeye bağlı. Aynı maldan art arda alınca fiyat yükselir, satınca düşer (`trade_price`, `economy.json` → `market`).
- Kayıt sürümü 5: birden çok şehir, gemiler ve seferler. Eski kayıtlar (v1–4) tek şehir olarak taşınır.

## Ordu ve savaş (Aşama 5)

- Birlikler `data/units.json` içinde: 8 kara birliği (Kışla) ve 4 savaş gemisi (Tersane). Her birliğin
  saldırı, zırh, can, gemi yeri, bakım gideri, gereken bina seviyesi ve varsa araştırması vardır.
- Talim: her binada aynı anda bir parti. Bedel ve halk sipariş anında alınır, parti bitince
  askerler şehre katılır; iptal edilirse hepsi geri verilir. Bina seviyesi talimi %3 hızlandırır.
- Bakım: askerler ve gemiler, seferde olsalar bile, saatlik akçe gideri çıkarır (vergiden düşülür).
- Savaş (`scripts/core/battle.gd`): en çok 8 tur; iki taraf aynı anda vurur. Hasar önce ön safa,
  sonra kanat, uzak menzil, topçu ve destek birliklerine gider. Zırh alınan hasarı azaltır.
  Sur ayaktayken savunmayı korur; Topçu ve Lağımcı suru döver. Savunan tamamen yok olmazsa savunan kazanır.
  Sağ kalan Cerrahlar kayıpların bir kısmını kurtarır.
- Yağma: askerler şaykalarla gider (her şayka 25 yer). Hedefin donanması varsa önce deniz savaşı olur;
  kaybedilirse karaya çıkılamaz. Kazanılırsa korunan miktarın üstündeki mal, şaykaların taşıyabildiği
  kadar alınır ve dönüşte şehre eklenir.
- Komşu şehirlerin gücü seviyelerinden hesaplanır; yağmalanan şehir 8 saatte toparlanır.
- Her savaş bir rapor yazar (en çok 30). Kayıt sürümü 6: birlikler, talimler, raporlar ve yağmalanan şehirler.
- Öç seferi: başarıyla yağmalanan vali, gücünün %60'ıyla 3 saat (artı yolculuk) sonra yağmalayan şehre saldırır.
  Savunmada şehirdeki kara askerleri ve Surlar (`wall` etkisi) savaşır. Düşman kazanırsa her askeri 15 birim
  mal taşır; `safe_storage` + Ambar'ın `safe` etkisi kadar mal korunur. Aynı validen aynı anda tek saldırı gelir.
- İşgal (şehri ele geçirme) sonraki aşamalara kaldı.

## Diplomasi, hafiye ve Vezir (Aşama 6)

- Vezir tavsiyeleri `data/quests.json` içinde sıralı bir zincir. Hedef türleri: `building`, `workers`,
  `research_count`, `units`, `ships`, `raids_won`, `treaties`, `cities`. Hedef tutunca ödül
  (o anki şehre) elle alınır; sağ üstteki göstergeden açılır.
- Hafiyehane (Hafiye Teşkilatı araştırması) hafiye yetiştirir; yer sayısı binanın `spies` etkisi.
  Hafiye gemisiz gider; başarı şansı hedef seviyesiyle düşer, Hafiyehane seviyesiyle artar.
  Başarılı rapor 6 saat boyunca yağma penceresinde kesin bilgi verir. Yakalanan hafiye kaybolur, vali küser.
- Kervansaray her seviyede bir kültür anlaşması yeri açar; her anlaşma bütün şehirlerde memnuniyet verir.
  Valiler anlaşmayı hemen kabul eder, küslerse reddeder ve mektupla bildirir. Yağma anlaşmayı bozar
  ve 24 saat küslük bırakır.
- Raporlar listesi savaş, hafiye raporlarını ve mektupları birlikte tutar. Kayıt sürümü 7.

## Çevrimiçi (Aşama 7)

Supabase kurulumu ve sunucu kuralları: [cevrimici.md](cevrimici.md). Kayıt sürümü 7 kaldı; `game_id` eklendi.

## Testler

```sh
godot --headless --path . -s tests/game_state_smoke.gd
godot --headless --path . -s tests/greybox_smoke.gd
godot --headless --path . -s tests/hud_smoke.gd
godot --headless --path . -s tests/hud_smoke.gd -- --compact
godot --headless --path . -s tests/visual_lock_smoke.gd
godot --headless --path . -s tests/city_dialog_smoke.gd
godot --headless --path . -s tests/island_smoke.gd
godot --headless --path . -s tests/sea_smoke.gd
godot --headless --path . -s tests/army_smoke.gd
godot --headless --path . -s tests/war_smoke.gd
godot --headless --path . -s tests/diplomacy_smoke.gd
godot --headless --path . -s tests/vezir_smoke.gd
godot --headless --path . -s tests/online_smoke.gd
```

Dönemlik şenlikler `-s` ile çalışan testlerde kapalıdır; bir dönemi açmak için
`load("res://scripts/core/season.gd").fixed = "kis"` (ya da `data/seasons.json` içindeki başka bir ad).

Testler `user://test_*.json` kullanır, oyuncunun kaydına dokunmaz. Ekran görüntüsü
(`-- --capture`) için `--headless` olmadan, gerçek bir görüntü sürücüsüyle çalıştır.

## Dışa aktarım

`export_presets.cfg` Android (APK, arm64 + armv7) ve iOS ön ayarlarını içerir; ekran
yatay, iki yöne dönebilir. İmza anahtarları ve ekip kimliği depoya girmez: Android
anahtarını ve Apple Team ID'yi editörün Dışa Aktar penceresinde gir.
Paket adı şimdilik `com.payitaht.oyun`; yayından önce kesinleşmeli.

## Sunucu (çok oyunculu)

- `server/` Nakama TypeScript modülüdür; `npm test` derler ve kural testlerini çalıştırır.
- Kurallar `server/src/rules.ts` içinde, `game_state.gd` ile aynı formüllerle yazıldı. Bir formül değişirse
  ikisi birlikte değişir; denge sayıları yalnızca `data/*.json` içindedir ve sunucuya derlemede gömülür.
- Oyuncu durumu `empire/state` deposunda, ada ocakları ve yuva sahipliği sistem kullanıcısının `world`
  deposundadır. Yazmalar sürüm kontrollüdür; çakışmada istek baştan okunup yeniden denenir.

## Sürekli tümleştirme

`.github/workflows/android.yml` her push'ta Godot testlerini, sunucu testlerini çalıştırır ve hata
ayıklama imzalı APK'yı `Payitaht-apk` adıyla yükler.

## Dikey düzen (deneme)

- `project.godot` → `window/handheld/orientation=1` oyunu dikey açar; `4` yapınca eski yatay düzen aynen döner.
- Hangi düzenin çizileceğini `UiTheme.tall(view)` söyler (ekranın boyu eninden büyükse dikey). Dikeyde bakış 600 birim enindedir.
- Şehir ekranı: `ui_hud.gd` → `_lay_upright`, `_arrange_card`; kamera başlangıcı `main.gd`.
- Sayfalar: `scripts/ui/tall_page.gd` üstteki resmi kurar ve geniş ekran için yazılmış satırları dar ekrana sığdırır. Dikeyde tam ekran çizilen `iznik_*` sahneleri açılmaz; aynı işlevli kaydırmalı sayfa açılır.
- Test: `tests/portrait_smoke.gd` (393×873 ve 360×640). Diğer testler yatay düzeni sınar.
- Görünüm: `scripts/ui/tall_skin.gd`. Krem sayfa, lacivert başlık çubuğu, beyaz kart, koyu yazı. `dress(body)` yatay için yazılmış sayfayı kendiliğinden boyar: ana düğme (`UiTheme.button(…, true)`) yeşil, seçili sekme lacivert, tehlikeli iş (`DANGER`) kırmızı, açma/kapama yeşil ya da gri. Bir düğümün boyanmaması için `set_meta("skinned", true)`.
- Baştan çizilen sayfalar: `scripts/ui/tall_pages.gd`. Her bina sayfası `_level_card` ile başlar (resim, seviye, sonraki seviyenin getirisi, Yükselt / Sıraya ekle / Bitir). `fill()` false dönerse sayfayı `city_dialog.gd` çizer. Canlı değişen yazılar `_live(func)` ile yenilenir.
- `city_dialog.gd` içinde canlı renk değiştiren yer `_tint(label, renk)` kullanır; `tests/portrait_smoke.gd` zemine karışan yazıyı yakalar.
- Medrese dikeyde tek listedir (`_research_list`), savaş izleme dikey çizilir (`battle_replay.gd` → `_draw_tall`).

## Devlet işleri (0.26)

- Kurallar `scripts/core/realm.gd`, sayılar `data/realm.json`. İşlemler Türkçe sebep ya da boş metin döndürür; kayıt `GameState.realm` içindedir.
- Pencereler `scripts/ui/state_page.gd`: menu, state, plan, routes, blackmarket, charity, drill. Açmak için `dialog.state.open("plan")`.
- Bina taşıma `ui_hud.gd` → `start_move`. Test: `tests/realm_smoke.gd`, pencereler `tests/portrait_smoke.gd`.
- Ada köyleri, abideler ve üç yeni bina geçici çizimlerdir; `tools/art/ada_birlestir.py` eldeki bina resimlerinden üretir.

## Giriş (0.45)

- Oyun `scenes/boot.tscn` ile açılır: önce kapak görünür, `scenes/main.tscn` arkada iş parçacığında yüklenir (`scripts/boot.gd`). Çubuk gerçek yüklemeyi gösterir.
- Kapak `scripts/ui/opening.gd`: sunucu satırı `Online` durumunu olduğu gibi söyler (adres yoksa "Hazırlanıyor"). Sunucuya 12 saniyede ulaşılamazsa oyuncuya sorulur, bağlantısız devam edilebilir.
- Duyurular `data/news.json` (yeni olan üste, her sürümde bir tane), sunucu adları `data/servers.json`. Adres yalnız `data/online.json` içindedir.
- Yeni oyuncu `scripts/ui/prologue.gd` ile başlar: kuşatma filmi, Vezir, ad ve sancak. Test: `tests/opening_smoke.gd`.
- Yeni oyuna dönmek için sahne `boot.tscn`'ye çevrilir; `main.tscn` tek başına da açılır (testler böyle kullanır).

## Yönetici paneli (0.46)

- Deneme APK'sında haritanın solunda "Yönetici" düğmesi vardır: mal, Tuğra, Berat, saat ileri alma, inşaat ve talim bitirme, bina seviyeleri, asker, düşman akını, işgal, abluka, yolsuzluk.
- `scripts/admin/cheats.gd` işi yapar, `scripts/admin/panel.gd` ekranıdır. İlk düğmede oyun `user://yonetici_oncesi.json` içine saklanır, "Eski oyunuma dön" geri getirir.
- Üç kilidi vardır: yalnız hata ayıklama (debug) derlemesinde açılır, sunucu ayarlıysa kapanır, `Google Play` paketine `scripts/admin/` hiç girmez (`export_presets.cfg`). Test: `tests/admin_smoke.gd`.

## Vali, müttefik ve meydan (0.47)

- `scripts/core/vali.gd` (`GameState.vali`, sayılar `data/vali.json`): işgal edilen şehrin valisi. Sayfa `scripts/ui/vali_page.gd`; şehri gezme `scripts/town_view.gd` + `main.gd` `visit`. Test: `tests/vali_smoke.gd`.
- Göç: `siege.gd` `check_flee` / `flee`, sayılar `data/units.json` `ai.hold.flee_after`, `flee_hours`. Test: `tests/siege_smoke.gd`.
- `scripts/core/allies.gd` (`GameState.allies`, sayılar `data/yardim.json`): bağ, takas, destek askeri, muhafız, yardım çağrısı. Yalnız çevrimdışı ittifakta çalışır; `Alliance.remote()` iken müttefik şehri yoktur. Yeni sefer türleri `support` ve `swap`. Test: `tests/allies_smoke.gd`.
- İttifak yetkileri `Alliance.RIGHTS`; bir işi yapmadan önce `Alliance.can("kick")` sorulur, sunucuda aynısını `_need_right` yapar.
- `scripts/core/meydan.gd` (`GameState.meydan`, sözler `data/meydan.json`): ada meydanı. `square` özelliği açılınca aynı sayfa (`scripts/ui/meydan_page.gd`) sunucudan okur. Test: `tests/meydan_smoke.gd`.
- `scripts/core/akin.gd` (kurallar ve oba düzenleri `data/akin.json`): akın, oyuncunun yönettiği baskın. 0,1 saniyelik sabit adımlarla ve kendi zarıyla çalışır; aynı ordu, oba, tohum ve `orders` hep aynı sonucu verir (`replay`). Ekran `scripts/ui/akin_page.gd` yalnız gösterir ve emir iletir; duman ve ateş `scripts/ui/war_air.gd` (savaş filmiyle ortak). Sefer akışı `GameState.open_akin / begin_akin / finish_akin`: ordu `wait_seconds` bekler, oyuncu gelmezse ya da yarıda bırakırsa `_siege_round` savaşı Serasker'e verir. Yönetici panelinde "Akın dene" kayıpsız deneme açar. Test: `tests/akin_smoke.gd`.
- Akının canlandırmaları `scripts/ui/akin_show.gd`: çöken binalar, savrulan parçalar (`scatter`), alevler (`fire.gdshader`), kaçan halk, kayıklar, saplanan oklar, uçan akçeler, havai fişekler. Savaşı yalnız okur, hiç değiştirmez; bu yüzden tekrarın sonucunu bozmaz. Pil tasarrufu açıkken (`lean`) azalır. Kamera uçuşu (`_fly_to`) ve ağır çekim (`_slow`) `akin_page.gd` içindedir. Duman bulutları `tools/gorsel/duman.py` → `assets/map/savas/duman.webp`; savaş filmi de aynısını kullanır.
- Şehre akın: `setup(..., town)` ile `TownView.for_akin` çıktısını alır (arsalar + sur görünümü); alan şehrin yarı ölçeğidir (`town.scale`), sur halkası, burçlar ve kapılar `tools/gorsel/sehir3d/akin_sehir.py` ile `data/city_wall.json`'dan üretilir. Ekranda sur iki katmandır (uzak yarı askerlerin altında, yakın yarı üstünde), gedikleri `scripts/ui/akin_wall.gdshader` açar. Rapor şehri de saklar ki tekrar aynı çıksın. Test: `tests/akin_town_smoke.gd`.
- Mahalle (0.51): akında adı olmayan evler ve rıhtım dükkânları da yıkılır. `scripts/ui/akin_town.gd` hangi evin yandığını bilir (gülle, yanında çöken bina, meşaleli asker, komşudan sıçrayan ateş; en çok %60'ı düşer), `scripts/ui/akin_ground.gdshader` düşen evi kendi izi içine çökertip altından `sehir_yikik.webp` resmini gösterir. Hangi nokta hangi evin: `assets/map/akin/sehir_ev_1..3.png` (Divan 1-4, 5-8, 9-12; kırmızı + 200 × yeşil), yerleri `data/akin_evler.json`. Yalnız görüntüdür: yüzdeye, ganimete, tekrara etkisi yoktur. **Şehir zemini yeniden çizilirse** `yikik.sh` ve `yikik_oyuna.py` de yeniden çalışmalı, yoksa evler kayar.
- Halk akında (`akin_show.gd`): yakındaki askerden kaçar, köşede en uzağa giden sokağı seçer, yanan evden yenileri fırlar (`pour_out`), tehlike uzaksa bir kapıdan girer.
- Yollar (0.52, `scripts/core/akin_yol.gd`): savaş alanı küçük karelere bölünür; bina, mahalle evi, sur ve deniz kapalıdır, yıkılan sur parçası açılır (`breach`). Asker `AStarGrid2D` ile köşe köşe yol bulur, kapalı kareye basmaz. Şehrin evleri `data/akin_yollar.json` içindedir (`tools/gorsel/sehir3d/yollar.py`; ev, cami ya da `town.around` değişirse yeniden çalıştır). Yıkılan ev yolu açmaz: mahallenin yıkılışı yalnız görüntüdür.
- Şehir savunması (0.53): `setup(..., town, {"defend", "night", "air"})`. `defend` iken oyuncunun askerleri `side` 1, düşman 0'dır (`mine`); düşman `storm` düzeniyle dalga dalga gelir, `start()` denene kadar süre işlemez, asker yalnız surların içine konur. Düşman güçlendirmesi `storm_hp / storm_hit`, hilal sınırı `hilal_in` (yıkılan yüzde). `won` her zaman saldıranın kazandığını söyler. Halktan toplananlar (`Man.folk`) sonuç sayımına girmez. İçeri giremeyen düşmanın üçte biri kalınca (`rout`) kaçar, savaş erken biter.
- Sur üstü (0.54): surun 2. ve 3. hâli geniştir, üstünde yürünür (`town.walk`: yürüme yerinin alandaki yüksekliği, yarı eni, halkadan dışarı kayması). Üsttekinin yeri `Man.s` (halkadaki parça + kesri) ve `lane`; `Man.top` açıkken yakın dövüş yalnız yukarıdakilerle olur (`_aloft`). Burç `taken`, kapı `opened` olabilir; geçit sorusu `up()` değil `shut()` iledir. Ekranda uzak surun üstündekiler `_stage`, yakın surunkiler `_near` katmanındadır (`_side_of_man`), yükseklik `rise()`. Sur eni değişirse `sur.py` `TW/OUT`, `town.walk` ve `akin_page.gd` içindeki `wide` birlikte değişir.
- Ordugâh (0.54): `pitch()` otağı kurar (`!ordugah`), `dig()` metris ve tabya koyar, `line_up()` orduyu dizer, `start()` başlatır; otağ yoksa ilk asker savaşı başlatır (eski yol, botlar bunu kullanır). Yer ölçüleri `data/akin.json` `camp`. Çizen `scripts/ui/akin_camp.gd`; mehter kareleri `Audio.battle_beat()` ile müziğe uyar (108 vuruş, iki vuruşta 6 kare).
- Akın bakımı (0.55): `RULES` 5 (0.56 ile 6, 0.57 ile 7). Emirlerin yeri önce yuvarlanır, sonra denetlenir (tekrar izleme ve sunucu aynı noktayı görür). `line_up()` savunmada garnizonu düşman kollarının karşısına dizer (`_muster`). Bekleme biterken `akin_page._watch_wait` son dakikayı sayar, 3 saniye kala savaşı oyuncuyla başlatır. Çizim: `_gather()` her karede görünenleri bir kez sıralar, ekran dışındakiler (asker, bina, duman, alev, parça) çizilmez.
- İç savunma (0.56): `data/akin.json` `town.works` hangi sur seviyesinde nereye karakol (okçu) ya da tabya (top) kurulduğunu yazar (`Akin.works_of`). Ayakta oldukça `cover` içindeki binalar zararın `guarded` payını alır (`kept`), asker önce onlara gider (`_first`); hiçbir bina saniyede canının `rush` payından fazlasını yitirmez. Kendi şehrindeki çizimleri `scripts/city_works.gd`, Surlar sayfasındaki satırları `next_level.gd`. Resimler `akin.py` `savun_*`; tabyanın topu ayrı çizilir ve hedefe döner.
- Zemin (0.57): `city_ground.webp` bütün kır, üstünde şehrin iki keskin yarısı (`scripts/town_ground.gd`, yerleri `data/city_layout.json` `ground_halves`); şehir görünümü ve akın aynısını kullanır. Deniz `scripts/water.gdshaderinc` ile kıpırdar: `su_dalga.png` dalga dokusu, `su_kiyi.png` denizin ve kıyının haritası (`su.py`; zemin yeniden çizilirse o da). Koyu yeşiller rüzgârda sallanır.
- Hendek ve liman (0.57): surun kolları iki yanda denize iner, liman içeride kalır; ağzını `scripts/city_chain.gd` zinciri kapatır (surun 2. hâlinden sonra, akında yıkılmaz ve geçilmez `zincir` parçası). `data/akin.json` `town.moat`: `levels` kuru ve sulu hendeğin sur seviyesi, `from`/`to` surdan uzaklığı, `bridge` köprü eni, `speed`/`ladder`/`mine` içindekine kalan hız, merdiven ve barut. `Akin.moat_of(seviye)`, `wades(yer)`; yol bulucuda hendek kareleri ağırdır (`weight`), bu yüzden asker yakınsa köprüyü seçer. Çizimi surun altında `sur_4` / `sur_5` (`CityWall.moat_layer`, `moat.gdshader`).
- Sur merdivenleri (0.57): geniş surların (görünüm 2 ve 3) iç yüzünde, her iki burçtan birinin ardında taş basamaklar. Yerleri `kent.py` `stairs()`; `oyuna.py plan` `city_layout.json` `life.stairs`e, `akin_sehir.py` `akin.json` `town.stairs`e yazar, `sur.py` resme çizer. Akında sura çıkan asker en yakın merdivene yürür ve basamaklardan iner, surdakine gitmek isteyen de oradan çıkar; gedik yolunu kesmişse molozdan iner.
- Sokaktaki kol (0.57): `scripts/city_troop.gd`, Kışla'ya göre yeniçeri kolu ve atlı devriye; işgalde çıkmazlar.
- Deniz cengi (0.61, baştan 0.72): kurallar `scripts/core/deniz.gd` (sayılar `data/deniz.json`), oyuna bağı `scripts/core/naval.gd`, ekran `scripts/ui/deniz_page.gd`. Sefer evresi `sea`: donanma limanın önünde oyuncuyu bekler, gelmezse Serasker `Battle.fight` ile bitirir. Alan 1600×1760 birimdir; `extra["town"]` (TownView `for_home` / `for_akin`) verilirse üst kenarı o şehrin limanıdır (`on_field` şehir birimini alana çevirir), yoksa açık deniz ve adacıklar. Dümen `_steer` yönleri tehlikeye göre tartar, topçu gemi `_keep_off` ile borda verip dolanır, kürekli gemi `_board` ile yandan yanaşır; gövdeler iç içe girmez. Deniz kulelerinin topları `_guns`, amiral batınca sarsılma `_shaken`, kazananın yedekte kurtardığı gemiler `towed`. Zemin ve su `scripts/ui/deniz_yer.gd` + `deniz_su.gdshader` (şehrin denizine dikişsiz bağlanır). Kamera: `_look`, `_guide` (dokunulmazsa savaşı kendisi izler). Gemi kareleri `savas.py` `gemi_*_yon`: 13 yön, sola bakanlar aynalı. Test: `tests/deniz_smoke.gd`. Rapordan izlenen film de aynı denizi kullanır (`battle_film.gd` `_water`; hangi liman olduğunu `city_dialog.gd` `harbour_of(rapor)` söyler). Açık denizdeki adacığın resmi şehir zemininden `tools/gorsel/sehir3d/adacik.py` ile kesilir.
- Paşalar (0.61): `scripts/core/pasa.gd` (`GameState.pashas`, sayılar `data/pasalar.json`), sayfa `scripts/ui/pasa_page.gd`. Paşa ya bir şehirde oturur (`post`, idare hünerleri `bonus`), ya bir seferin başındadır (`lead`, kara ve deniz hünerleri `effect`); yenilirse yaralanır. Her savaş yolu raporunu `pashas.fought` ile bildirir. Paşa parayla satılmaz. Test: `tests/pasa_smoke.gd`. 0.73: `seek(id)` haber salar; yapılanlar `did(anahtar, n)` (sayaçlar `GameState._count`, raporlar `saw`) ve `_stands()` (hazine, nüfus, bina) ile sayılır, `hire(id)` divana alır. `loyal` sadakat (`_moods`, `warm`, `zeal`), `held` bizimkinin esirliği, `captive` elimizdeki esir; kayıt `to_data()` (eski kayıt yalnız liste, sadakat 70).
- Ulu eserler (0.62): `scripts/core/eser.gd` (`GameState.works`, sayılar `data/eserler.json`). Aynı anda bir eser yükselir; aşama önce malzemesini yutar (`give`, her şehirden), sonra günlerce sürer. `dearer`: kaçıncı eserse o kadar pahalı. Kazanç `bonus` ile bütün devlete işler. Tuğra ile hızlanmaz. Çizim `scripts/city_great.gd` (yalnız payitahtta), resimler `tools/gorsel/sehir3d/eserler.py` (`<eser>_1..3`).
- Şehir olayları (0.62): `scripts/core/olay.gd` (`GameState.tales`, hikâyeler `data/olaylar.json`). Mal miktarı deponun yüzdesidir. Bir seçenek hep bedavadır; bir günde cevap verilmezse son seçenek işler. Oyuncu yokken olay birikmez. Süren etki `marks` içinde yalnız olay ve seçenek numarasıyla saklanır; ne yaptığı her zaman dosyadan okunur.
- Himaye uyarısı (0.63.2): `GameState.ends_shield(plot)` sıradaki Divan seviyesi himayeyi bitirecek mi söyler; yükselten her düğme `CityDialog.risk` / `UiHud.ask_shield` üstünden geçer. Sınır `data/units.json` `shield_divan` (sunucuda 0018). Vezir'in soru kartları `scripts/ui/ask_card.gd`'den türer.
- İttifak sayfası (0.63.1): `scripts/ui/alliance_page.gd` işi yapar, görünen sayfaları (simgeli sekmeler, görev yolu, kürsü, üyeler) `scripts/ui/alliance_look.gd` çizer. `tests/tasma_smoke.gd`: bina kartları ve ittifak sayfaları dikey telefonda ekrandan taşmasın.
- Fetih seferi (0.63): `scripts/core/fetih.gd` (`GameState.campaign`, `data/fetih.json`), sayfa `scripts/ui/fetih_page.gd`. `start()` savaşı (akın ya da deniz cengi) verir, `akin_page` / `deniz_page` `settle` ile bitince `finish()` çağırır. İlk asker inince `begin()` kaydeder: oyun kapatılırsa savaşı açılışta Serasker bitirir (`_abandoned`). Denge ölçümü: denk güçte ordu zar zor, bir buçuk katı rahat kazanır. Üç sistemin testi: `tests/eser_smoke.gd`.
- Dünya düzeni (0.64): halkalar ve bölgeler `data/world.json` `rings`, `regions`; adaları `tools/make_islands.py` dizer (`HISARS`, `KARAKOLS`), hisar/karakol/taht `data/islands.json` `special` içinde. `GameData.island_kind(id)` `"taht"`, `"hisar"`, `"karakol"` ya da `""` verir; bunların arsası yoktur. Adalar değişince: `python3 tools/make_islands.py && python3 tools/make_world_seed.py`, `GameState.SEA_VERSION` bir artar, eski kayıtların şehirlerini `Goc.mend` yerleştirir. Sunucuda `world_spots.home` yeni oyuncunun başlayabileceği yerdir (0019). Ada resimleri: `tools/gorsel/sehir3d/ozel_ada.sh`. Test: `tests/dunya_smoke.gd`.
- Göç (0.64): `scripts/core/goc.gd` (`GameState.goc`, sayılar `data/economy.json` `goc`), sayfa `scripts/ui/goc_page.gd`; sunucuda `move_city` / `stay_city`. Şehir yoldayken `siege.gate` herkesi durdurur, düşman kapıdayken varış bekler. Test: `tests/goc_smoke.gd`.
- İttifak yurdu (0.65): `scripts/core/yurt.gd` (`GameState.yurt`, sayılar `data/yurt.json`), sayfa `scripts/ui/yurt_page.gd`. Kayıt ittifakın kendi satırında, `hearth` anahtarında durur; örnek ittifaklar `gather` ile bir kez toplanır, günlük bağışları ve yapıları `tick` yürütür. Sunucuda `hearth_*` fonksiyonları (0020, `tests/sql/hearth_test.sql`); bedeller iki yerde yazılıdır, biri değişirse öteki de değişmeli. Başkasının yurduna yerleşmeyi `yurt.reserved` ve `_spot_free` durdurur. Adada külliye `island_map.gd` `kulliye` ögesi, Tam Yurt yolları `scripts/tas_yol.gdshader` + `assets/map/kulliye/yol_*.png`. Resimler: `tools/gorsel/sehir3d/kulliye.sh`. Test: `tests/yurt_smoke.gd`.
- Hisarlar (0.66): `scripts/core/hisar.gd` (`GameState.forts`, sayılar `data/hisar.json`), sayfa `scripts/ui/hisar_page.gd`. Takvim `evening(kind, t)`, sezon haftası `week(t)`. Sefer türü `fort`: ordu surların önünde `siege` evresinde bekler, `forts.ready` olunca akın açılır, kimse gelmezse akşam sonunda `alone` oynar; sonuç `finish` ile gedik puanına döner, `_hit` ve `_take` hisarı el değiştirtir. Zaman `tick` içinde `_next` olaylarıyla yürür (saatlik yapay ittifak akınları, altı saatte bir vergi, gece yarısı sandık, pazartesi bakım). Boğaz: `strait(from, to)`, `ways`, `sail`; sayfalar `strait_card` ile sorar, seçim `forts.choice`. Sunucu: `0021_forts.sql` (`fort_state` okurken gecelerin işini de görür; denemek için `fort_season.drill_from/drill_until`). Test: `hisar_smoke`, `forts_test.sql`. Yönetici panelinde "Savaş borusunu çal" var
- Sezon (0.67): kurallar yine `hisar.gd` içinde. `data` içine `number`, `fame`, `past`, `told` girdi; şan `fame_for` ile yazılır (`_take` ve gece yarısı `_watch`), pazartesi `week(t) == 1` olunca `end_season` çalışır. Sıralama `table()`, unvan `title()` (Realm.title önce buna bakar), hisardan Taht'a yürüyüş `march`. Sayılar `data/hisar.json` "season". Süs `serdar`: `ornaments.json` içinde "won" yazan süs satılmaz. Sayfa `hisar_page.gd` `_season`; biten sezon ana ekranda bir kez kendiliğinden açılır. Sunucu: `0022_season.sql` (`fort_season_state`). Test: `taht_smoke`, `season_test.sql` (`season_smoke` bayram dönemlerinindir). Yönetici panelinde "Sezonu bitir" ve "Taht'ı ver" var
- Fermanlar (0.68): `scripts/core/ferman.gd` (`gs.fermans`), sayılar `data/ferman.json`, sayfa `scripts/ui/ferman_page.gd` (`hisar_page.gd` içinden `open_forts("ferman")`, `"ferman:<id>"`). Altı rütbe 7 gün, üç ceza 2 gün; ceza sonrası 5 gün dokunulmazlık, aynı ferman 24 saatte bir. Serdar `forts.crowned()` ittifakının lideridir; Taht el değiştirince `tick` hepsini siler. Bilgisayar Serdar gece yarısı `night` ile dağıtır. Çevrimdışı ittifakların hisar gücü `weight`, kini `mood` (`hisar.gd` `_aim`). Sunucu: `0023_fermans.sql` (`ferman_give/take/state/people`). Test: `ferman_smoke`, `ferman_test.sql`. Yönetici panelinde "Taht rakipte".
- Savunma kuleleri (0.68): `scripts/core/kule.gd` (`GameState.towers`, şehirde `towers`: `list` {yer: tür}, `job`), sayılar `data/akin.json` `town` içinde `sites`, `tower`; `works` yalnız bilgisayar şehirlerinin kuleleridir ve surun kaç yer verdiğini söyler. Akına `Town.for_home` `works` ile girer, `Akin.posts_of` okur. Sayfa `scripts/ui/kule_page.gd`; yer seçme `ui_hud.gd` `start_tower` → `city_works.gd` `offer`, `site_at`. Yer eklenirse bina resimleriyle kesişmemeli. Test: `tests/kule_smoke.gd`.
- Akıcılık (0.68): kamera görüntüsü `scripts/sight.gd` (`view`, `sees`, `STEP` 30 Hz); harita düğümleri 2. çizim katmanındadır, tam sayfa ya da savaş açıkken `Sight.cover` bu katmanı kapatır. Bayrak, direk, kuş `scripts/bunting.gd` ile tek çağrıda çizilir. Dünya haritasının her karesi ayrı düğümdür (`world_map.gd` `_set_cell`), kare başına 1,5 ms iş yapılır. Büyüyen şehir zemini `city_mask.gdshader` maskesinden okur (`city_growth.gd`). Yeni canlandırma eklerken: ekranda değilse çalıştırma, 30 Hz'i geçme.
- Genel sohbet (0.69): kurallar ve süzgeç `scripts/core/sohbet.gd` (`GameState.talk`, kayıtta `talk`; `clean()` mektupta, meydanda ve ittifakta da çalışır), sözler ve yasak kelimeler `data/sohbet.json`, ekran `scripts/ui/chat_panel.gd` (HUD `open_chat()`), şerit `scripts/ui/chat_strip.gd` (Divanhane 2'den sonra; Ayarlar'dan kapanır). Test `tests/sohbet_smoke.gd`.
- Profil ve ayarlar (0.70.0): `scripts/ui/profil_page.gd` (`open_settings("profile"/"crest"/"ledger"/"options")`), açma kapama madalyonu `scripts/ui/medal_switch.gd`, düz simgeler `assets/ui/bar/*.svg`. Sıfırlama kendi sayfasında sorulur.
- Kapılar (0.71): menüdeki üç kapı ve sekmeleri `scripts/ui/state_page.gd` `DOORS`, `doors()`, `enter()`; hangi Divan seviyesinde ne açılır `OPENS`.
- Özel mesajlar (0.71): `sohbet.gd` `PRIVATE`, `with(kişi)`, `data["letters"]`; `GameState.write_letter` iki tarafı da oraya yazar. Sunucuda `mail_talk` (0024, `tests/sql/letters_test.sql`). Sohbetteki unvan `Ferman.rank_of`.
- Ulak (0.74): `scripts/ui/ulak_page.gd` raporları, hafiye haberlerini, mektupları ve özel mesajları tek listede gösterir (`open_reports(süzgeç)`; `CityDialog.FULL` sayfaları hep tam ekrandır). Sohbette artık "Özel" sekmesi yoktur; özel mesaja Ulak'tan girilir, dönüş oraya olur.
- Alt çubuk (0.74): `scripts/ui/bars.gd` ve `icon_button.gd`, kabartması `tools/gorsel/sehir3d/altbar.py`; sohbet düğmesi haritanın üstünde yüzer (`chat_strip.gd`).
- Sancak seçici (0.74): `scripts/ui/sancak_picker.gd` `open(üstüne, renk, arma, sekme, başlık)`; `chosen` her dokunuşta, `done` kapanınca. Armalar `GameState.EMBLEM_GROUPS`, renkler `FLAG_COLORS` / `FLAG_NAMES` (yeni renk hep sona eklenir; sunucuda 0025).
- Vali sayfası (0.74): `scripts/ui/vali_page.gd` kendi sahnesini çizer (`governor` sayfasında üst resim gizlidir). Vali yokken üç aday yan yana durur (`_candidates`), sonra ibre (`Dial`), sandık, emir kartları, vergi ve düzen madalyonları gelir. Resimler `assets/ui/vali` (`arma.py`, `vali_son.py`).
- Bozgun (0.74): `akin_camp.gd` `rout(renk, nereden)`: yenilen tarafın mehteri çalgısını bırakıp kaçar (`mehter_kac_*`), otağın sancağı iner; `akin_page._ended` çağırır.
- Adlar (0.74.1): `scripts/core/isim.gd` oyuncu, şehir ve ittifak adını denetler (`clean`), eski kaydı onarır (`mend`), benzer görünenleri eş sayar (`key`); sunucuda aynısı `0026_names.sql`. Görünmez işaretler sohbette ve mektupta da silinir (`Sohbet.clean`). Test: `tests/isim_smoke.gd`, `tests/sql/names_test.sql`.
- İnşaat hâlleri (0.75): `scripts/scaffold.gd` `stage_at` (temel, `a` ilk taş sıraları, `b` saçağa kadar, iskele); yarım bina `assets/map/insaat/<bina>_<görünüm><a|b>.webp` (rıhtımda `liman/`), arsanın kendi resmi yerine çizilir (`building_slot.gd` `half_built`). Yeni görünüm getiren yükseltmede ikinci yarıda yeni hâlin yarısı görünür. Çizim: `tools/gorsel/sehir3d/insaat.py` binanın kendi duvarını keser; yeni bina ya da görünüm eklenince `insaat.sh`, `insaat_oyuna.py`.
- Kule meydanları (0.75): `data/akin.json` `town.sites` ile `kent.py` içindeki açık kareler aynı yerlerdir; biri değişirse öteki de değişir, zemin yeniden çizilir.
- İttifak sahneleri (0.75): sayfaların ortak parçaları `scripts/ui/scene_parts.gd`; çubukların boyalı simgeleri `bars.gd` `PAINTED` (`tools/gorsel/sehir3d/simge.py`).
- Muhtesip (0.75): `scripts/net/muhtesip.gd` (`Social.keeper`), sayfa `scripts/ui/muhtesip_page.gd`, yasaklının gördüğü `scripts/ui/closed_door.gd`, sunucu `0027_muhtesip.sql`. Düzenin tamamı `docs/TOPLUM.md`. Test: `tests/muhtesip_smoke.gd`, `tests/sql/muhtesip_test.sql`.
- Keşif (0.76): `scripts/core/kesif.gd` yalnız okur. `openings` Divanhane'nin açtıklarını `fetih.json`, `pasalar.json`, `economy.json` ve `realm.json` içinden toplar; `state_page.gd` `OPENS` ile aynı kalmalı (`kesif_smoke` bakar). `tip` tek öneri verir, sırası `_tips` içindeki sıradır; açılan ya da sonraya bırakılan öneri `stats["tip_<id>"]` damgasıyla susar. `add_news(..., go)` habere sayfa düğmesi ekler.
- Deniz cenginin terazisi (0.75): iki kadırga birbirine yanaşırken kimin bekleyeceğini gemideki `luck` zarı söyler ve yanaşacağı bordayı ancak 300 birimden yakında seçer; eskiden sıradaki yeri yüzünden hep gelen taraf kazanıyordu. `tests/deniz_smoke.gd` denk filoda emirsiz oyuncunun kazanmadığını, emir verenin kazandığını yoklar. On iki kadırga on ikiye karşı, on iki ayrı zarla ölçüldü (0.77): emirsiz 1 galibiyet; tek emir vaktinde (Borda 12. ya da Rampa 20. saniyede) 12, geç kalınca (Borda 26.) 6, (Rampa 32.) 11; iki emir 4 ve 9. saniyede 12, 30 ve 40. saniyede 10, 50 ve 60. saniyede 1. On altı kadırgaya karşı hiçbir emir sırası yetmez. Emir vermek yeter, ama vaktinde. Bu yüzden denge değişmedi; 11. saniyede hiç emir verilmediyse ekran bir kez uyarır (`deniz_page.gd _teach`).
- Kayıt (0.77): `save_game` dosyanın sonuna metnin md5 parmak izini (`"muhur"`) yazar. Yedek ancak izi tutan ve `whole()` diyen dosyadan alınır; `whole` her şehrin arsasını, bilinen binayı, Divanhane'yi ve adayı yoklar. Bozuk ana dosya `.bozuk` adıyla kenara konur, sağlam yedek açılır; hiçbiri sağlam değilse okunabilen kısmı son çare olarak açılır ve oyuncuya söylenir. Eski, izsiz kayıtlar açılır.
- Onaylar (0.77): "Emin misin?" bekleyen her düğme `tall_pages.gd disarm()` ile unutulur; pencere kapanınca, sayfa ve şehir değişince çağrılır. Yeni bir onaylı düğme eklersen oraya da ekle. Tuğra onayı (`sure.gd`) şehir, arsa, bina, seviye ve bedele bağlıdır; bedel artarsa yeniden sorar. Ulak silme onayı o an görünen raporların kimliklerini tutar, sonradan gelen silinmez. Hepsini `tests/onay_smoke.gd` yoklar.
- Rıhtım resimleri (0.77): bir bina rıhtımda ya da surda duruyorsa her sayfada düz çizimi kullanılır; `GameData.straight_at(arsa)` söyler.
- Rafa kalkanlar (0.74): `data/eserler.json` `shelved: true` iken ulu eserler hiçbir yerde görünmez, ilerlemez ve kazanç vermez; kayıttaki eserler durur. `tests/eser_smoke.gd` ikisini de dener.
- Dış denetim (0.74): 15 bulgunun hatalı olanları `tests/denetim_smoke.gd` içinde rapordaki gibi oynanır. Kurallar: Tuğra isteyen "Bitir" iki kez sorar (`scripts/ui/sure.gd`); bekleyen öğretici adımı yapılmadan geçilmez, penceresi yoksa onu açan adıma döner (`back`, `do`); `readable()` binası ya da deposu eksik kaydı geçirmez; gün, olayın kendi saatinde değişir (`_ensure_tasks(t)`); ilk saatler kapakta değil şehre girince başlar (`begin_reign()`, kayıtta `unseen`); Paşa'nın huzuru başkentin hazinesine bakar; oyuncunun yönettiği deniz savaşında kayıp, savaşa çıkan donanmadan düşülür.
- Saldırı haberi (0.71): `ui_hud.gd` `alarms()` gelen, kapıda bekleyen ve düşmüş her şeyi sayar; her biri bir kez kart (`scripts/ui/alarm_card.gd`) açar, şerit (`siege_strip`) durdukça sayar.
- Canlı hisar adaları (0.71): resimlerde (`dunya/taht`, `hisar_*`, `karakol_*`) bayrak, asker ve gemi yoktur; `scripts/world_fort.gd` çizer. Direklerin, tabyaların, talim yerlerinin konumu `data/adalar_can.json` (resimle birlikte `ada.py` yazar; yalnız konum için `yer=1`), asker ve gemi tabakası `tools/gorsel/nobet.py`.
- Şehrin kuzeyi (0.71): surun ötesindeki açık arazi `city_north.webp`, `city_growth.gd` `_lay_north`; kamera sınırı `main.gd` `BOUNDS`.
- Deniz devriyesi (0.72): `scripts/core/devriye.gd` (`GameState.patrol`, `data/devriye.json`), sayfa `scripts/ui/devriye_page.gd`. Ufukta üç harami filosu; `start()` savaşı verir, `finish()` ganimeti, puanı ve rütbe armağanını yazar, 8 saat sonra yenileri gelir. Kapısı Seferler › Devriye. Test: `tests/devriye_smoke.gd`.
- Savaş düzenleri (0.56): `Akin.SHAPES`, yerler `Akin.place(düzen, kaçıncı, top mu)`; `line_up(düzen)` dizer, `take_back()` (`!topla` emri) herkesi ordugâha geri çeker. Yakın dövüşenler vuruş aralarında binanın çevresindeki kendi yerlerine geçer (`_close_round`).
- Topun yönü (0.56): `agir_*_yon.webp` her topun dört başka yönüdür (`savas.py` `LAID`, sola bakanlar aynadaki hâli); `akin_page.gd` `_laid`, `_piece`, namlu ağzı `muzzle`.
- Adımlar karelere bölünür (0.56): `step()` bütün adımı yapar (testler, sunucu, botlar); ekran `work(kaç asker)` ile adımı parça parça ilerletir, adım bitince `show_now()` ile gösterir. Bu yüzden ekran `sim.time`, `m.pos` yerine `sim.shown`, `m.seen_from`, `m.seen` okur. Emir yarım adımın içine girmez: `settle()` önce adımı bitirir. Kare hızı düşerse `akin_page.gd` `_ease` katmanları sırayla çizer, dumanı azaltır.
- Akın sayfası perde arkasında yüklenir: `ui_hud.gd` `_behind_curtain(AkinPage.art(battle))`. Testlerde (headless) perde yoktur, sayfa hemen açılır.
- Kapıdaki düşman: gelen sefer `"gate"` evresinde `gate_seconds` bekler (`GameState._wait_at_gate`; abluka, işgalli şehir ve müttefik beklemez). `open_akin` savunmayı da açar, `_resolve_defense` sonucu yazar; kimse gelmezse Serasker çözer. Testlerde varış saatine `gate_seconds` eklemek gerekir. `drill_defense(kat)` kayıpsız tatbikattır (Kuşatma sayfası, Danışman ve yönetici paneli). Test: `tests/akin_defense_smoke.gd`.
- Savaşın havası `scripts/ui/akin_sky.gd`: gece, yağmur, sis, şimşek; ışıklar ayrı küçük resimde toplanıp sahneye çarpılır. Gece menzili, yağmur barutu kısar (`data/akin.json` `air`). Saat ve yağmur `DayLight`'tan gelir; testte `DayLight.fixed_hour`, `fixed_rain` verilir.
- Savaş müziği `assets/audio/savas/davul.ogg` + `mehter.ogg` aynı boydadır ve birlikte döner; `Audio.battle_heat` zurnaları açar. Kaynak: `python3 tools/audio/muzik.py mehter`.
- Mahalle meydanları (0.67): şehir zeminindeki beş küçük camiden dördü çeşmeli çarşı meydanı oldu (`kent.py` `mosque=2`, `sehir.py` `square`). Zeminin birkaç yerini baştan boyamadan değiştirmek için `yama.sh` (yalnız o yerleri çizer) → `yama.py` → `oyuna.py zemin`, `siper`, `yikik_oyuna.py`, `yollar.py`. `city_layout.json` içinde adları hâlâ "mescit"tir.
- Akın kuralı değişince `akin.gd` `RULES` bir artırılır; eski raporlarda “yeniden izle” düğmesi çıkmaz (`can_replay`), çünkü aynı emirler artık başka biter.
- Şehrin dışındaki kır: `town.around` kadar (sol, üst, sağ, alt; şehir birimi) `assets/map/akin/cevre_*.webp`, `tools/gorsel/sehir3d/cevre.sh` çizer. Figür boyu `akin_page.gd` `TOWN_MAN`, kamera `REST`, `NEAREST`.
- İnsan sayfaları (0.51): `halk.webp` her satır bir kişi, 6 yürüyüş karesi (`city_life.gd` `stride`); `halk_kac.webp` 10 kişi, 6 koşu karesi önden + 6 arkadan; `er_*.webp` 15 sütun (`battle_film.gd` sabitleri: 0-5 yürüyüş, 6 duruş, 7-9 vuruş, 10 vuruldu, 11 yerde, 12 sevinç, 13-14 doldurma); `er_al_arka.webp` aynı erlerin arkadan 12 karesi (`BACK`).
- Akın resimleri: `tools/gorsel/sehir3d/akin.py` (Blender) → `akin_oyuna.py` (oyuna koyar, yerlerini `data/akin.json` `sprites` içine yazar); eşkıya giysileri `eskiya_renk.py`.

## Resim belleği (0.41)

- Büyük resimler (`city_ground_*`, `map/ada/*`, `world_sea`, `map/sur/*`) "VRAM Compressed" içe alınır (`compress/mode=2`): telefonda sekizde bir yer tutar, APK'da biraz daha büyüktür. Yenisi eklenince aynı ayar verilir.
- Bina resmini `GameData.building_texture` verir; yalnız son 10 tanesi elde tutulur, şehirde duranları arsalar tutar. Resmi bir sözlükte saklama.
- Bina sayfasındaki on görünüm `assets/ui/gorunum/<bina>.webp` sayfasından, resmin boyalı kısmı `data/building_bounds.json` dosyasından gelir. Bina çizimi değişince: `godot --headless -s tools/gorsel/gorunum.gd`, sonra `--import`. Test: `tests/looks_smoke.gd`.
