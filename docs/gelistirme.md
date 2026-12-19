# Geliştirme notları

Payitaht **Godot 4.3** ile açılır ve test edilir. Kod 4.3 API'lerini kullanır
(`draw_circle` kenar yumuşatma, `InputEvent.DEVICE_ID_EMULATION`), 4.2 ile derlenmez.

## Klasörler

| Yol | İçerik |
| --- | --- |
| `data/buildings.json` | Bina tanımları: ad, kategori, arsa türü, en üst seviye, süre formülü, kademe görselleri |
| `data/city_layout.json` | 24 arsanın konumu, türü (`land`, `coast`, `wall`) ve başlangıç binası |
| `scripts/core/game_data.gd` | `GameData` autoload'u: veri dosyalarını okur, değişmez |
| `scripts/core/game_state.gd` | `GameState` autoload'u: şehir durumu, inşaat kuyruğu, kayıt |

## Zaman ve kayıt

- İnşaat süresi: `base_seconds × time_growth^(hedef seviye − 1)` saniye.
- Görsel kademeler `tier_levels` ile belirlenir (1–5, 6–12, 13+). Bir kademenin
  görseli yoksa en yüksek çizilmiş kademe kullanılır. Görselin dayanak noktası
  doku boyutundan hesaplanır; 256 ve 512 piksellik görseller aynı tabana oturur.
- İşler Unix zaman damgasıyla saklanır; oyun kapalıyken geçen süre açılışta işlenir.
- Kayıt `user://payitaht_save.json` dosyasına, önce `.tmp` dosyasına yazılıp
  yeniden adlandırılarak yapılır. Uygulama arka plana geçince ve kapanınca da kaydedilir.
- Bozuk ya da eski sürüm kayıt yeni oyunla değiştirilir.

## Testler

```sh
godot --headless --path . -s tests/game_state_smoke.gd
godot --headless --path . -s tests/greybox_smoke.gd
godot --headless --path . -s tests/hud_smoke.gd
godot --headless --path . -s tests/hud_smoke.gd -- --compact
godot --headless --path . -s tests/visual_lock_smoke.gd
```

Testler `user://test_*.json` kullanır, oyuncunun kaydına dokunmaz. Ekran görüntüsü
(`-- --capture`) için `--headless` olmadan, gerçek bir görüntü sürücüsüyle çalıştır.

## Dışa aktarım

`export_presets.cfg` Android (APK, arm64 + armv7) ve iOS ön ayarlarını içerir; ekran
yatay, iki yöne dönebilir. İmza anahtarları ve ekip kimliği depoya girmez: Android
anahtarını ve Apple Team ID'yi editörün Dışa Aktar penceresinde gir.
Paket adı şimdilik `com.payitaht.oyun`; yayından önce kesinleşmeli.
