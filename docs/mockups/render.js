// Draws the README pictures: node docs/mockups/render.js   (needs Playwright, Inter and a Chinese font)
const { chromium } = require('playwright'), path = require('path');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1000, height: 900 }, deviceScaleFactor: 2 });
  await p.goto('file://' + path.join(__dirname, 'mockups.html'));
  for (const id of ['hero', 'advert', 'reply', 'prices'])
    await p.locator('#' + id).screenshot({ path: path.join(__dirname, '../images', id + '.png') });
  await b.close();
})();
