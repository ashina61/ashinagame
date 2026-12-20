# Payitaht · Doğal sahil / v1

![Kilitli referans](coast.png)

[Makine tarafından okunabilir yerleşim](coast.json) · [Godot koordinatları](coast_layout.gd)

Referans 1672 × 941 piksel. Sol üst (0,0), sağa +X, aşağı +Y. Dış ölçüler resimdeki taş kenarların yaklaşık zarfıdır (birkaç piksel belirsizlik). C3 dolu olduğu için merkezi bina tabanından tahmin edildi. A–E yukarıdan aşağıya, her sıra soldan sağa. L sahil, P korsan. Kimlikler görsel referans içindir, kayıt dosyasındaki slot numaraları değildir.

Tüm binalarda ve gelişim kademelerinde ortak taban **156 × 70 px**. Merkezden sağ/sol 78, üst/alt 35 px. Görsel üretiminde 4× çözünürlükte 624 × 280 px taban kullan. Gölge, iskele ve çatı taban ölçüsüne dahil edilmez. Görselin ankrajı tabanın merkezi. Seviye artınca tabanı büyütme. Sahil iskelesini ön köşeden denize uzat. Divanhane çizime gömülü, ayrı bina konmadan önce arka planın çalışma kopyasından çıkarılmalı. Sur ayrıca hendek üzerinde kurulacak. 21 kara konumu var, 22. kara konumu eklemek çizim revizyonu gerektirir.

Godot sütunu 1966 × 1106 merkezli harita varsayımıyla hesaplandı. Arka plan ve katmanlara aynı dönüşümü uygula. PNG'yi kesme. Yeni koordinatlar henüz çalışan şehir sahnesine bağlanmadı.

|Arsa|Merkez X, Y (px)|Yaklaşık dış ölçü|Godot X, Y|
|---|---|---|---|
|A1|540.0, 140.5|178 × 81|-348.048, -387.864|
|A2|757.0, 140.0|182 × 82|-92.891, -388.452|
|A3|972.5, 140.5|183 × 81|160.502, -387.864|
|A4|1186.5, 141.0|183 × 80|412.131, -387.276|
|B1|414.5, 230.5|179 × 83|-495.615, -282.083|
|B2|639.0, 231.0|182 × 82|-231.64, -281.495|
|B3|881.0, 231.0|180 × 82|52.913, -281.495|
|B4|1107.0, 231.0|182 × 82|318.652, -281.495|
|B5|1334.0, 230.5|182 × 83|585.567, -282.083|
|C1|393.5, 342.0|183 × 84|-520.308, -151.032|
|C2|614.0, 342.5|186 × 85|-261.036, -150.444|
|C3|835, 356|Divanhane|-1.176, -134.577|
|C4|1082.0, 343.0|186 × 84|289.256, -149.857|
|C5|1316.0, 343.0|188 × 84|564.402, -149.857|
|D1|427.0, 451.0|188 × 86|-480.917, -22.919|
|D2|687.0, 452.0|188 × 86|-175.2, -21.744|
|D3|979.0, 452.5|188 × 85|168.145, -21.156|
|D4|1214.0, 452.0|188 × 86|444.467, -21.744|
|E1|526.0, 546.5|196 × 89|-364.51, 89.326|
|E2|807.0, 547.5|196 × 89|-34.099, 90.502|
|E3|1099.5, 547.5|195 × 89|309.833, 90.502|
|L1|368.0, 731.0|170 × 82|-550.292, 306.177|
|L2|774.5, 731.5|171 × 83|-72.314, 306.765|
|L3|1182.0, 731.5|170 × 83|406.84, 306.765|
|P1|1488.5, 795.0|185 × 84|767.234, 381.4|
