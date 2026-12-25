const res = await fetch('http://127.0.0.1:8083/index.html');
const html = await res.text();
const srcs = [...html.matchAll(/(?:src|href)="([^"]+)"/g)].map(m => m[1]);
let total = 0;
for (const s of srcs) {
  if (!s.startsWith('/')) continue;
  try {
    const r = await fetch('http://127.0.0.1:8083' + s, { method: 'HEAD' });
    const cl = Number(r.headers.get('content-length') || 0);
    if (cl > 0) {
      total += cl;
      console.log((s.split('/').pop() || s).padEnd(40), (cl / 1024).toFixed(0) + ' Ko');
    }
  } catch (e) { /* ignore */ }
}
console.log('TOTAL ressources principales:', (total / 1024).toFixed(0) + ' Ko');
