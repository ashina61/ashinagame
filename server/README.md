# Payitaht sunucusu

Çok oyunculu dünya [Nakama](https://heroiclabs.com/nakama/) üzerinde çalışır
(açık kaynak oyun sunucusu: hesaplar, depolama, sohbet, gruplar/ittifaklar,
sıralamalar). Oyun kuralları `src/rules.ts` içinde, TypeScript ile yazılır ve
sunucuda çalışır; telefon yalnızca gösterir. Böylece hile yapılamaz.

| Dosya | Ne yapar |
| --- | --- |
| `src/rules.ts` | Ekonomi, inşaat, nüfus, işçi, bağış, araştırma kuralları (saf fonksiyonlar) |
| `src/world.ts` | Ortak dünya: hangi yuva kimin, yeni oyuncuya yer seçimi |
| `src/main.ts` | Nakama RPC'leri, eşzamanlı yazma çakışmasında yeniden deneme |
| `scripts/gen-data.mjs` | `../data/*.json` tablolarını modüle gömer (istemciyle aynı denge) |
| `test/` | Node testleri (`npm test`) |

## Çalıştırma

```sh
npm install
npm test            # derler ve testleri çalıştırır
docker compose up   # yerel Nakama + PostgreSQL
```

## RPC'ler

Her yanıt `{ "result": <sonuç kodu>, "state": <oyuncunun güncel durumu> }` biçimindedir.

| RPC | Girdi |
| --- | --- |
| `payitaht_join` | `{ "city": "Şehir adı" }` — ilk girişte dünyada yer açar |
| `payitaht_state` | — |
| `payitaht_build` | `{ "city": 0, "plot": "slot_02", "building": "medrese" }` |
| `payitaht_cancel` | `{ "city": 0, "plot": "slot_02" }` |
| `payitaht_workers` | `{ "city": 0, "resource": "kereste", "count": 30 }` |
| `payitaht_donate` | `{ "city": 0, "resource": "kereste", "amount": 500 }` |
| `payitaht_research` | `{ "research": "olcu_tarti" }` |
