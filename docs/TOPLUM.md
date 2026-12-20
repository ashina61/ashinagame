# Toplum özellikleri (kilitli)

Ikariam'dan eksik kalan oyuncular arası özelliklerin altyapısı kuruldu, ama **hepsi kilitli**.
Oyunda yalnız Profil → Ayarlar → **Yakında** listesinde görünürler.

| Kimlik | Özellik | Sunucu (0004_social.sql) | Oyun (`Social`) |
| --- | --- | --- | --- |
| `mail` | Oyuncular arası mektup, engelleme, şikâyet | `mail`, `blocks`, `player_reports`; `mail_send` (dakikada 5), `mail_read`, `mail_delete`, `mail_unread`, `block_player`, `report_player` | `mail_send`, `mail_box`, `mail_read`, `mail_delete`, `block`, `report` |
| `chat` | Genel sohbet ve ada sohbeti | `chat_messages`; ada kanalını yalnız o adada şehri olan okur; engellenenin satırları gizli; 3 sn sınırı, kanal başına 500 satır | `chat_post`, `chat_lines`, `island_channel` |
| `rankings` | Toplam, bina, ilim, ordu, şehir sıralamaları | `player_scores`; `report_score` (saatte ~2.000 puandan hızlı artış reddedilir), `rankings` | 10 dakikada bir `report_score`, `rankings` |
| `market` | Oyuncu pazarı | `market_offers`, `deliveries`; aynı anda 5 teklif, fiyat 1/4 ile 4 kat arası; mal teslimatla gelir, bir kez alınır | `market_post` (mal şehirden çıkar, ret gelirse geri döner), `market_offers`, `market_take`, `market_cancel`, `claim_deliveries` |
| `island` | Ada ocaklarına ortak bağış | `site_levels`, `island_sites`, `island_donations`; `island_donate` | `island_donate` |
| `pacts` | İttifaklar arası dostluk, saldırmazlık, ticaret | `alliance_pacts`; `pact_propose` / `pact_answer` / `pact_cancel` (lider ve vekil) | aynı adlar |
| `push` | Telefon bildirimleri | `push_devices`; `push_register` (oyuncu başına 5 cihaz), `push_unregister` | `push_register` |
| `billing` | Google Play'den Tuğra | `purchases` + `grant_purchase` (0003) | `Vip.PACKS` |
| `accounts` | E-posta ile hesap bağlama | Supabase Auth | `link_email` |
| `pvp` | Gerçek oyunculara yağma, işgal, abluka | `pvp_attacks`; `pvp_attack` (yeni oyuncu 3 gün korunur, aynı ittifak ve dostluk/saldırmazlık anlaşması engeller), `pvp_resolve` (yalnız savunan, varıştan sonra), `pvp_recall` | `pvp_attack`, `pvp_waiting`, `pvp_resolve`, `pvp_recall` |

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
- **mail / chat:** Play Store oyuncu içeriği kuralı: engelleme ve şikâyet hazır. Şikâyetleri
  okuyacak bir moderasyon düzeni (service_role ile `player_reports`) ve küfür süzgeci gerekir.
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
#   ... -f tests/sql/social_test.sql
```
