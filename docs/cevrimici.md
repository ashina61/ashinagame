# Çevrimiçi oyun (Supabase)

Oyun yerelde çalışmaya devam eder; `Online` autoload'u (`scripts/net/online.gd`) durumu
Supabase'e aynalar. `data/online.json` içinde adres yoksa oyun tamamen çevrimdışıdır.

## Kurulum

1. supabase.com'da bir proje aç (bölge: Frankfurt).
2. Authentication → Sign In / Providers → **Allow anonymous sign-ins** açık olsun.
   Oyuncu e-postasız başlar; hesap bağlama ileride eklenecek.
3. `supabase/migrations/` içindeki dosyaları **numara sırasıyla, hepsini** çalıştır, sonra `supabase/seed_world.sql`
   (dünya değişirse `python3 tools/make_world_seed.py` ile yeniden üret). Her dosya bir kez çalışır.
   `0028_gates.sql` kapıları kurar: Supabase'in yeni projeleri tabloları oyuna kendiliğinden açmaz, eskileri hepsini
   açar; bu dosya önce her şeyi kapatır, sonra yalnız oyunun kullandıklarını açar. Sonradan eklenen her fonksiyon ve
   tablo kendi `grant` satırını taşımalı (`tests/sql/gates_test.sql` yoklar).
4. Project Settings → API Keys'ten **Project URL** ve **publishable** (eski adıyla anon public) anahtarını `data/online.json`
   dosyasına yaz. Bu anahtar herkese açık olacak şekilde tasarlanmıştır; güvenliği satır
   düzeyi kuralları (RLS) sağlar. **service_role / secret anahtarı asla depoya ya da oyuna girmez.**

Şu anki proje: `payitaht`, ref `rtbabwowmfvejtqcmwsi`, Frankfurt; 0001–0029 ve dünya yüklü. Yeni bir değişiklik yeni
numaralı bir dosyadır: önce `tests/sql`, sonra canlıya, ardından canlı deneme.

- `data/online.json` yalnız paketlenmiş oyunda okunur; testler ve düzenleyici gerçek oyuncuların dünyasına girmez.
  Kaynaktan bağlanmak için aynı içerik `user://online_config.json` dosyasına yazılır.
- Canlı deneme: `godot --headless --path . -s tools/canli_deneme.gd` iki uydurma oyuncuyla girer, haritayı, adları,
  kaydı, ittifakı ve o an açık olan sosyal özellikleri dener, sonunda iki hesabı da siler.
- Godot JSON'daki her sayıyı kesirli okur (`1.0`); sunucu kimlik olarak bunu geri çevirir. `online.gd whole()` gelen ve
  giden tam sayıları düzeltir. Sahte sunucular da bu yüzden gerçek JSON'dan geçer.
- Bir özelliği açmak: `update public.features set enabled = true where id = 'mail';` yeni sürüm gerekmez.

## Ne yapıyor

- Anonim giriş; yenileme belirteci `user://payitaht_online.json` içinde.
- `join_world`: oyuncuya boş bir yer verir; yeni oyuncular aynı adada buluşsun diye en kalabalık
  ve hâlâ yeri olan ada seçilir. Başkent bu yere taşınır (`GameState.relocate_capital`).
- Kayıt her dakika ve uygulama arka plana geçince `saves` tablosuna yüklenir. Yeni telefonda
  aynı hesapla açılınca buluttaki oyun yüklenir (`game_id` ile aynı oyun mu anlaşılır).
- Buluttaki kayıt okunamadıysa (hata, kopan bağlantı, tanınmayan içerik) hiçbir şey yüklenmez; oyun 20 saniyeden
  başlayıp en çok 5 dakikada bir kendiliğinden yeniden dener. Her yükleme kayda bir `mark` yazar: buluttaki işaret bu
  telefonunki değilse başka telefonda oynanmıştır, daha çok ilerlemiş oyun sürer, öbürü telefonda `.eski` olarak kalır.
- Oyuncunun seçtiği ad `set_player_name` ile gider. Aynı görünen ad başkasındaysa sunucudaki eski ad kalır, oyuncuya bir
  kez mektup gelir. On dakikada bir ad değişir; Muhtesip'in aldığı ad geri verilmez.
- Oyuncu başına en çok altı şehir (başkent ve beş sancak); fazlası haritaya yazılmaz.
- Şehirlerin adı ve Divan seviyesi `report_cities` ile haritaya yazılır; ada görünümü diğer
  oyuncuların şehirlerini 30 saniyede bir çeker ve yeşil bayrakla gösterir.
- Sancak kurmadan önce yer `claim_spot` ile sunucuda ayrılır; başkası aldıysa sefer çıkmaz.
- `keep_cities`: oyun her bağlanışta ve kayıtta şehirlerinin listesini yollar. Terk edilen sancağın yeri boşalır,
  bağlantı yokken kurulanın yeri (hâlâ boşsa) alınır, taşınan başkent işaretlenir. Kuşatılan ya da üstüne sefer
  gelen şehir listeden düşse de silinmez.

## İttifaklar

`Alliance` autoload'u (`scripts/net/alliance.gd`) iki dünyada aynı çağrılarla çalışır:

- **Çevrimdışı:** adaların valilerinden oluşan 5 örnek ittifak (her oyunda farklı dağılır,
  ekranda "örnek" yazar). Açık ittifaka katılınır, kapalısına başvurulur (90 sn sonra
  mektupla cevap gelir), kendi ittifakını kurunca valiler başvurur, sohbette cevap verirler.
  Durum `GameState.alliance` içinde kayıtla birlikte saklanır.
- **Çevrimiçi:** aynı işler `alliance_*` SQL fonksiyonlarıyla yapılır; rütbeleri sunucu denetler.

Kurallar: ittifak işleri Kervansaray'dan yürür (en az 1. seviye). En fazla 50 üye, oyuncu başına
tek ittifak, aynı anda en fazla 3 başvuru. Rütbeler:

| Rütbe | Yetki |
| --- | --- |
| Lider | Her şey: vekil atar, liderliği devreder, ittifakı dağıtır |
| Vekil | Başvuruları kabul/ret, üye çıkarır, duyuru, tanıtım, kapı (açık/başvuruyla) |
| Üye | Sohbet, ayrılma |

Lider, başka üye varken ayrılamaz: önce liderliği devreder. Sohbeti yalnız üyeler, başvuruları
yalnız başvuran ve vekiller görür (RLS). Sohbet iki saniyede bir mesajla sınırlı, son 200 satır tutulur.

## Güvenlik ve sınırlar

- Her tabloda RLS var: harita herkese açık, kayıt yalnız sahibine. Şehir satırları yalnız
  güvenli fonksiyonlarla değişir.
- Gelecekten gelen ya da geriye giden kayıtlar reddedilir (saat hilesine karşı basit önlem).
- Ekonomi hâlâ telefonda hesaplanıyor; tam hile koruması için hesapların sunucuya taşınması
  gerekir. Oyuncular arası ticaret ve savaş sonraki adımdır.

## Testler

```sh
godot --headless --path . -s tests/online_smoke.gd   # sahte sunucuyla iki oyuncu
# SQL kuralları: her tests/sql/*_test.sql boş bir veritabanında, sırayla supabase_stub.sql, bütün
# migrations, seed_world.sql ve testin kendisi (.github/workflows/android.yml, "sql" işi).
godot --headless --path . -s tests/alliance_smoke.gd # çevrimdışı ittifak ve sayfası
```
