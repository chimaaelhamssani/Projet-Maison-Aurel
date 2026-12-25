const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  // Load the hero crossfade source (corridor clip) directly, seek to ~1.5s, grab a frame via canvas.
  const url = 'http://127.0.0.1:8083/videos/hero-corridor.mp4';
  await page.goto('http://127.0.0.1:8083/index.html', { waitUntil: 'domcontentloaded', timeout: 30000 });
  const dataUrl = await page.evaluate(async (src) => {
    return await new Promise((resolve) => {
      const v = document.createElement('video');
      v.src = src;
      v.muted = true;
      v.crossOrigin = 'anonymous';
      v.playsInline = true;
      v.addEventListener('loadeddata', () => {
        v.currentTime = 1.5;
      });
      v.addEventListener('seeked', () => {
        const w = v.videoWidth, h = v.videoHeight;
        const canvas = document.createElement('canvas');
        canvas.width = w; canvas.height = h;
        const ctx = canvas.getContext('2d');
        ctx.drawImage(v, 0, 0, w, h);
        resolve(canvas.toDataURL('image/jpeg', 0.88));
      });
      v.addEventListener('error', () => resolve(null));
      setTimeout(() => resolve(null), 15000);
    });
  }, url);
  if (!dataUrl) {
    console.error('NO FRAME CAPTURED');
    await browser.close();
    process.exit(1);
  }
  const buf = Buffer.from(dataUrl.split(',')[1], 'base64');
  const out = path.resolve('application/public/media/hero-poster.jpg');
  fs.writeFileSync(out, buf);
  console.log('wrote', out, buf.length, 'bytes');
  await browser.close();
})();
