# Veri güvenliği formu

Form, yayımlanan sürümün gerçekten yaptığını anlatmalı. İki durum var.

## A. Sunucu kapalıyken (`data/online.json` boş)

- Uygulama kullanıcı verisi topluyor ya da paylaşıyor mu? **Hayır.**
- Oyun hiçbir yere bağlanmıyor. Kayıt telefonda durur. Google'ın kendi telefon yedeği geliştiriciye veri vermez.

## B. Sunucu açılınca

- Veri topluyor mu? **Evet.** Paylaşıyor mu? **Hayır** (Supabase bizim adımıza işleyen hizmet sağlayıcıdır).
- Aktarılırken şifreleniyor mu? **Evet** (HTTPS).
- Kullanıcı silinmesini isteyebilir mi? **Evet.** Oyun içinde Menü, Ayarlar, "Hesabımı ve oyunumu sil";
  ayrıca web'den istek için gizlilik sayfasının "Silmek istersen" bölümü. Silme adresi olarak o sayfa verilir.

| Veri türü | Toplanır | Zorunlu mu | Amaç |
|---|---|---|---|
| Kişisel bilgiler, Kullanıcı kimlikleri (takma adlı hesap) | Evet | Evet | Uygulama işlevi, hesap yönetimi |
| Kişisel bilgiler, Ad (oyundaki takma ad) | Evet | Evet | Uygulama işlevi |
| Mesajlar, Diğer uygulama içi mesajlar | Evet | İsteğe bağlı | Uygulama işlevi, güvenlik |
| Fotoğraflar (yalnız yüklenen sancak resmi) | Evet | İsteğe bağlı | Uygulama işlevi, kişiselleştirme |
| Uygulama etkinliği, Diğer kullanıcı içeriği (oyun kaydı) | Evet | Evet | Uygulama işlevi |
| Konum, rehber, takvim, sağlık, finans, reklam kimliği | Hayır | | |

Satın alma eklenince "Satın alma geçmişi" satırı da eklenir.

## İzinler

- `INTERNET`: çevrimiçi dünya için. `VIBRATE`: titreşim.
- Fotoğraf izni **yoktur**; sistemin resim seçicisi kullanılır, fotoğraf izni beyanı gerekmez.
