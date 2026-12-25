const BASE = 'http://127.0.0.1:8083';
async function login(email, password) {
  const r = await fetch(`${BASE}/api/auth/connexion`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ email, mot_de_passe: password }) });
  return (await r.json()).token;
}
async function main() {
  const token = await login('demo.client@maison-aurel.test', 'Test1234!');
  const r = await fetch(`${BASE}/api/laundry/orders`, { headers: { Authorization: 'Bearer ' + token } });
  const orders = await r.json();
  const mine = new Set(orders.map(o => o.id_commande));
  const target = 'bd1e804b-335f-4d82-899c-21a60628faef';
  console.log('owner (demo.client) sees target:', mine.has(target));
  const t3 = await login('client2@maison-aurel.test', 'Test1234!');
  const r3 = await fetch(`${BASE}/api/laundry/orders`, { headers: { Authorization: 'Bearer ' + t3 } });
  const o3 = await r3.json();
  const mine3 = new Set(o3.map(o => o.id_commande));
  console.log('other client (client2) sees target (should be false):', mine3.has(target));
  console.log('other client total orders:', o3.length);
}
main().catch(e => { console.error(e); process.exit(1); });
