# Ekonomi ve gelişim (0.15.0)

Hedef: Ikariam'daki gibi **ilk saatler hızlı, orta oyun saatler, geç oyun günler** süren bir
ilerleyiş. Sayılar bizimdir; Ikariam'ın tablolarından alınmadı.

## Süreler

`süre = base_seconds × time_growth^(seviye − 1)`

| Bina türü | Büyüme | Örnek |
| --- | --- | --- |
| 30 seviyeli (Divan, Ambar) | 1,34 | Divan: Sv.10 ≈ 14 dk, Sv.20 ≈ 4,3 sa, Sv.30 ≈ 3,3 gün |
| 25 seviyeli (tasarruf binaları) | 1,36 | Neccarhane Sv.25 ≈ 1,3 gün |
| 20 seviyeli (diğerleri) | 1,38 | Saray: Sv.10 ≈ 18 dk, Sv.15 ≈ 1,5 sa, Sv.20 ≈ 7,5 sa |
| Korsan Kalesi | 1,30 | değişmedi |

İlk 3–4 seviye hâlâ birkaç dakikadır; Vezir'in öğretici görevleri yavaşlamaz.
Uzun süreler Berat'ın 2. ustası ve Tuğra ile hızlandırmayı anlamlı kılar
(15 dakika = 1 Tuğra, 5 dakikanın altı Paşa rütbesinde bedava).

## Maliyet

- Kereste her binada 1. seviyeden ister.
- Mermer artık 6. değil **4. seviyeden** istenir (Ikariam'daki gibi mermer erken
  önem kazanır; mermersiz adalardaki sancaklar ticarete ya da başkente muhtaç kalır).
- Korsan Kalesi'nin 30. seviyesi depo sınırını aşıyordu; artışı 1,26'ya indi.

## Nüfus ve memnuniyet

Divan'ın nüfus sınırı artık eğriyle büyür: `60 + 30 × (seviye − 1)^1,35`
→ Sv.10: 643, Sv.20: 1.657, Sv.30: 2.887.

Memnuniyet her vatandaş için 1 düşer. Bu yüzden büyük şehirde nüfus sınırına
yalnız Kahvehane, Hamam, Cami, kahve ikramı, Saray ve kültür anlaşmalarıyla
ulaşılır — Ikariam'daki "şarap + meyhane" dengesinin karşılığı.
Vergi yalnız boştaki vatandaştan alınır; işçi ve âlim vergi vermez.

## Maaş, fazla işçi, yükleme (0.31.0)

- Âlimler vergi vermez, saatte 3 akçe maaş alır (`scholar_pay_hour`).
- Tımar Defteri araştırılınca ocaklara sınırın %50 fazlası kadar işçi verilebilir;
  sınırı aşanlar %25 verimle çalışır (`overtime_yield`).
- Mal taşınırken önce yükleme yapılır: İskele yoksa dakikada 100 mal, varsa İskele'nin yükleme gücü kadar.
- Hazine 4 saat boş kalır ve gelir eksideyse, her 2 saatte bir en pahalı birliğin
  onda biri firar eder; Serasker haber verir (`desertion`).

Bu dört kural şimdilik yalnız oyunda çalışır; `server/src/rules.ts` içinde yoktur.

## Depo

Ambar: `1.500 + 1.500 × (seviye − 1)^1,4` (+ taban 1.500, + Antrepo).
En pahalı bina bedeli (Divan 30, ≈ 220 B kereste) azami depoya sığar.

## Araştırma

1.000 ilmin üstündeki araştırmalar 1,6 kat pahalılaştı
(en pahalısı 21.800 ilim). Sıralama değişmedi.

Sunucu kuralları (`server/src/rules.ts`) aynı eğriyi kullanır.
