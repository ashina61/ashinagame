// Sunucu kurallarının testleri: derlenmiş modül, Nakama olmadan bir vm içinde yüklenir.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import vm from "node:vm";

const ctx = vm.createContext({ Date, Math, JSON });
vm.runInContext(readFileSync(new URL("../build/index.js", import.meta.url), "utf8"), ctx);
const { Rules, World, DATA } = vm.runInContext("({ Rules, World, DATA })", ctx);
const T0 = 1_000_000;

function fresh() {
  const e = Rules.newEmpire("Test", "Payitaht", "zeytinli", "spot_06", T0);
  const sites = {};
  Rules.ensureSites(sites, "zeytinli");
  return { e, c: e.cities[0], sites };
}

test("yeni şehir başlangıç kaynakları ve Divan ile açılır", () => {
  const { c } = fresh();
  assert.equal(c.resources.kereste, DATA.economy.start.kereste);
  assert.equal(c.resources.akce, DATA.economy.start.akce);
  assert.equal(c.population, 40);
  assert.deepEqual({ ...c.plots.slot_01 }, { building: "divan", level: 1 });
});

test("bedel 5'in katına yuvarlanır, mermer 6. seviyeden başlar", () => {
  const cost1 = Rules.buildCost("divan", 2);
  assert.equal(cost1.kereste % 5, 0);
  assert.equal(cost1.mermer, 0);
  assert.ok(Rules.buildCost("divan", 6).mermer > 0);
});

test("inşaat kaynak düşer, süre dolunca seviye artar", () => {
  const { e, c } = fresh();
  const before = c.resources.kereste;
  const cost = Rules.buildCost("divan", 2);
  assert.equal(Rules.startUpgrade(e, c, "slot_01", "", T0), "ok");
  assert.equal(c.resources.kereste, before - cost.kereste);
  assert.equal(Rules.startUpgrade(e, c, "slot_02", "medrese", T0), "busy");
  const secs = Rules.buildTime(e, "divan", 2);
  const done = Rules.advance(e, T0 + secs + 1);
  assert.equal(done.length, 1);
  assert.equal(c.plots.slot_01.level, 2);
  assert.equal(c.queue.length, 0);
});

test("iptal bedelin tamamını geri verir", () => {
  const { e, c } = fresh();
  const before = { ...c.resources };
  Rules.startUpgrade(e, c, "slot_01", "", T0);
  assert.ok(Rules.cancelJob(c, "slot_01"));
  assert.deepEqual({ ...c.resources }, before);
});

test("yanlış arsa ve aynı binadan iki tane reddedilir", () => {
  const { e, c } = fresh();
  const coast = DATA.layout.plots.find((p) => p.kind === "coast").id;
  assert.equal(Rules.checkUpgrade(e, c, coast, "medrese"), "wrong_plot");
  assert.equal(Rules.checkUpgrade(e, c, "slot_02", "divan"), "already_built");
  assert.equal(Rules.checkUpgrade(e, c, "yok", "divan"), "unknown_plot");
});

test("kaynaklar zamanla üretilir ve depo sınırını aşmaz", () => {
  const { e, c, sites } = fresh();
  const rate = Rules.ratePerHour(e, c, "kereste");
  assert.equal(rate, 20 * DATA.economy.per_worker_hour.kereste);
  Rules.advance(e, T0 + 3600);
  assert.ok(Math.abs(c.resources.kereste - (DATA.economy.start.kereste + rate)) < 1e-6);
  Rules.advance(e, T0 + 3600 * 1000);
  assert.ok(c.resources.kereste <= Rules.storageCap(e, c) + 1e-6);
  assert.ok(c.resources.akce > DATA.economy.start.akce, "vergi gelir");
});

test("işçi sayısı ocak sınırına ve boş nüfusa bağlıdır", () => {
  const { c, sites } = fresh();
  assert.equal(Rules.setWorkers(c, sites, "kereste", 9999), "ok");
  assert.equal(c.workers.kereste, Math.min(40, Rules.siteWorkerCap(sites, "zeytinli", "kereste")));
  assert.equal(Rules.setWorkers(c, sites, "kereste", NaN), "bad_count");
  assert.equal(Rules.setWorkers(c, sites, "kereste", -5), "ok");
  assert.equal(c.workers.kereste, 0);
});

test("bağış ocak seviyesini yükseltir ve fazlası devreder", () => {
  const { c, sites } = fresh();
  c.resources.kereste = 1000;
  const need = Rules.siteNextNeed(sites, "zeytinli", "kereste");
  const given = Rules.donate(c, sites, "kereste", need + 50);
  assert.equal(given, need + 50);
  assert.equal(sites.zeytinli.kereste.level, 2);
  assert.equal(sites.zeytinli.kereste.progress, 50);
});

test("araştırma ilim harcar ve sırayı korur", () => {
  const { e } = fresh();
  const first = DATA.research.research.find((r) => !r.requires && !r.locked);
  const second = DATA.research.research.find((r) => r.requires && r.requires.includes(first.id) && !r.locked);
  assert.equal(Rules.doResearch(e, first.id), "not_enough");
  e.ilim = 1e6;
  if (second) assert.equal(Rules.doResearch(e, second.id), "needs_previous");
  assert.equal(Rules.doResearch(e, first.id), "ok");
  assert.equal(Rules.doResearch(e, first.id), "done");
  assert.equal(e.ilim, 1e6 - first.cost);
});

test("yer seçimi valilerin yuvalarını atlar", () => {
  const occ = World.emptyOccupancy();
  const pick = World.pickSpot(occ);
  assert.ok(pick);
  assert.ok(!occ.islands[pick.island][pick.spot]);
});

test("nüfus konut sınırını aşmaz", () => {
  const { e, c } = fresh();
  Rules.advance(e, T0 + 3600 * 500);
  assert.ok(c.population <= Rules.housingCap(c) + 1e-6);
});
