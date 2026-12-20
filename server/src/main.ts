// Nakama giriş noktası. Bütün oyun işlemleri RPC ile sunucuda yapılır;
// istemci süreleri yalnızca gösterir, kaynakları kendisi değiştiremez.

const EMPIRE_COLLECTION = "empire";
const EMPIRE_KEY = "state";
const MAX_RETRIES = 5;

interface Loaded<T> { value: T; version: string; }

function nowSeconds(): number { return Date.now() / 1000; }

function fail(code: string, msg?: string): never {
  throw { message: JSON.stringify({ error: code, message: msg || code }), code: 3 } as any;
}

function parse(payload: string): any {
  if (!payload) return {};
  try { return JSON.parse(payload); } catch (_) { return fail("bad_json"); }
}

function readObj<T>(nk: nkruntime.Nakama, collection: string, key: string, userId: string): Loaded<T> | null {
  var res = nk.storageRead([{ collection: collection, key: key, userId: userId }]);
  if (!res.length) return null;
  return { value: res[0].value as any, version: res[0].version };
}

function writeObj(nk: nkruntime.Nakama, collection: string, key: string, userId: string, value: any, version: string | null, publicRead: boolean): void {
  var w: nkruntime.StorageWriteRequest = {
    collection: collection, key: key, userId: userId, value: value,
    permissionRead: publicRead ? 2 : 1, permissionWrite: 0,
  };
  // "*" = yalnızca yoksa yaz; sürüm = başkası değiştirmediyse yaz.
  w.version = version === null ? "*" : version;
  nk.storageWrite([w]);
}

function sitesKey(island: string): string { return "sites_" + island; }

/** Yeniden denemeli işlem: çakışmada (aynı anda iki istek) baştan okur. */
function withEmpire(ctx: nkruntime.Context, nk: nkruntime.Nakama, logger: nkruntime.Logger, fn: (e: Rules.Empire, sites: Rules.Sites, now: number) => any, touchesSites: boolean): string {
  if (!ctx.userId) fail("unauthenticated");
  for (var attempt = 0; attempt < MAX_RETRIES; attempt++) {
    var loaded = readObj<Rules.Empire>(nk, EMPIRE_COLLECTION, EMPIRE_KEY, ctx.userId);
    if (!loaded) fail("no_empire", "Önce payitaht_join çağrılmalı");
    var e = loaded!.value;
    var sites: Rules.Sites = {};
    var siteVersions: { [island: string]: string | null } = {};
    for (var i = 0; i < e.cities.length; i++) {
      var isl = e.cities[i].island;
      if (siteVersions[isl] !== undefined) continue;
      var s = readObj<Rules.Sites>(nk, World.COLLECTION, sitesKey(isl), World.SYSTEM_USER);
      if (s) { sites[isl] = (s.value as any)[isl]; siteVersions[isl] = s.version; }
      else siteVersions[isl] = null;
      Rules.ensureSites(sites, isl);
    }
    var now = nowSeconds();
    Rules.advance(e, now);
    var result = fn(e, sites, now);
    try {
      var writes: nkruntime.StorageWriteRequest[] = [{
        collection: EMPIRE_COLLECTION, key: EMPIRE_KEY, userId: ctx.userId, value: e as any,
        version: loaded!.version, permissionRead: 1, permissionWrite: 0,
      }];
      if (touchesSites) {
        for (var island in siteVersions) {
          var obj: any = {}; obj[island] = sites[island];
          var v = siteVersions[island];
          writes.push({ collection: World.COLLECTION, key: sitesKey(island), userId: World.SYSTEM_USER, value: obj, version: v === null ? "*" : v!, permissionRead: 2, permissionWrite: 0 });
        }
      }
      nk.storageWrite(writes);
      return JSON.stringify({ result: result, state: Rules.view(e, sites, now) });
    } catch (err) {
      logger.warn("çakışma, yeniden deneniyor: %v", err);
    }
  }
  return fail("conflict", "Sunucu meşgul, tekrar deneyin");
}

function rpcJoin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (!ctx.userId) fail("unauthenticated");
  var input = parse(payload);
  var existing = readObj<Rules.Empire>(nk, EMPIRE_COLLECTION, EMPIRE_KEY, ctx.userId);
  if (!existing) {
    var cityName = String(input.city || "Payitaht").substring(0, 24);
    for (var attempt = 0; attempt < MAX_RETRIES; attempt++) {
      var occLoaded = readObj<World.Occupancy>(nk, World.COLLECTION, "occupancy", World.SYSTEM_USER);
      var occ = occLoaded ? occLoaded.value : World.emptyOccupancy();
      var spot = World.pickSpot(occ);
      if (!spot) fail("world_full", "Dünya dolu");
      occ.islands[spot!.island][spot!.spot] = ctx.userId;
      var e = Rules.newEmpire(ctx.username || "Bey", cityName, spot!.island, spot!.spot, nowSeconds());
      try {
        nk.storageWrite([
          { collection: World.COLLECTION, key: "occupancy", userId: World.SYSTEM_USER, value: occ as any, version: occLoaded ? occLoaded.version : "*", permissionRead: 2, permissionWrite: 0 },
          { collection: EMPIRE_COLLECTION, key: EMPIRE_KEY, userId: ctx.userId, value: e as any, version: "*", permissionRead: 1, permissionWrite: 0 },
        ]);
        logger.info("yeni şehir %s: %s/%s", ctx.userId, spot!.island, spot!.spot);
        break;
      } catch (err) {
        logger.warn("yer kapışması, yeniden: %v", err);
      }
    }
  }
  return withEmpire(ctx, nk, logger, function () { return "ok"; }, false);
}

function cityOf(e: Rules.Empire, input: any): Rules.City {
  var idx = typeof input.city === "number" ? input.city : 0;
  var c = e.cities[idx];
  if (!c) fail(Rules.R.UNKNOWN_CITY);
  return c;
}

function rpcState(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  return withEmpire(ctx, nk, logger, function () { return "ok"; }, false);
}

function rpcBuild(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  var input = parse(payload);
  return withEmpire(ctx, nk, logger, function (e, sites, now) {
    return Rules.startUpgrade(e, cityOf(e, input), String(input.plot || ""), String(input.building || ""), now);
  }, false);
}

function rpcCancel(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  var input = parse(payload);
  return withEmpire(ctx, nk, logger, function (e) {
    return Rules.cancelJob(cityOf(e, input), String(input.plot || "")) ? Rules.R.OK : Rules.R.UNKNOWN_PLOT;
  }, false);
}

function rpcWorkers(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  var input = parse(payload);
  return withEmpire(ctx, nk, logger, function (e, sites) {
    return Rules.setWorkers(cityOf(e, input), sites, String(input.resource || ""), Number(input.count));
  }, false);
}

function rpcDonate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  var input = parse(payload);
  return withEmpire(ctx, nk, logger, function (e, sites) {
    return Rules.donate(cityOf(e, input), sites, String(input.resource || ""), Number(input.amount));
  }, true);
}

function rpcResearch(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  var input = parse(payload);
  return withEmpire(ctx, nk, logger, function (e) {
    return Rules.doResearch(e, String(input.research || ""));
  }, false);
}

function InitModule(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, initializer: nkruntime.Initializer) {
  initializer.registerRpc("payitaht_join", rpcJoin);
  initializer.registerRpc("payitaht_state", rpcState);
  initializer.registerRpc("payitaht_build", rpcBuild);
  initializer.registerRpc("payitaht_cancel", rpcCancel);
  initializer.registerRpc("payitaht_workers", rpcWorkers);
  initializer.registerRpc("payitaht_donate", rpcDonate);
  initializer.registerRpc("payitaht_research", rpcResearch);
  logger.info("Payitaht sunucu modülü yüklendi");
}

// Nakama, InitModule'ü genel kapsamda arar; derleyici ağaçtan atmasın diye:
!InitModule && InitModule.bind(null);
