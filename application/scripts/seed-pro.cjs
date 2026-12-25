// Seed de démo, RÉEXÉCUTABLE, marqué demo:true, n'écrase aucune donnée existante.
// Crée : 1 employé par rôle (mot de passe de test affiché), chambres physiques, quelques séjours/charges/commandes pour remplir les dashboards.
// Usage : node scripts/seed-pro.cjs        (nettoyage : node scripts/seed-pro.cjs --clean)
const path = require("path"), admin = require("firebase-admin"), CFG = require("../public/js/pro/roles.json");
admin.initializeApp({ credential: admin.credential.cert(require(path.join(__dirname, "..", "serviceAccountKey.json"))) });
const db = admin.firestore(), FV = admin.firestore.FieldValue, PASS = "Demo-Aurel-2026!";
const day = n => { const d = new Date(); d.setUTCDate(d.getUTCDate() + n); return d.toISOString().slice(0, 10); };
const STOCK = { classique: 6, superieure: 5, deluxe: 4, junior: 3, aurel: 1 }, PRICE = { classique: 180, superieure: 240, deluxe: 320, junior: 420, aurel: 690 };
(async () => {
  if (process.argv.includes("--clean")) {
    for (const c of ["physicalRooms", "bookings", "busy", "laundryOrders", "employees"]) for (const d of (await db.collection(c).where("demo", "==", true).get()).docs) { if (c === "bookings") for (const x of (await d.ref.collection("charges").get()).docs) await x.ref.delete(); if (c === "employees") await admin.auth().deleteUser(d.id).catch(() => {}); await d.ref.delete(); }
    return console.log("Données de démo supprimées.");
  }
  console.log("Employés de test (mot de passe : " + PASS + ")");
  for (const [role, r] of Object.entries(CFG.roles)) {
    const email = `demo.${role}@maison-aurel.test`; let u;
    try { u = await admin.auth().getUserByEmail(email); } catch { u = await admin.auth().createUser({ email, displayName: r.label, password: PASS, emailVerified: true }); }
    await admin.auth().setCustomUserClaims(u.uid, { role, dept: r.dept, perms: r.perms });
    await db.doc("employees/" + u.uid).set({ uid: u.uid, email, name: "Démo " + r.label, role, dept: r.dept, status: "actif", demo: true }, { merge: true });
    console.log("  " + email.padEnd(40) + r.label);
  }
  // Chambres physiques (catégorie ≠ chambre physique). Ne remplace pas une chambre déjà présente (même numéro).
  let n = 100, rooms = 0; const states = ["prête", "prête", "propre", "sale", "inspectée"];
  for (const [cat, count] of Object.entries(STOCK)) for (let i = 0; i < count; i++) {
    n++; const id = "demo-" + n; if ((await db.doc("physicalRooms/" + id).get()).exists) continue;
    await db.doc("physicalRooms/" + id).set({ number: String(n), floor: Math.floor(n / 100) + (i % 3), categoryId: cat, state: states[(n + i) % states.length], demo: true }); rooms++;
  }
  // Séjours de démo sur 6 mois pour que le taux d'occupation mensuel, l'ADR et le RevPAR aient de vraies valeurs.
  const cats = Object.keys(STOCK); let b = 0;
  for (let k = 0; k < 24; k++) {
    const cat = cats[k % cats.length], start = -150 + k * 7, nights = 2 + (k % 4), id = "demo-bk-" + k, status = k % 9 === 0 ? "cancelled" : start + nights < 0 ? "checked_out" : start <= 0 ? "checked_in" : "confirmed";
    if ((await db.doc("bookings/" + id).get()).exists) continue;
    await db.doc("bookings/" + id).set({ roomId: cat, roomName: cat, guestName: "Client démo " + (k + 1), email: `client${k}@demo.test`, arrival: day(start), departure: day(start + nights), nights, guests: 2, total: nights * PRICE[cat], status, depositPaid: true, ...(status === "checked_in" ? { roomNumber: String(101 + k) } : {}), createdByName: "Démo", createdAt: FV.serverTimestamp(), demo: true });
    if (status !== "cancelled") await db.doc("busy/" + id).set({ roomId: cat, arrival: day(start), departure: day(start + nights), status: "active", bookingId: id, demo: true });
    if (["checked_in", "checked_out"].includes(status)) await db.collection("bookings/" + id + "/charges").add({ service: k % 2 ? "restaurant" : "spa", label: k % 2 ? "Dîner" : "Soin 60 min", amount: 60 + k * 3, date: day(start + 1), employeName: "Démo", demo: true });
    b++;
  }
  // Un arrivant et un partant AUJOURD'HUI pour tester le check-in / check-out.
  for (const [id, a, d, st, num] of [["demo-bk-arr", 0, 3, "confirmed"], ["demo-bk-dep", -3, 0, "checked_in", "105"]]) {
    if ((await db.doc("bookings/" + id).get()).exists) continue;
    await db.doc("bookings/" + id).set({ roomId: "classique", roomName: "Chambre Classique", guestName: id === "demo-bk-arr" ? "Arrivée démo" : "Départ démo", email: "x@demo.test", arrival: day(a), departure: day(d), nights: 3, guests: 2, total: 540, status: st, depositPaid: true, ...(num ? { roomNumber: num } : {}), demo: true });
    await db.doc("busy/" + id).set({ roomId: "classique", arrival: day(a), departure: day(d), status: "active", bookingId: id, demo: true });
  }
  if (!(await db.collection("laundryOrders").where("demo", "==", true).limit(1).get()).size) await db.collection("laundryOrders").add({ userId: "demo", bookingId: "demo-bk-dep", items: [{ label: "chemises", qty: 4 }, { label: "costume", qty: 1 }], urgency: "express", status: "reçue", createdAt: FV.serverTimestamp(), demo: true });
  console.log(`\nSeed terminé : ${rooms} chambres, ${b} séjours. Nettoyage : node scripts/seed-pro.cjs --clean`);
  process.exit(0);
})().catch(e => { console.error("ÉCHEC :", e.message); process.exit(1); });
