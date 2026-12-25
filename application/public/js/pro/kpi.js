// KPI calculés depuis les données réelles (formules de docs/specification-employes.md). Aucun chiffre inventé.
export const ymd = d => d.toISOString().slice(0, 10);
export const addDays = (iso, n) => { const d = new Date(iso + "T12:00:00Z"); d.setUTCDate(d.getUTCDate() + n); return ymd(d); };
const nightsOf = b => Math.max(1, Math.round((new Date(b.departure) - new Date(b.arrival)) / 864e5));
export const sold = b => ["confirmed", "checked_in", "checked_out"].includes(b.status);
// nuits d'un séjour qui tombent dans [from, to[
export function nightsIn(b, from, to) {
  const a = b.arrival > from ? b.arrival : from, d = b.departure < to ? b.departure : to;
  return a < d ? Math.round((new Date(d) - new Date(a)) / 864e5) : 0;
}
export function hotelKpis(bookings, totalRooms, from, to) {
  const days = Math.round((new Date(to) - new Date(from)) / 864e5), avail = totalRooms * days;
  let nights = 0, revenue = 0, created = 0, cancelled = 0;
  for (const b of bookings) {
    if (b.arrival < to && b.departure > from) {
      created++; if (b.status === "cancelled") cancelled++;
      if (sold(b)) { const n = nightsIn(b, from, to); nights += n; revenue += (Number(b.total) || 0) / nightsOf(b) * n; }
    }
  }
  const has = avail > 0 && created > 0;
  return { has, occupancy: avail ? nights / avail * 100 : null, adr: nights ? revenue / nights : null, revpar: avail ? revenue / avail : null, cancelRate: created ? cancelled / created * 100 : null, nights, revenue, created, cancelled };
}
export const monthRange = (y, m) => [ymd(new Date(Date.UTC(y, m, 1))), ymd(new Date(Date.UTC(y, m + 1, 1)))];
export const NO_DATA = "Aucune donnée pour cette période";
