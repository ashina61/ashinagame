// Payitaht oyun kuralları: sunucunun tek doğruluk kaynağı.
// scripts/core/game_state.gd ile aynı formüller; istemci yalnızca gösterir.
// Saf fonksiyonlar: Nakama'ya bağımlı değil, Node testlerinde de çalışır.

namespace Rules {
  export const SAVE_VERSION = 1;
  export const QUEUE_SLOTS = 1;
  const MAX_STEP = 300;

  export interface Plot { building: string; level: number; }
  export interface Job { plot: string; building: string; target_level: number; start: number; finish: number; cost: { [res: string]: number }; }
  export interface City {
    id: string; name: string; island: string; spot: string;
    plots: { [id: string]: Plot };
    queue: Job[];
    resources: { [res: string]: number };
    population: number;
    workers: { [res: string]: number };
    units: { [id: string]: number };
  }
  export interface Empire {
    version: number;
    name: string;
    created_at: number;
    last_tick: number;
    ilim: number;
    researched: string[];
    treaties: string[];
    next_id: number;
    cities: City[];
  }
  export interface Site { level: number; progress: number; }
  /** Ortak ada ocakları: ada -> kaynak -> seviye. Bütün oyuncular paylaşır. */
  export type Sites = { [island: string]: { [res: string]: Site } };

  // --- Tablolar -------------------------------------------------------------

  export function econ(key: string, fallback?: any): any {
    var v = DATA.economy[key];
    return v === undefined ? fallback : v;
  }
  export function building(id: string): any { return DATA.buildings.buildings[id] || null; }
  export function plotDef(id: string): any {
    var plots = DATA.layout.plots;
    for (var i = 0; i < plots.length; i++) if (plots[i].id === id) return plots[i];
    return null;
  }
  export function island(id: string): any {
    var list = DATA.world.islands;
    for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i];
    return null;
  }
  export function researchDef(id: string): any {
    var list = DATA.research.research;
    for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i];
    return null;
  }
  export function islandResources(islandId: string): string[] {
    var isl = island(islandId);
    return isl ? ["kereste", isl.resource || "mermer"] : [];
  }

  /** Bir seviyeye çıkmanın bedeli; 5'in katına yukarı yuvarlanır. */
  export function buildCost(buildingId: string, target: number): { [res: string]: number } {
    var def = building(buildingId), cost: { [res: string]: number } = {};
    if (!def) return cost;
    for (var res in def.cost) {
      var rule = def.cost[res], from = rule.from_level || 1, amount = 0;
      if (target >= from) amount = Math.ceil(rule.base * Math.pow(rule.growth, target - from) / 5) * 5;
      cost[res] = amount;
    }
    return cost;
  }

  export function buildSecondsBase(buildingId: string, target: number): number {
    var def = building(buildingId);
    if (!def || target < 1) return 0;
    var base = def.base_seconds !== undefined ? def.base_seconds : 30;
    var growth = def.time_growth !== undefined ? def.time_growth : 1.3;
    return Math.max(1, Math.round(base * Math.pow(growth, target - 1)));
  }

  /** Bina etkisi: taban + seviye başı artış (üçüncü sayı varsa artış eğrisi); yapılmamışsa 0. */
  export function effect(buildingId: string, key: string, level: number): number {
    var def = building(buildingId);
    var rule = def && def.effects ? def.effects[key] : null;
    if (!rule || level < 1) return 0;
    var curve = rule.length > 2 ? rule[2] : 1;
    return Math.round(rule[0] + rule[1] * Math.pow(level - 1, curve));
  }

  // --- Yeni oyun ------------------------------------------------------------

  export function makeCity(e: Empire, name: string, islandId: string, spot: string): City {
    var c: City = { id: "city_" + e.next_id, name: name, island: islandId, spot: spot, plots: {}, queue: [], resources: {}, population: 0, workers: {}, units: {} };
    e.next_id++;
    var plots = DATA.layout.plots;
    for (var i = 0; i < plots.length; i++) {
      var start = plots[i].start || {};
      c.plots[plots[i].id] = { building: start.building || "", level: start.level || 0 };
    }
    var resList: string[] = econ("resources", []);
    for (var j = 0; j < resList.length; j++) c.resources[resList[j]] = 0;
    var own = islandResources(islandId);
    for (var k = 0; k < own.length; k++) c.workers[own[k]] = 0;
    c.workers["ilim"] = 0;
    return c;
  }

  export function newEmpire(name: string, cityName: string, islandId: string, spot: string, now: number): Empire {
    var e: Empire = { version: SAVE_VERSION, name: name, created_at: now, last_tick: now, ilim: 0, researched: [], treaties: [], next_id: 1, cities: [] };
    var c = makeCity(e, cityName, islandId, spot);
    var start = econ("start", {});
    for (var res in c.resources) c.resources[res] = start[res] || 0;
    c.population = start.nufus || 0;
    var sw = start.workers || {};
    for (var w in c.workers) c.workers[w] = sw[w] || 0;
    e.cities.push(c);
    return e;
  }

  export function newSite(): Site { return { level: 1, progress: 0 }; }

  export function ensureSites(sites: Sites, islandId: string): void {
    if (sites[islandId]) return;
    sites[islandId] = {};
    var own = islandResources(islandId);
    for (var i = 0; i < own.length; i++) sites[islandId][own[i]] = newSite();
  }

  // --- Şehir hesapları ------------------------------------------------------

  export function buildingLevel(c: City, buildingId: string): number {
    for (var id in c.plots) if (c.plots[id].building === buildingId) return c.plots[id].level;
    return 0;
  }
  export function isCapital(e: Empire, c: City): boolean { return e.cities[0] === c; }

  export function bonus(e: Empire, key: string): number {
    var total = 0;
    for (var i = 0; i < e.researched.length; i++) {
      var def = researchDef(e.researched[i]);
      if (def && def.effects && def.effects[key]) total += def.effects[key];
    }
    return total;
  }

  export function storageCap(e: Empire, c: City): number {
    var cap = econ("base_storage", 1500) + effect("ambar", "storage", buildingLevel(c, "ambar"));
    return cap * (1 + bonus(e, "storage_pct") / 100);
  }
  export function housingCap(c: City): number {
    return econ("base_housing", 0) + effect("divan", "housing", buildingLevel(c, "divan"));
  }
  export function happiness(e: Empire, c: City): number {
    var total = econ("base_happiness", 150) + bonus(e, "happiness");
    total += e.treaties.length * ((econ("diplomacy", {}) as any).treaty_happiness || 12);
    total += effect("kahvehane", "happiness", buildingLevel(c, "kahvehane"));
    total += effect("hamam", "happiness", buildingLevel(c, "hamam"));
    if (isCapital(e, c)) total += effect("palace", "happiness", buildingLevel(c, "palace"));
    return total - c.population * econ("happiness_per_citizen", 1);
  }
  export function growthPerHour(e: Empire, c: City): number {
    var g = happiness(e, c) * econ("growth_per_happiness_hour", 0.1);
    if (g > 0 && c.population >= housingCap(c)) return 0;
    return g;
  }
  export function totalWorkers(c: City): number {
    var t = 0;
    for (var r in c.workers) t += c.workers[r];
    return t;
  }
  export function citizens(c: City): number { return Math.max(0, Math.floor(c.population) - totalWorkers(c)); }

  export function siteTable(res: string): any[] {
    var tables = econ("site_levels", {});
    return tables[res] || tables["special"] || [];
  }
  export function siteLevel(sites: Sites, islandId: string, res: string): number {
    var s = sites[islandId] && sites[islandId][res];
    return s ? s.level : 1;
  }
  export function siteWorkerCap(sites: Sites, islandId: string, res: string): number {
    var t = siteTable(res);
    if (!t.length) return 0;
    var lvl = Math.min(Math.max(siteLevel(sites, islandId, res), 1), t.length);
    return t[lvl - 1].workers;
  }
  export function siteNextNeed(sites: Sites, islandId: string, res: string): number {
    var t = siteTable(res), lvl = siteLevel(sites, islandId, res);
    return lvl >= t.length ? 0 : t[lvl].donation;
  }

  export function maxWorkers(c: City, sites: Sites, res: string): number {
    var free = Math.floor(c.population) - totalWorkers(c) + (c.workers[res] || 0);
    var cap = res === "ilim" ? effect("medrese", "scholars", buildingLevel(c, "medrese")) : siteWorkerCap(sites, c.island, res);
    return Math.max(0, Math.min(cap, free));
  }

  export function upkeep(c: City): number {
    var total = 0;
    for (var id in c.units) {
      var def = DATA.units.units[id];
      total += c.units[id] * (def ? def.upkeep || 0 : 0);
    }
    return total;
  }

  export function ratePerHour(e: Empire, c: City, res: string): number {
    if (res === "akce") return citizens(c) * econ("tax_per_citizen_hour", 3) * (1 + bonus(e, "tax_pct") / 100) - upkeep(c);
    if (res === "ilim") return (c.workers["ilim"] || 0) * econ("science_per_scholar_hour", 2) * (1 + bonus(e, "science_pct") / 100);
    if (islandResources(c.island).indexOf(res) < 0) return 0;
    var per = econ("per_worker_hour", {});
    var pct = res === "kereste" ? bonus(e, "wood_pct") : res === "mermer" ? bonus(e, "marble_pct") : 0;
    return (c.workers[res] || 0) * (per[res] || 0) * (1 + pct / 100);
  }

  export function buildTime(e: Empire, buildingId: string, target: number): number {
    return Math.max(1, Math.round(buildSecondsBase(buildingId, target) * (1 + bonus(e, "build_time_pct") / 100)));
  }

  // --- Zaman ----------------------------------------------------------------

  function simulateCity(e: Empire, c: City, hours: number): void {
    var cap = storageCap(e, c);
    for (var res in c.resources) {
      var value = c.resources[res] + ratePerHour(e, c, res) * hours;
      c.resources[res] = res === "akce" ? Math.max(value, 0) : Math.min(value, Math.max(cap, c.resources[res]));
    }
    e.ilim += ratePerHour(e, c, "ilim") * hours;
    var grown = c.population + growthPerHour(e, c) * hours;
    c.population = Math.min(Math.max(grown, 0), Math.max(housingCap(c), c.population));
    var excess = totalWorkers(c) - Math.floor(c.population);
    var order = ["ilim"].concat(islandResources(c.island));
    for (var i = 0; i < order.length && excess > 0; i++) {
      var cut = Math.min(excess, c.workers[order[i]] || 0);
      c.workers[order[i]] = (c.workers[order[i]] || 0) - cut;
      excess -= cut;
    }
  }

  function nextEventAfter(e: Empire, t: number): number {
    var next = Infinity;
    for (var i = 0; i < e.cities.length; i++) {
      var q = e.cities[i].queue;
      for (var j = 0; j < q.length; j++) next = Math.min(next, Math.max(q[j].finish, t));
    }
    return next;
  }

  /** Bitmiş inşaatları uygular ve döndürür. */
  function finishJobs(e: Empire, t: number): Job[] {
    var done: Job[] = [];
    for (var i = 0; i < e.cities.length; i++) {
      var c = e.cities[i], keep: Job[] = [];
      for (var j = 0; j < c.queue.length; j++) {
        var job = c.queue[j];
        if (job.finish <= t) {
          c.plots[job.plot] = { building: job.building, level: job.target_level };
          done.push(job);
        } else keep.push(job);
      }
      c.queue = keep;
    }
    return done;
  }

  /**
   * Durumu `now` anına getirir. Her biten inşaatta durur, böylece yeni seviyenin
   * etkisi tam bittiği andan itibaren sayılır. Biten işleri döndürür.
   */
  export function advance(e: Empire, now: number): Job[] {
    var done: Job[] = [];
    if (now <= e.last_tick) return finishJobs(e, e.last_tick);
    while (e.last_tick < now) {
      var segEnd = Math.min(now, nextEventAfter(e, e.last_tick));
      while (e.last_tick < segEnd) {
        var step = Math.min(MAX_STEP, segEnd - e.last_tick);
        for (var i = 0; i < e.cities.length; i++) simulateCity(e, e.cities[i], step / 3600);
        e.last_tick += step;
      }
      done = done.concat(finishJobs(e, e.last_tick));
    }
    return done;
  }

  // --- İnşaat ---------------------------------------------------------------

  export var R = { OK: "ok", BUSY: "busy", MAX_LEVEL: "max_level", UNKNOWN_PLOT: "unknown_plot", LOCKED: "locked", NO_BUILDING: "no_building", WRONG_PLOT: "wrong_plot", ALREADY_BUILT: "already_built", NOT_ENOUGH: "not_enough", UNKNOWN_CITY: "unknown_city", BAD_COUNT: "bad_count" };

  function builtOrQueued(c: City, buildingId: string): boolean {
    for (var id in c.plots) if (c.plots[id].building === buildingId) return true;
    for (var i = 0; i < c.queue.length; i++) if (c.queue[i].building === buildingId) return true;
    return false;
  }

  export function canAfford(c: City, cost: { [res: string]: number }): boolean {
    for (var res in cost) if (Math.floor(c.resources[res] || 0) < cost[res]) return false;
    return true;
  }

  export function checkUpgrade(e: Empire, c: City, plotId: string, buildingId: string): string {
    if (!c.plots[plotId]) return R.UNKNOWN_PLOT;
    var cur = c.plots[plotId].building, target = cur || buildingId;
    var def = building(target);
    if (!def) return R.NO_BUILDING;
    if (!cur) {
      var study = plotDef(plotId).research;   // a plot that a study opens
      if (study && e.researched.indexOf(study) < 0) return R.LOCKED;
      if ((def.plot || "land") !== (plotDef(plotId).kind || "land")) return R.WRONG_PLOT;
      if (econ("one_per_city", true) && builtOrQueued(c, target)) return R.ALREADY_BUILT;
      if (def.requires && e.researched.indexOf(def.requires) < 0) return R.NO_BUILDING;
    }
    for (var i = 0; i < c.queue.length; i++) if (c.queue[i].plot === plotId) return R.BUSY;
    if (c.plots[plotId].level >= (def.max_level || 1)) return R.MAX_LEVEL;
    if (c.queue.length >= QUEUE_SLOTS) return R.BUSY;
    if (!canAfford(c, buildCost(target, c.plots[plotId].level + 1))) return R.NOT_ENOUGH;
    return R.OK;
  }

  export function startUpgrade(e: Empire, c: City, plotId: string, buildingId: string, now: number): string {
    var result = checkUpgrade(e, c, plotId, buildingId);
    if (result !== R.OK) return result;
    var target = c.plots[plotId].building || buildingId;
    var level = c.plots[plotId].level + 1;
    var cost = buildCost(target, level);
    for (var res in cost) c.resources[res] -= cost[res];
    c.queue.push({ plot: plotId, building: target, target_level: level, start: now, finish: now + buildTime(e, target, level), cost: cost });
    return R.OK;
  }

  export function cancelJob(c: City, plotId: string): boolean {
    for (var i = 0; i < c.queue.length; i++) {
      if (c.queue[i].plot !== plotId) continue;
      var job = c.queue.splice(i, 1)[0];
      for (var res in job.cost) c.resources[res] = (c.resources[res] || 0) + job.cost[res];
      return true;
    }
    return false;
  }

  export function setWorkers(c: City, sites: Sites, res: string, count: number): string {
    if (c.workers[res] === undefined) return R.UNKNOWN_PLOT;
    if (typeof count !== "number" || count !== count) return R.BAD_COUNT;
    c.workers[res] = Math.max(0, Math.min(Math.floor(count), maxWorkers(c, sites, res)));
    return R.OK;
  }

  // --- Ada ocakları ve araştırma -------------------------------------------

  /** Kereste bağışı; verilen miktarı döndürür. Ocak seviyesi tüm adada artar. */
  export function donate(c: City, sites: Sites, res: string, wanted: number): number {
    ensureSites(sites, c.island);
    var site = sites[c.island][res];
    if (!site || siteNextNeed(sites, c.island, res) === 0) return 0;
    var given = Math.min(Math.floor(wanted), Math.floor(c.resources["kereste"] || 0));
    if (!(given > 0)) return 0;
    c.resources["kereste"] -= given;
    site.progress += given;
    var need = siteNextNeed(sites, c.island, res);
    while (need > 0 && site.progress >= need) {
      site.progress -= need;
      site.level++;
      need = siteNextNeed(sites, c.island, res);
    }
    if (need === 0) site.progress = 0;
    return given;
  }

  export function checkResearch(e: Empire, id: string): string {
    var def = researchDef(id);
    if (!def) return "unknown";
    if (e.researched.indexOf(id) >= 0) return "done";
    var req: string[] = def.requires || [];
    for (var i = 0; i < req.length; i++) if (e.researched.indexOf(req[i]) < 0) return "needs_previous";
    if (def.locked) return "locked";
    if (e.ilim < def.cost) return R.NOT_ENOUGH;
    return R.OK;
  }

  export function doResearch(e: Empire, id: string): string {
    var r = checkResearch(e, id);
    if (r !== R.OK) return r;
    e.ilim -= researchDef(id).cost;
    e.researched.push(id);
    return R.OK;
  }

  /** İstemciye gönderilen özet: durum + hesaplanmış oranlar. */
  export function view(e: Empire, sites: Sites, now: number): any {
    var cities: any[] = [];
    for (var i = 0; i < e.cities.length; i++) {
      var c = e.cities[i], rates: { [res: string]: number } = {};
      for (var res in c.resources) rates[res] = ratePerHour(e, c, res);
      rates["ilim"] = ratePerHour(e, c, "ilim");
      cities.push({
        city: c, rates: rates, storage: storageCap(e, c), housing: housingCap(c),
        happiness: happiness(e, c), growth: growthPerHour(e, c), sites: sites[c.island] || {},
      });
    }
    return { now: now, empire: e, cities: cities };
  }
}
