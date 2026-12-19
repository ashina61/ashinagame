// Ortak dünya: ada yuvalarının kime ait olduğu ve adaların ortak ocakları.
// Nakama depolamasında sistem kullanıcısına ait nesneler olarak tutulur.

namespace World {
  export const SYSTEM_USER = "00000000-0000-0000-0000-000000000000";
  export const COLLECTION = "world";

  export interface Occupancy { islands: { [island: string]: { [spot: string]: string } }; }

  /** Valiler (yapay zekâ şehirleri) dahil dolu yuvalar; boşsa dünya dosyasından kurulur. */
  export function emptyOccupancy(): Occupancy {
    var occ: Occupancy = { islands: {} };
    var list = DATA.world.islands;
    for (var i = 0; i < list.length; i++) {
      var taken: { [spot: string]: string } = {};
      var n = list[i].neighbors || [];
      for (var j = 0; j < n.length; j++) taken[n[j].spot] = "vali:" + n[j].city;
      occ.islands[list[i].id] = taken;
    }
    return occ;
  }

  /**
   * Yeni oyuncu için yer seçer: önce başlangıç adası, sonra en az dolu ada.
   * Oyunun bütün oyuncuları aynı dünyayı paylaşır.
   */
  export function pickSpot(occ: Occupancy): { island: string; spot: string } | null {
    var layout = DATA.world.spot_layout;
    var order: string[] = [];
    var list = DATA.world.islands;
    for (var i = 0; i < list.length; i++) order.push(list[i].id);
    order.sort(function (a, b) {
      var ca = count(occ, a), cb = count(occ, b);
      if (ca !== cb) return ca - cb;
      return a < b ? -1 : 1;
    });
    for (var k = 0; k < order.length; k++) {
      var taken = occ.islands[order[k]] || {};
      for (var s = 0; s < layout.length; s++) {
        if (!taken[layout[s].id]) return { island: order[k], spot: layout[s].id };
      }
    }
    return null;
  }

  function count(occ: Occupancy, island: string): number {
    var n = 0, t = occ.islands[island] || {};
    for (var _ in t) n++;
    return n;
  }
}
