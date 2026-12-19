import { createHash } from 'node:crypto';
import { setTimeout as delay } from 'node:timers/promises';
import { chromium } from 'playwright-core';

const [url, revision, checksum] = process.argv.slice(2);
if (!url || !/^[0-9a-f]{40}$/.test(revision) || !/^[0-9a-f]{64}$/.test(checksum)) {
  throw new Error('Usage: node smoke.mjs <site URL> <commit SHA> <main.dart.js SHA-256>');
}
const site = new URL(url);
if (!site.pathname.endsWith('/')) site.pathname += '/';
const bundle = new URL('main.dart.js', site).href;

async function checkIndex(page) {
  const response = await page.goto(site.href, { waitUntil: 'domcontentloaded' });
  if (!response?.ok()) throw new Error(`GET ${site} returned ${response?.status()}`);
  const tag = page.locator('meta[name="demo-revision"]');
  const actual = (await tag.count()) === 1 ? await tag.getAttribute('content') : 'missing';
  if (actual !== revision) throw new Error(`Expected revision ${revision}, got ${actual}`);
}

// Pages can propagate the HTML and JavaScript separately. Check the script
// loaded by this browser session, then exercise that same page.
async function loadDeployment(browser) {
  const attempts = 10;
  for (let attempt = 1; attempt <= attempts; attempt++) {
    const page = await browser.newPage({ viewport: { width: 1440, height: 1050 } });
    page.setDefaultTimeout(15_000);
    try {
      const [script] = await Promise.all([
        page.waitForResponse(r => r.url() === bundle && r.request().resourceType() === 'script'),
        checkIndex(page),
      ]);
      if (!script.ok()) throw new Error(`GET ${bundle} returned ${script.status()}`);
      const actual = createHash('sha256').update(await script.body()).digest('hex');
      if (actual !== checksum) throw new Error(`Expected main.dart.js SHA-256 ${checksum}, got ${actual}`);
      console.log(`Verified ${site} at ${revision} with main.dart.js SHA-256 ${actual}`);
      return page;
    } catch (error) {
      await page.close();
      console.warn(`Deployment check ${attempt}/${attempts} for ${site} failed: ${error.message}`);
      if (attempt === attempts) throw error;
      await delay(10_000);
    }
  }
}

async function checkBreakpoints(page) {
  const button = name => page.getByRole('button', { name, exact: true });
  // The live-region announcement briefly duplicates the caption outside the app.
  const app = page.locator('flt-semantics');
  async function check(control, caption) {
    console.log(`${control} → ${caption}`);
    await button(control).press('Enter');
    await app.getByText(caption, { exact: true }).waitFor();
  }

  // Flutter puts its accessibility activation button just outside the viewport.
  await button('Enable accessibility').dispatchEvent('click');
  await check('Set shortest side to 400 pixels', 'Small 880 × 400');
  await check('Set shortest side to 401 pixels', 'Medium 880 × 401');

  // The height stays at 401. Only width-based sizing can reach Large here.
  await button('Container').press('Enter');
  await check('Set width to 600 pixels', 'Medium 600 × 401');
  await check('Set width to 601 pixels', 'Large 601 × 401');
}

const browser = await chromium.launch({ channel: 'chrome' });
try {
  const page = await loadDeployment(browser);
  await checkBreakpoints(page);
  console.log('Screen and Container breakpoint checks passed.');
} finally {
  await browser.close();
}
