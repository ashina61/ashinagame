# Toplum özellikleri (kilitli)

Ikariam'dan eksik kalan oyuncular arası özelliklerin altyapısı kuruldu, ama **hepsi kilitli**.
Oyunda yalnız Profil → Ayarlar → **Yakında** listesinde görünürler.

| Kimlik | Özellik | Sunucu (0004_social.sql) | Oyun (`Social`) |
| --- | --- | --- | --- |
| `mail` | Oyuncular arası mektup, engelleme, şikâyet | `mail`, `blocks`, `player_reports`; `mail_send` (dakikada 5), `mail_read`, `mail_delete`, `mail_unread`, `block_player`, `report_player` | `mail_send`, `mail_box`, `mail_read`, `mail_delete`, `block`, `report` |
| `chat` | Genel sohbet ve ada sohbeti | `chat_messages`; ada kanalını yalnız o adada şehri olan okur; engellenenin satırları gizli; 3 sn sınırı, kanal başına 500 satır | `chat_post`, `chat_lines`, `island_channel` |
| `square` | Ada meydanı: adanın konuları ve cevapları (0014) | `square_topics`, `square_posts`; yalnız adada şehri olan okur ve yazar, engellenen gizli, 5 sn ve saatte 3 konu sınırı; `square_open`, `square_say`, `square_drop` | aynı adlar; kilitliyken `GameState.meydan` valileri konuşturur |
| `rankings` | Toplam, bina, ilim, ordu, şehir sıralamaları | `player_scores`; `report_score` (saatte ~2.000 puandan hızlı artış reddedilir), `rankings` | 10 dakikada bir `report_score`, `rankings` |
| `market` | Oyuncu pazarı | `market_offers`, `deliveries`; aynı anda 5 teklif, fiyat 1/4 ile 4 kat arası; mal teslimatla gelir, bir kez alınır | `market_post` (mal şehirden çıkar, ret gelirse geri döner), `market_offers`, `market_take`, `market_cancel`, `claim_deliveries` |
| `island` | Ada ocaklarına ortak bağış | `site_levels`, `island_sites`, `island_donations`; `island_donate` | `island_donate` |
| `pacts` | İttifaklar arası dostluk, saldırmazlık, ticaret | `alliance_pacts`; `pact_propose` / `pact_answer` / `pact_cancel` (lider ve vekil) | aynı adlar |
| `push` | Telefon bildirimleri | `push_devices`; `push_register` (oyuncu başına 5 cihaz), `push_unregister` | `push_register` |
| `billing` | Google Play'den Tuğra | `purchases` + `grant_purchase` (0003) | `Vip.PACKS` |
| `accounts` | E-posta ile hesap bağlama | Supabase Auth | `link_email` |
| `pvp` | Gerçek oyunculara yağma, işgal, abluka | `pvp_attacks`; `pvp_attack` (himayedeki oyuncu korunur: tek şehir, Divan 8'in altında, hiç saldırmamış; aynı ittifak ve dostluk/saldırmazlık anlaşması engeller), `pvp_resolve` (yalnız savunan, varıştan sonra), `pvp_recall` | `pvp_attack`, `pvp_waiting`, `pvp_resolve`, `pvp_recall` |
| `own_arma` | Berat sahibinin kendi sancak resmi | `own_armas`; resim önce **bekliyor** durur, Supabase'de `status` = `onayli` yapılmadan başka oyuncuya görünmez | `set_own_arma`, `own_armas` |

## Muhtesip: şikâyetler kime gider (0.75, `0027_muhtesip.sql`)

Oyunun görevlisi **Muhtesip**'tir (sen), yanına **yardımcılar** alabilir.

1. Oyuncu bir sözün, mektubun ya da konunun yanındaki "Şikâyet et"e basar. Sunucu şikâyet
   edilenin gerçek son sözlerini kendisi ekler; telefondan gelen yazıya güvenmez.
2. Şikâyet Muhtesip'in kutusuna düşer (Menü → Muhtesip; kapı yalnız görevliye görünür).
3. Karar: suçsuz, uyar, adını değiştir, sustur (yardımcı en çok 168 saat), yasakla (yalnız Muhtesip).
   Her karar deftere yazılır, cezalar geri alınabilir. İki tarafa da sonuç bildirilir.
4. Susturulan yazamaz, yasaklanan oyuna girince kapalı kapıyı, sebebi ve bitişi görür. İkisini de
   sunucudaki tetikleyiciler uygular; telefonu değiştirmek işe yaramaz.

Sunucu kurulunca bir kez Supabase SQL Editor'de:
`select public.make_muhtesip('Oyundaki adın');` Yardımcılar sonra oyunun içinden atanır.
Sunucu yokken yönetici panelindeki "Muhtesip masası" örnek şikâyetlerle çalışır.
Eksik: oyuncunun kendi değiştirdiği ad henüz sunucuya gitmiyor (sunucu kurulunca eklenecek).

## Kilit nasıl çalışır

İki anahtar birden açık olmalı:

1. **Oyun:** `data/features.json` içinde `"enabled": true` (yeni sürüm çıkınca).
2. **Sunucu:** Supabase SQL Editor'de
   `update public.features set enabled = true where id = 'mail';`

Kilitliyken oyun hiçbir istek göndermez ve "Bu özellik yakında açılacak." der. Sunucu da her
fonksiyonun başında `_need_feature` ile kontrol eder, yani eski bir oyun sürümü ya da elle
yazılmış bir istek de kilidi aşamaz. Oyuncular `features` tablosunu yalnız okuyabilir.

## Açmadan önce yapılacaklar

- **Her şeyden önce:** sunucuyu kurmak (`docs/cevrimici.md`) ve 0004'ü çalıştırmak.
- **mail / chat / square:** Play Store oyuncu içeriği kuralı: engelleme ve şikâyet hazır; şikâyetlere
  Muhtesip bakar (yukarıda), küfür süzgeci oyunda. Açmadan önce `make_muhtesip` çalıştırılmalı.
- **rankings:** ekonomi hâlâ telefonda hesaplanıyor; puan sınırı kaba hileyi durdurur, tam
  koruma için hesapların sunucuya taşınması gerekir.
- **market / island:** mal telefonda düşülür, sunucu satıcının gerçekten malı olup olmadığını
  bilemez. Açmadan önce kaynakların sunucuda tutulması gerekir (sunucu yetkili ekonomi).
- **pvp:** savaşı savunanın telefonu hesaplar (`GameState`'in savaş kodu). Bir gün açmayan
  savunanın yenik sayılması için zamanlanmış bir sunucu işi (pg_cron) eklenecek. Arayüz
  (hedef seçimi, gelen saldırı uyarısı) bu kilit açılırken eklenecek.
- **push:** Godot için Firebase Cloud Messaging eklentisi ve bildirim gönderen bir Supabase
  Edge Function gerekir; tablo ve kayıt hazır.
- **billing:** Google Play Billing eklentisi ve makbuzu doğrulayıp `grant_purchase` çağıran bir
  Edge Function (service_role anahtarı yalnız orada) gerekir.
- **accounts:** e-posta hazır; Google ile giriş için Supabase'de Google sağlayıcısı ve
  telefonda tarayıcı akışı gerekir.

## Testler

```sh
godot --headless --path . -s tests/social_smoke.gd   # kilitler, sahte sunucuyla çağrılar, Yakında listesi
# SQL kuralları (boş veritabanında stub, bütün migration'lar ve seed_world.sql'den sonra):
#   ... -f tests/sql/social_test.sql, tests/sql/muhtesip_test.sql
```

## Haftalık ittifak görevleri (açık)

- Her Pazartesi 00:00'da (İstanbul) ittifaka 3 görev gelir: **İttifak hazinesi** her hafta vardır; diğer ikisi
  ittifaka ve haftaya göre şu listeden seçilir: inşaat bitirmek, asker yetiştirmek, araştırma, ada ocaklarına bağış,
  Bedesten alışverişi, seferde zafer.
- Hedef = görevin üye başı payı × üye sayısı (en az 3). Üyelerin işleri toplanır.
- Hedef dolunca, payının en az dörtte birini yapan her üye ödülünü ayrı ayrı alır. Üçünü de alan "haftanın sandığını" açar.
- İttifak değiştiren oyuncunun işleri eski ittifakta kalır; aynı hafta ödülü iki kez alınamaz.
- Sayılar ve ödüller `data/alliance_tasks.json` içinde; sunucudaki karşılığı `alliance_task_defs` tablosu.
- Çevrimdışı örnek üyeler hafta boyunca kendi hızlarında ilerler (hedefin yaklaşık %75–100'ü).
- Sunucu: `alliance_task_add` (oyuncunun sayaçları, dakikada bir), `alliance_tasks_state`, `alliance_task_claim`.
  Ekonomi henüz sunucuda olmadığı için miktarlar istemciden gelir; her çağrı ve her hafta için üst sınır var.
