const http = require('http');
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright-core');

const ROOT_DIR = path.resolve(__dirname, '..');
const BUILD_WEB_DIR = path.join(ROOT_DIR, 'build', 'web');
const SCREENSHOTS_DIR = path.join(__dirname, 'screenshots');
const DOWNLOADS_DIR = path.join(__dirname, 'downloads');
const REPORT_PATH = path.join(__dirname, 'report.html');

const IS_HEADLESS = process.env.HEADLESS === '1';

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.wasm': 'application/wasm',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.frag': 'text/plain',
};

function findChromeExecutable() {
  const candidates = [
    'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe',
    'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',
    'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',
    'C:\\Program Files\\Microsoft\\Edge\\Application\\msedge.exe',
  ];
  for (const p of candidates) {
    if (fs.existsSync(p)) return p;
  }
  throw new Error('Google Chrome or Edge executable not found.');
}

function buildMockTelegramPage1() {
  const vmessJson = Buffer.from(
    JSON.stringify({ add: '1.2.3.4', port: '443', id: 'abcd', ps: 'Online-VMess-USA' })
  ).toString('base64');

  let wraps = '';
  for (let id = 201; id <= 210; id++) {
    let text = `پیام تست شماره ${id}`;
    if (id === 210) {
      text = `vless://11111111-1111-1111-1111-111111111111@1.1.1.1:443?security=reality#Online-VLESS-Germany<br/>vmess://${vmessJson}`;
    } else if (id === 208) {
      // کانفیگ تکراری + کانفیگ جدید برای تست حذف تکراری
      text = `vless://11111111-1111-1111-1111-111111111111@1.1.1.1:443?security=reality#Online-VLESS-Germany<br/>trojan://pass123@2.2.2.2:443#Online-Trojan-NL`;
    }
    wraps += `
      <div class="tgme_widget_message_wrap">
        <div class="tgme_widget_message" data-post="test_v2ray_channel/${id}">
          <div class="tgme_widget_message_text">${text}</div>
          <time class="time" datetime="2026-12-05T12:00:00+00:00"></time>
        </div>
      </div>
    `;
  }

  return `<!DOCTYPE html>
  <html><body>
    <div class="tgme_channel_info_header_title"><span>Test V2Ray Channel</span></div>
    ${wraps}
  </body></html>`;
}

function buildMockTelegramPage2() {
  let wraps = '';
  for (let id = 191; id <= 200; id++) {
    let text = `پیام قدیمی‌تر شماره ${id}`;
    if (id === 195) {
      text = `hy2://user:pass@3.3.3.3:443#Online-Hy2-Turkey`;
    }
    wraps += `
      <div class="tgme_widget_message_wrap">
        <div class="tgme_widget_message" data-post="test_v2ray_channel/${id}">
          <div class="tgme_widget_message_text">${text}</div>
          <time class="time" datetime="2026-12-05T11:00:00+00:00"></time>
        </div>
      </div>
    `;
  }
  return `<!DOCTYPE html><html><body>${wraps}</body></html>`;
}

function startTestServer() {
  return new Promise((resolve) => {
    const server = http.createServer((req, res) => {
      const parsedUrl = new URL(req.url, 'http://localhost');
      const pathname = parsedUrl.pathname;

      if (pathname === '/proxy') {
        const target = parsedUrl.searchParams.get('url') || '';
        res.setHeader('Access-Control-Allow-Origin', '*');
        if (target.includes('not_found_channel')) {
          res.statusCode = 404;
          res.end('Channel not found');
          return;
        }
        if (target.includes('test_v2ray_channel')) {
          res.statusCode = 200;
          res.setHeader('Content-Type', 'text/html; charset=utf-8');
          if (target.includes('before=')) {
            res.end(buildMockTelegramPage2());
          } else {
            res.end(buildMockTelegramPage1());
          }
          return;
        }
        res.statusCode = 404;
        res.end('Unknown channel');
        return;
      }

      let relPath = pathname === '/' ? '/index.html' : decodeURIComponent(pathname);
      const filePath = path.join(BUILD_WEB_DIR, relPath);
      if (fs.existsSync(filePath) && fs.statSync(filePath).isFile()) {
        const ext = path.extname(filePath).toLowerCase();
        res.setHeader('Content-Type', MIME_TYPES[ext] || 'application/octet-stream');
        fs.createReadStream(filePath).pipe(res);
      } else {
        res.statusCode = 404;
        res.end('Not found');
      }
    });

    server.listen(0, '127.0.0.1', () => {
      const addr = server.address();
      resolve({ server, baseUrl: `http://127.0.0.1:${addr.port}` });
    });
  });
}

async function humanPause(page, ms = 1000) {
  await page.waitForTimeout(IS_HEADLESS ? Math.min(ms, 120) : ms);
}

async function setHudBanner(page, sectionTitle, scenarioTitle, stepText = '', status = 'RUNNING') {
  await page.evaluate(
    ({ sectionTitle, scenarioTitle, stepText, status }) => {
      let hud = document.getElementById('e2e-hud-banner');
      if (!hud) {
        hud = document.createElement('div');
        hud.id = 'e2e-hud-banner';
        hud.style.cssText = [
          'position: fixed',
          'bottom: 18px',
          'left: 18px',
          'z-index: 999999',
          'background: rgba(13, 17, 23, 0.95)',
          'border: 1.5px solid #2f81f7',
          'border-radius: 14px',
          'padding: 14px 18px',
          'color: #f0f6fc',
          'font-family: Vazirmatn, sans-serif',
          'font-size: 13px',
          'direction: rtl',
          'box-shadow: 0 12px 32px rgba(0,0,0,0.55)',
          'pointer-events: none',
          'width: 390px',
          'max-width: calc(100vw - 36px)',
        ].join(';');
        document.body.appendChild(hud);
      }
      const badgeColor =
        status === 'PASS' ? '#238636' : status === 'FAIL' ? '#f85149' : '#2f81f7';
      const statusLabel =
        status === 'PASS' ? 'PASS ✓' : status === 'FAIL' ? 'FAIL ✗' : 'در حال اجرا...';
      hud.style.borderColor = badgeColor;
      hud.innerHTML = `
        <div style="display:flex;align-items:center;justify-content:space-between;gap:8px;margin-bottom:6px;">
          <strong style="color:#58a6ff;font-size:12px;">${sectionTitle}</strong>
          <span style="background:${badgeColor};color:#fff;padding:2px 9px;border-radius:6px;font-size:11px;font-weight:bold;">${statusLabel}</span>
        </div>
        <div style="color:#f0f6fc;font-size:13px;font-weight:700;margin-bottom:4px;">${scenarioTitle}</div>
        ${
          stepText
            ? `<div style="color:#8b949e;font-size:12px;border-top:1px solid #30363d;padding-top:6px;margin-top:6px;">👈 ${stepText}</div>`
            : ''
        }
      `;
    },
    { sectionTitle, scenarioTitle, stepText, status }
  );
}

async function highlightTarget(page, locator) {
  if (IS_HEADLESS) return;
  const box = await locator.boundingBox().catch(() => null);
  if (!box) return;
  await page.evaluate((rect) => {
    const ring = document.createElement('div');
    ring.style.cssText = [
      'position: fixed',
      `left: ${rect.x - 4}px`,
      `top: ${rect.y - 4}px`,
      `width: ${rect.width + 8}px`,
      `height: ${rect.height + 8}px`,
      'border: 2.5px solid #f0883e',
      'border-radius: 12px',
      'box-shadow: 0 0 18px rgba(240, 136, 62, 0.75)',
      'z-index: 999998',
      'pointer-events: none',
      'transition: opacity 0.25s ease',
    ].join(';');
    document.body.appendChild(ring);
    setTimeout(() => {
      ring.style.opacity = '0';
      setTimeout(() => ring.remove(), 260);
    }, 550);
  }, box);
  await humanPause(page, 450);
}

async function waitForSemanticsReady(page) {
  await page.waitForSelector('flt-semantics', { timeout: 25000 });
  await page.waitForTimeout(700);
}

async function getSemanticsSnapshot(page) {
  return page.evaluate(() => {
    const nodes = Array.from(document.querySelectorAll('flt-semantics'));
    return nodes
      .map((el) => ({
        role: el.getAttribute('role') || '',
        label: el.getAttribute('aria-label') || '',
        text: (el.innerText || '').trim(),
      }))
      .filter((x) => x.label || x.text);
  });
}

async function findVisibleText(page, substring, timeout = 12000) {
  const start = Date.now();
  while (Date.now() - start < timeout) {
    const found = await page.evaluate((sub) => {
      const checkRoot = (root) => {
        for (const el of root.querySelectorAll('flt-semantics, input, textarea, span, div')) {
          const label = el.getAttribute?.('aria-label') || '';
          const text = el.textContent || '';
          const val = el.value || '';
          if (label.includes(sub) || text.includes(sub) || val.includes(sub)) {
            return true;
          }
        }
        for (const el of root.querySelectorAll('*')) {
          if (el.shadowRoot && checkRoot(el.shadowRoot)) return true;
        }
        return false;
      };
      return checkRoot(document);
    }, substring);
    if (found) return true;
    await page.waitForTimeout(200);
  }
  throw new Error(`Expected UI text not found within ${timeout}ms: "${substring}"`);
}

async function findAbsentText(page, substring) {
  const found = await page.evaluate((sub) => {
    const checkRoot = (root) => {
      for (const el of root.querySelectorAll('flt-semantics')) {
        const label = el.getAttribute?.('aria-label') || '';
        const text = el.textContent || '';
        if (label.includes(sub) || text.includes(sub)) {
          return true;
        }
      }
      for (const el of root.querySelectorAll('*')) {
        if (el.shadowRoot && checkRoot(el.shadowRoot)) return true;
      }
      return false;
    };
    return checkRoot(document);
  }, substring);
  if (found) {
    throw new Error(`Expected UI text to be absent, but found: "${substring}"`);
  }
}

async function clickSemanticByText(page, substring) {
  const interactiveSelector = 'flt-semantics[role="button"], flt-semantics[role="tab"]';
  const locator = page
    .locator(interactiveSelector)
    .filter({ hasText: substring })
    .or(page.locator(`flt-semantics[role="button"][aria-label*="${substring}"], flt-semantics[role="tab"][aria-label*="${substring}"]`))
    .first();
  await locator.waitFor({ state: 'attached', timeout: 10000 });
  await locator.scrollIntoViewIfNeeded().catch(() => {});
  await highlightTarget(page, locator);
  await locator.click();
  await humanPause(page, 850);
}

async function fillActiveInput(page, selector, value, { typeSlowly = false } = {}) {
  const input = page.locator(selector).first();
  await input.waitFor({ state: 'attached', timeout: 10000 });
  await highlightTarget(page, input);
  await input.click({ force: true });
  await humanPause(page, 300);
  await input.fill('');
  await humanPause(page, 250);
  if (value) {
    if (typeSlowly && !IS_HEADLESS) {
      await input.pressSequentially(value, { delay: 75 });
    } else {
      await input.fill(value);
    }
  }
  await humanPause(page, 700);
}

async function getSearchInputLocator(page) {
  // در چیدمان RTL دسکتاپ ستون نتایج در سمت چپ قرار دارد (کوچک‌ترین x)
  const inputs = page.locator('input');
  const count = await inputs.count();
  if (count === 0) {
    throw new Error('Search <input> not found on page');
  }
  let bestIndex = 0;
  let minX = Infinity;
  for (let i = 0; i < count; i++) {
    const box = await inputs.nth(i).boundingBox().catch(() => null);
    if (box && box.width > 50 && box.x < minX) {
      minX = box.x;
      bestIndex = i;
    }
  }
  return inputs.nth(bestIndex);
}

async function scrollConfigListSmoothly(page, anchorText, deltaYSteps) {
  const index = await page.evaluate((sub) => {
    const nodes = Array.from(document.querySelectorAll('flt-semantics'));
    let bestIdx = -1;
    let bestArea = Infinity;
    nodes.forEach((el, idx) => {
      const label = el.getAttribute('aria-label') || '';
      const text = el.textContent || '';
      if (label.includes(sub) || text.includes(sub)) {
        const r = el.getBoundingClientRect();
        const area = r.width * r.height;
        if (r.width > 100 && r.height > 20 && r.height < 200 && area < bestArea) {
          bestArea = area;
          bestIdx = idx;
        }
      }
    });
    return bestIdx;
  }, anchorText);

  if (index !== -1) {
    const box = await page.locator('flt-semantics').nth(index).boundingBox().catch(() => null);
    if (box) {
      await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
      for (const dy of deltaYSteps) {
        await page.mouse.wheel(0, dy);
        await humanPause(page, 280);
      }
      return;
    }
  }
  // فال‌بک اسکرول روی ناحیه لیست
  const vp = page.viewportSize() || { width: 1440, height: 900 };
  await page.mouse.move(vp.width * 0.3, vp.height * 0.6);
  for (const dy of deltaYSteps) {
    await page.mouse.wheel(0, dy);
    await humanPause(page, 280);
  }
}

function generateHtmlReport(results, totalDurationMs) {
  const passed = results.filter((r) => r.passed).length;
  const failed = results.length - passed;

  const cardsHtml = results
    .map((r) => {
      const badge = r.passed
        ? '<span class="badge pass">PASS ✓</span>'
        : '<span class="badge fail">FAIL ✗</span>';
      const screenshotRel = r.screenshot ? path.relative(__dirname, r.screenshot).replace(/\\/g, '/') : '';
      return `
        <div class="card">
          <div class="card-header">
            <div>
              <div class="section-tag">${r.section}</div>
              <h3>${r.title}</h3>
            </div>
            ${badge}
          </div>
          <p class="desc">${r.description}</p>
          <div class="meta">مدت اجرا: ${(r.durationMs / 1000).toFixed(2)} ثانیه</div>
          ${r.error ? `<pre class="error-box">${r.error}</pre>` : ''}
          ${
            screenshotRel
              ? `<a href="${screenshotRel}" target="_blank"><img src="${screenshotRel}" alt="${r.title}" /></a>`
              : ''
          }
        </div>
      `;
    })
    .join('\n');

  const html = `<!DOCTYPE html>
<html lang="fa" dir="rtl">
<head>
  <meta charset="UTF-8" />
  <title>گزارش گرافیکی تست‌های E2E</title>
  <link href="https://fonts.googleapis.com/css2?family=Vazirmatn:wght@400;600;700;800&display=swap" rel="stylesheet">
  <style>
    body {
      margin: 0;
      padding: 32px 20px;
      background: #0d1117;
      color: #f0f6fc;
      font-family: 'Vazirmatn', sans-serif;
    }
    .container { max-width: 1480px; margin: 0 auto; }
    .header {
      background: #161b22;
      border: 1px solid #30363d;
      border-radius: 16px;
      padding: 24px;
      margin-bottom: 24px;
      display: flex;
      flex-wrap: wrap;
      justify-content: space-between;
      align-items: center;
      gap: 16px;
    }
    h1 { margin: 0 0 6px; font-size: 22px; }
    .sub { color: #8b949e; font-size: 13px; }
    .stats { display: flex; gap: 12px; }
    .stat-pill {
      padding: 8px 16px;
      border-radius: 10px;
      font-weight: 700;
      font-size: 14px;
      border: 1px solid #30363d;
      background: #21262d;
    }
    .stat-pill.pass { color: #3fb950; border-color: rgba(35,134,54,0.5); }
    .stat-pill.fail { color: #f85149; border-color: rgba(248,81,73,0.5); }
    .grid {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(340px, 1fr));
      gap: 18px;
    }
    .card {
      background: #161b22;
      border: 1px solid #30363d;
      border-radius: 14px;
      padding: 18px;
      display: flex;
      flex-direction: column;
      gap: 10px;
    }
    .card-header {
      display: flex;
      justify-content: space-between;
      align-items: flex-start;
      gap: 10px;
    }
    .section-tag {
      font-size: 11px;
      color: #58a6ff;
      font-weight: 600;
      margin-bottom: 4px;
    }
    .card h3 { margin: 0; font-size: 15px; }
    .desc { margin: 0; color: #8b949e; font-size: 13px; line-height: 1.6; }
    .meta { font-size: 11px; color: #8b949e; }
    .badge {
      padding: 4px 10px;
      border-radius: 8px;
      font-size: 12px;
      font-weight: 700;
      white-space: nowrap;
    }
    .badge.pass { background: rgba(35,134,54,0.2); color: #3fb950; border: 1px solid rgba(35,134,54,0.4); }
    .badge.fail { background: rgba(248,81,73,0.2); color: #f85149; border: 1px solid rgba(248,81,73,0.4); }
    .card img {
      width: 100%;
      border-radius: 10px;
      border: 1px solid #30363d;
      margin-top: 6px;
    }
    .error-box {
      background: rgba(248,81,73,0.12);
      border: 1px solid rgba(248,81,73,0.4);
      padding: 10px;
      border-radius: 8px;
      color: #ffa198;
      font-size: 12px;
      overflow-x: auto;
      direction: ltr;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <div>
        <h1>گزارش گرافیکی تست‌های E2E — V2Ray Telegram Web Extractor</h1>
        <div class="sub">اجرا شده روی مرورگر واقعی Chrome (${new Date().toLocaleString('fa-IR')}) | زمان کل: ${(totalDurationMs / 1000).toFixed(2)} ثانیه</div>
      </div>
      <div class="stats">
        <div class="stat-pill pass">موفق: ${passed}</div>
        <div class="stat-pill fail">ناموفق: ${failed}</div>
        <div class="stat-pill">کل: ${results.length}</div>
      </div>
    </div>
    <div class="grid">${cardsHtml}</div>
  </div>
</body>
</html>`;

  fs.writeFileSync(REPORT_PATH, html, 'utf-8');
}

async function main() {
  if (!fs.existsSync(BUILD_WEB_DIR)) {
    throw new Error('build/web directory not found. Run "flutter build web" first.');
  }

  fs.mkdirSync(SCREENSHOTS_DIR, { recursive: true });
  fs.mkdirSync(DOWNLOADS_DIR, { recursive: true });

  const { server, baseUrl } = await startTestServer();
  console.log(`Test server started at ${baseUrl}`);

  const chromePath = findChromeExecutable();
  const browser = await chromium.launch({
    executablePath: chromePath,
    headless: IS_HEADLESS,
    slowMo: IS_HEADLESS ? 0 : 120,
    args: IS_HEADLESS ? ['--window-size=1440,900'] : ['--start-maximized'],
  });

  const context = await browser.newContext({
    viewport: IS_HEADLESS ? { width: 1440, height: 900 } : null,
    acceptDownloads: true,
  });
  const page = await context.newPage();

  const results = [];
  const suiteStart = Date.now();

  async function runScenario(section, title, description, screenshotName, fn) {
    const started = Date.now();
    const screenshotPath = path.join(SCREENSHOTS_DIR, screenshotName);
    console.log(`\n▶ [${section}] ${title}`);
    const step = async (msg) => {
      await setHudBanner(page, section, title, msg, 'RUNNING');
    };
    try {
      await page.goto(baseUrl, { waitUntil: 'domcontentloaded' });
      await waitForSemanticsReady(page);
      await setHudBanner(page, section, title, 'آماده‌سازی صفحه و شروع سناریو...', 'RUNNING');
      await humanPause(page, 1000);
      await fn(step);
      await setHudBanner(page, section, title, 'تمام بررسی‌های این سناریو با موفقیت تایید شد', 'PASS');
      await humanPause(page, 1400);
      await page.screenshot({ path: screenshotPath, fullPage: false });
      const durationMs = Date.now() - started;
      console.log(`  ✓ PASS (${durationMs}ms)`);
      results.push({ section, title, description, passed: true, durationMs, screenshot: screenshotPath });
    } catch (err) {
      await setHudBanner(page, section, title, `خطا: ${err.message}`, 'FAIL').catch(() => {});
      await humanPause(page, 1200);
      await page.screenshot({ path: screenshotPath, fullPage: false }).catch(() => {});
      const durationMs = Date.now() - started;
      console.error(`  ✗ FAIL (${durationMs}ms):`, err.message);
      results.push({
        section,
        title,
        description,
        passed: false,
        durationMs,
        error: err.stack || err.message,
        screenshot: screenshotPath,
      });
    }
  }

  // =========================================================================
  // بخش ۱: استخراج مستقیم از آیدی چنل (۳ سناریو)
  // =========================================================================
  const SECTION_1 = 'بخش ۱: استخراج آنلاین از آیدی چنل';

  await runScenario(
    SECTION_1,
    'سناریو ۱.۱: استخراج، صفحه‌بندی، فیلتر پروتکل و دانلود .txt',
    'انتخاب ۲۰ پیام، وارد کردن آیدی چنل، دریافت چند صفحه از تلگرام وب، حذف کانفیگ تکراری، تست فیلتر VLESS و دانلود واقعی فایل .txt.',
    's1_online_success.png',
    async (step) => {
      await step('انتخاب تعداد ۲۰ پیام اخیر');
      await clickSemanticByText(page, '20 پیام');

      await step('تایپ آیدی کانال هدف (test_v2ray_channel)');
      await fillActiveInput(page, 'input', 'test_v2ray_channel', { typeSlowly: true });

      await step('کلیک روی دکمه شروع استخراج کانفیگ‌ها');
      await clickSemanticByText(page, 'شروع استخراج کانفیگ‌ها');

      await findVisibleText(page, 'Test V2Ray Channel', 15000);
      await findVisibleText(page, '4 کانفیگ از 20 پیام اخیر');
      await findVisibleText(page, 'Online-VLESS-Germany');
      await findVisibleText(page, 'Online-Hy2-Turkey');
      await step('مشاهده لیست ۴ کانفیگ استخراج‌شده');
      await humanPause(page, 1400);

      // تست فیلتر پروتکل VLESS و جستجو در تب ۱
      await step('فیلتر کردن کانفیگ‌ها بر اساس پروتکل VLESS');
      await clickSemanticByText(page, 'VLESS (1)');
      await findVisibleText(page, 'Online-VLESS-Germany');
      await findAbsentText(page, 'Online-Hy2-Turkey');
      await humanPause(page, 1000);

      await step('بازگرداندن فیلتر به حالت همه (4) و تست جستجو');
      await clickSemanticByText(page, 'همه (4)');
      await findVisibleText(page, 'Online-Hy2-Turkey');

      const tab1Search = await getSearchInputLocator(page);
      await highlightTarget(page, tab1Search);
      await tab1Search.click({ force: true });
      if (!IS_HEADLESS) {
        await tab1Search.pressSequentially('Turkey', { delay: 75 });
      } else {
        await tab1Search.fill('Turkey');
      }
      await humanPause(page, 900);
      await findVisibleText(page, 'Online-Hy2-Turkey');
      await findAbsentText(page, 'Online-VLESS-Germany');
      await tab1Search.fill('');
      await humanPause(page, 800);

      // تست دانلود واقعی فایل تکست در کروم
      await step('دانلود فایل تکست (.txt) و بررسی محتوای آن');
      const downloadPromise = page.waitForEvent('download');
      await clickSemanticByText(page, 'دانلود فایل تکست (.txt)');
      const download = await downloadPromise;
      const savedPath = path.join(DOWNLOADS_DIR, download.suggestedFilename());
      await download.saveAs(savedPath);
      const txtContent = fs.readFileSync(savedPath, 'utf-8');
      if (!txtContent.includes('Online-VLESS-Germany') || !txtContent.includes('Online-Hy2-Turkey')) {
        throw new Error('Downloaded .txt file is missing expected configs.');
      }
    }
  );

  await runScenario(
    SECTION_1,
    'سناریو ۱.۲: پاک کردن فیلد و اعتبارسنجی آیدی خالی',
    'کلیک روی دکمه پاک کردن (×) و ارسال فرم با فیلد خالی؛ بررسی نمایش پیام هشدار اعتبارسنجی.',
    's2_online_empty_validation.png',
    async (step) => {
      await step('پاک کردن آیدی کانال از فیلد ورودی');
      await fillActiveInput(page, 'input', '');

      await step('ارسال فرم خالی برای بررسی خطای اعتبارسنجی');
      await clickSemanticByText(page, 'شروع استخراج کانفیگ‌ها');
      await findVisibleText(page, 'لطفاً آیدی چنل تلگرام را وارد کنید.');
    }
  );

  await runScenario(
    SECTION_1,
    'سناریو ۱.۳: خطای چنل ناموجود / خطای ارتباط سرور',
    'وارد کردن آیدی چنل ناموجود و بررسی نمایش کارت خطای «راهنمای رفع مشکل ارتباط».',
    's3_online_error_handling.png',
    async (step) => {
      await step('تایپ آیدی یک کانال ناموجود (not_found_channel)');
      await fillActiveInput(page, 'input', 'not_found_channel', { typeSlowly: true });

      await step('کلیک روی دکمه شروع استخراج برای تست خطای شبکه');
      await clickSemanticByText(page, 'شروع استخراج کانفیگ‌ها');
      await findVisibleText(page, 'راهنمای رفع مشکل ارتباط', 15000);
    }
  );

  // =========================================================================
  // بخش ۲: استخراج آفلاین از متن کپی‌شده (۳ سناریو)
  // =========================================================================
  const SECTION_2 = 'بخش ۲: استخراج آفلاین از متن کپی‌شده';

  const offlineSampleText = [
    'vless://aaaa1111-2222-3333-4444-555555555555@10.0.0.1:443#Offline-VLESS-DE',
    'vless://aaaa1111-2222-3333-4444-555555555555@10.0.0.1:443#Offline-VLESS-DE',
    'vless://bbbb1111-2222-3333-4444-555555555555@10.0.0.4:443#Offline-VLESS-FI',
    'vless://cccc1111-2222-3333-4444-555555555555@10.0.0.5:443#Offline-VLESS-JP',
    'vmess://' + Buffer.from(JSON.stringify({ ps: 'Offline-VMess-UK' })).toString('base64'),
    'vmess://' + Buffer.from(JSON.stringify({ ps: 'Offline-VMess-CA' })).toString('base64'),
    'trojan://secret1@10.0.0.2:443#Offline-Trojan-FR',
    'trojan://secret2@10.0.0.6:443#Offline-Trojan-NL',
    'trojan://secret3@10.0.0.7:443#Offline-Trojan-SE',
    'hy2://u:p@10.0.0.3:443#Offline-Hy2-SG',
    'hy2://u2:p2@10.0.0.8:443#Offline-Hy2-TR',
  ].join('\n');

  await runScenario(
    SECTION_2,
    'سناریو ۲.۱: استخراج چند پروتکل، حذف تکراری و دانلود .txt',
    'سوییچ به تب آفلاین، پیست ۱۱ خط شامل ۱ کانفیگ تکراری، تایید استخراج ۱۰ کانفیگ یکتا و دانلود فایل .txt.',
    's4_offline_success.png',
    async (step) => {
      await step('رفتن به تب استخراج از متن کپی‌شده (آفلاین)');
      await clickSemanticByText(page, 'استخراج از متن کپی‌شده (آفلاین)');

      await step('پیست کردن متن پیام‌ها شامل ۱ کانفیگ تکراری');
      await fillActiveInput(page, 'textarea', offlineSampleText);
      await humanPause(page, 900);

      await step('کلیک روی دکمه استخراج کانفیگ‌ها از متن');
      await clickSemanticByText(page, 'استخراج کانفیگ‌ها از متن');

      await findVisibleText(page, '10 کانفیگ از 1 پیام اخیر');
      await findVisibleText(page, 'Offline-VLESS-DE');
      await findVisibleText(page, 'Offline-VMess-UK');
      await findVisibleText(page, 'Offline-Trojan-FR');
      await humanPause(page, 1100);

      // تست اسکرول روان لیست کانفیگ‌ها روی صفحه تمام‌صفحه
      await step('اسکرول لیست کانفیگ‌ها تا انتها و بررسی پایداری فیلترها');
      await scrollConfigListSmoothly(page, 'Offline-VLESS-DE', [260, 260, 260, 260]);
      await findVisibleText(page, 'Offline-Hy2-TR');
      await scrollConfigListSmoothly(page, 'Offline-Hy2-TR', [-350, -350, -350]);

      await step('دانلود فایل خروجی .txt در مرورگر');
      const downloadPromise = page.waitForEvent('download');
      await clickSemanticByText(page, 'دانلود فایل تکست (.txt)');
      const download = await downloadPromise;
      const savedPath = path.join(DOWNLOADS_DIR, download.suggestedFilename());
      await download.saveAs(savedPath);
      const txtContent = fs.readFileSync(savedPath, 'utf-8');
      if (!txtContent.includes('Offline-Trojan-FR') || !txtContent.includes('Offline-Hy2-TR')) {
        throw new Error('Offline downloaded .txt missing expected configs.');
      }
    }
  );

  await runScenario(
    SECTION_2,
    'سناریو ۲.۲: فیلتر پروتکل TROJAN، جستجو و ثبات اسکرول',
    'انتخاب فیلتر TROJAN، جستجوی سرور مشخص، تست عبارت ناموجود و بررسی ثابت ماندن نوار ابزار هنگام اسکرول و جستجو.',
    's5_offline_filter_search.png',
    async (step) => {
      await step('رفتن به تب آفلاین و استخراج ۱۰ کانفیگ نمونه');
      await clickSemanticByText(page, 'استخراج از متن کپی‌شده (آفلاین)');
      await fillActiveInput(page, 'textarea', offlineSampleText);
      await clickSemanticByText(page, 'استخراج کانفیگ‌ها از متن');

      await step('انتخاب فیلتر پروتکل TROJAN (3)');
      await clickSemanticByText(page, 'TROJAN (3)');
      await findVisibleText(page, 'Offline-Trojan-FR');
      await findVisibleText(page, 'Offline-Trojan-SE');
      await findAbsentText(page, 'Offline-VMess-UK');
      await humanPause(page, 1000);

      // جستجو درون تب فیلترشده TROJAN
      await step('جستجو درون نتایج TROJAN (تایپ NL)');
      const searchInput = await getSearchInputLocator(page);
      await highlightTarget(page, searchInput);
      await searchInput.click({ force: true });
      await humanPause(page, 250);
      if (!IS_HEADLESS) {
        await searchInput.pressSequentially('NL', { delay: 80 });
      } else {
        await searchInput.fill('NL');
      }
      await humanPause(page, 1000);
      await findVisibleText(page, 'Offline-Trojan-NL');
      await findAbsentText(page, 'Offline-Trojan-FR');

      // جستجو برای یک عبارت ناموجود
      await step('تست عبارت ناموجود در فیلد جستجو (no-match-999)');
      await searchInput.fill('');
      if (!IS_HEADLESS) {
        await searchInput.pressSequentially('no-match-999', { delay: 75 });
      } else {
        await searchInput.fill('no-match-999');
      }
      await humanPause(page, 1100);
      await findVisibleText(page, 'هیچ کانفیگی مطابق فیلتر یا جستجوی شما یافت نشد.');

      // پاک کردن جستجو و بازگشت لیست کامل TROJAN بدون پرش اسکرول
      await step('پاک کردن جستجو و بازگشت کامل نتایج TROJAN');
      await searchInput.fill('');
      await humanPause(page, 900);
      await findVisibleText(page, 'Offline-Trojan-FR');
      await findVisibleText(page, 'Offline-Trojan-NL');
      await findVisibleText(page, 'Offline-Trojan-SE');
    }
  );

  await runScenario(
    SECTION_2,
    'سناریو ۲.۳: اعتبارسنجی متن خالی و متن فاقد کانفیگ',
    'ارسال کادر خالی و سپس متن معمولی بدون لینک V2Ray؛ بررسی نمایش پیام‌های خطای مناسب.',
    's6_offline_invalid_text.png',
    async (step) => {
      await step('رفتن به تب آفلاین و کلیک با کادر خالی');
      await clickSemanticByText(page, 'استخراج از متن کپی‌شده (آفلاین)');
      await clickSemanticByText(page, 'استخراج کانفیگ‌ها از متن');
      await findVisibleText(page, 'لطفاً ابتدا متن پیام‌ها یا کانفیگ‌ها را در کادر پیست کنید.');
      await humanPause(page, 1200);

      await step('تایپ متن معمولی بدون هیچ لینک V2Ray');
      await fillActiveInput(page, 'textarea', 'این یک پیام معمولی تلگرام بدون هیچ کانفیگی است.', {
        typeSlowly: true,
      });

      await step('کلیک برای بررسی پیام خطای نبود کانفیگ معتبر');
      await clickSemanticByText(page, 'استخراج کانفیگ‌ها از متن');
      await findVisibleText(page, 'هیچ لینک یا کانفیگ معتبری در متن وارد شده پیدا نشد.');
    }
  );

  const totalDurationMs = Date.now() - suiteStart;
  generateHtmlReport(results, totalDurationMs);
  console.log(`\n📊 Graphical HTML report generated at: ${REPORT_PATH}`);

  if (!IS_HEADLESS) {
    // نمایش گزارش گرافیکی نهایی در همان مرورگر به مدت ۵ ثانیه تا بیننده نتیجه کلی را ببیند
    await page.goto(`file:///${REPORT_PATH.replace(/\\/g, '/')}`, { waitUntil: 'load' });
    await page.waitForTimeout(5000);
  }

  await browser.close();
  server.close();

  const failedCount = results.filter((r) => !r.passed).length;
  console.log(`\nSummary: ${results.length - failedCount}/${results.length} E2E scenarios passed.`);
  process.exit(failedCount > 0 ? 1 : 0);
}

main().catch((err) => {
  console.error('Fatal E2E runner error:', err);
  process.exit(1);
});
