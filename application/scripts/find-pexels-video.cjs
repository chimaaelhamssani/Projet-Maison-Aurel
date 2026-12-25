const u = 'https://www.pexels.com/video/stunning-parisian-rooftops-and-architecture-40802983/';
(async () => {
  try {
    const res = await fetch(u, { headers: { 'User-Agent': 'Mozilla/5.0' } });
    const html = await res.text();
    console.log('status', res.status, 'len', html.length);
    const m = html.match(/https:\/\/videos\.pexels\.com\/video-files\/[^"'\s<>]+/g);
    if (m) { m.forEach(x => console.log('VIDEO:', x)); }
    else { console.log('AUCUNE URL video-files trouvee'); }
    const d = html.match(/https:\/\/www\.pexels\.com\/download\/video\/\d+\//g);
    if (d) { console.log('DOWNLOAD:', d.slice(0, 3)); }
  } catch (e) { console.log('ERREUR', e.message.slice(0, 120)); }
})();
