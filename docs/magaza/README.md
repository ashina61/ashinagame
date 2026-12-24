# Mağaza evrakı

Play Store kaydı için gereken her şey burada. Doldurulacak yerler `[[...]]` ile işaretli.

| Dosya | Nereye |
|---|---|
| `tanitim.md` | Mağaza girişi: ad, kısa ve uzun açıklama, sürüm notu |
| `veri-guvenligi.md` | Play Console, "Uygulama içeriği", Veri güvenliği formu |
| `yas-derecelendirme.md` | Yaş derecelendirme anketi, hedef kitle, reklam ve diğer beyanlar |
| `gizlilik.html` | İnternette açık bir adrese konur, adresi Play Console'a yazılır |
| `gorsel/simge_512.png` | Uygulama simgesi |
| `gorsel/one_cikan_1024x500.jpg` | Öne çıkan görsel |
| `gorsel/ekran_1..8.jpg` | Telefon ekran görüntüleri (1080x1920) |

`gizlilik.html` elle değiştirilmez: metin `data/privacy.json` içindedir (oyunda da aynısı görünür),
`python3 tools/magaza/gizlilik.py` sayfayı yeniden yazar.

## Sırayla yapılacaklar

1. Play Console hesabı aç, kimlik doğrulamasını bitir.
2. Kendi imza anahtarını üret (`docs/APK.md`), yedeğini iki ayrı yerde sakla. Şifresi depoya girmez.
3. `gizlilik.html` dosyasını açık bir adrese koy (GitHub Pages yeterli).
4. Uygulamayı oluştur, bu klasördeki yazıları ve görselleri gir.
5. AAB biçiminde paket yükle: önce iç test, sonra kapalı test.
6. Yeni kişisel hesaplarda kapalı test en az 12 kişiyle 14 gün sürer
   (https://support.google.com/googleplay/android-developer/answer/14151465).
7. Yayın başvurusu.

Yeni uygulamalar Android 16'yı (API 36) hedeflemek zorunda
(https://support.google.com/googleplay/android-developer/answer/11926878). Oyun Godot 4.7.2 ile bunu karşılıyor.
