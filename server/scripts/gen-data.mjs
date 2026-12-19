// ../data/*.json dosyalarını sunucu modülüne gömer. İstemci ve sunucu aynı
// tabloları okur; denge değişikliği tek yerden yapılır.
import { readFileSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";

const root = join(dirname(fileURLToPath(import.meta.url)), "..", "..", "data");
const files = { buildings: "buildings", layout: "city_layout", economy: "economy", world: "world", research: "research", units: "units" };
const data = {};
for (const [key, file] of Object.entries(files)) {
  data[key] = JSON.parse(readFileSync(join(root, file + ".json"), "utf8"));
}
const out = "// Otomatik üretildi: npm run gen. Elle düzenlemeyin.\n" +
  "var DATA: any = " + JSON.stringify(data) + ";\n";
writeFileSync(join(dirname(fileURLToPath(import.meta.url)), "..", "src", "data.gen.ts"), out);
