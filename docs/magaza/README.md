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

1. Play Console hesabı aç (18 yaş, bir kez 25 dolar, kimlik doğrulama).
2. Yükleme anahtarı üretildi ve hesap sahibine verildi; yedeğini iki ayrı yerde sakla. Depoya girmez (`docs/APK.md`).
3. Oyuncuların yazacağı e-posta adresini gizlilik metnine ekle, sayfayı açık bir adrese koy.
4. Uygulamayı oluştur (`com.payitaht.oyun`, sonradan değişmez), bu klasördeki yazıları ve görselleri gir.
5. İmzalı paketi (`docs/APK.md`) önce iç teste, sonra kapalı teste yükle.
6. Yeni kişisel hesaplarda kapalı test en az 12 kişiyle aralıksız 14 gün sürer
   (https://support.google.com/googleplay/android-developer/answer/14151465).
7. Yayın başvurusu.

Çalışmayan düğme mağaza sürümünde görünmez: "Google Play ile giriş" `accounts`, Tuğra keseleri
`billing` özelliği açılınca çıkar (`data/features.json`).
