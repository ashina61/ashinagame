# Payitaht · İznik mobil tasarım kilidi

21 Aralık 2026 tarihinde onaylanan altı ekran için aşağıdaki Godot görüntüleri görsel referanstır. Medrese ağacı aynı tasarım yönünün araştırma örneğidir. Önizlemeler 0.18.0 üzerinde, 1600 × 720 pikselde oluşturuldu. 0.19.0 üst barı ve boş durum kartları bu kapsamın dışındadır.

## Ortak kurallar

Yatay telefonda koyu lacivert zemin, ince İznik bordürü, altın kontur ve turkuaz işlem düğmeleri kullanılır. Büyük köşe çinileri ve sabit tam boy danışman sütunu kullanılmaz. Arayüz, metinler ve dokunma alanları cihazın güvenli alanına uyarlanır. Görsellerdeki fiyat, ad, bakiye, sürüm ve seviyeler örnektir. Gerçek değerler oyun durumundan gelir.

## Profil

Sancak solda kalır. Sağda oyuncu adı, şehir, seviye, puan, Tuğra ve ödül bulunur.

![Profil](Payitaht-Profil-Onizleme.png)

## Sancak

Arma ve renk aynı ekranda seçilir. Değişen sancak anında görünür ve seçim ekranı açık kalır.

![Sancak](Payitaht-Sancak-Onizleme.png)

## Ayarlar

Soldan konu seçilir. Yalnızca o konuya ait seçenekler sağda açılır.

![Ayarlar](Payitaht-Ayarlar-Onizleme.png)

## Kışla ve tersane

Alt sırada birlik veya gemi seçilir. Portre, toplam maliyet, süre, miktar ve ana işlem tek ekranda görünür. Kilitli birimlerin koşulları dokununca açıklanır.

![Kışla](Payitaht-Kisla-Onizleme.png)

![Tersane](Payitaht-Tersane-Onizleme.png)

## Hünkâr Beratı

Hazine ekranında Berat adı, ana ayrıcalık, süre ve Tuğra maliyeti öne çıkar. Diğer ayrıcalıklar isteğe bağlı açılır.

![Berat](Payitaht-Berat-Onizleme.png)

## Medrese · İktisat örneği

Ağaç yatay ve dikey sürüklenir. Tamamlanmış araştırma turkuaz onay, ön koşulu açık araştırma altın çerçeve, kilitli araştırma kilit simgesi taşır. Ayrıntılar seçimle sağdan açılır.

![Ağaç](Medrese-Teknoloji-Agaci.png)

![Seçim](Medrese-Kahve-Ticareti.png)

![Sonuç](Medrese-Acilan-Dallar.png)

## Arşiv

Bu klasör Godot içe aktarımının dışındadır. Betikler yalnızca prototip kaynağıdır. Altı ekranın kontrolleri görseldir. Medrese prototipi İktisat dalını kullanır. Deneme için 0.18.0 projesinin ayrı bir kopyasının köküne dört gd dosyasını kopyalayın. Godot 4.5.1 ile grafik ortamında çalıştırın. Ekran çıktıları /tmp altına yazılır.

```sh
mkdir -p /tmp/vid21
godot --resolution 1600x720 -s res://ekranlar.gd -- iznik
godot --resolution 1600x720 -s res://medrese.gd -- iznik
```

Arşivdeki kaynak ve görüntüleri doğrulamak için bu klasörde `sha256sum -c SHA256SUMS` çalıştırın.
