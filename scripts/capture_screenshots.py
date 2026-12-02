"""Capture web screenshots of the UI demo (sample data, no backend).

Serves the built web app and drives it with Playwright:

    flutter build web --release --no-wasm-dry-run
    python scripts/capture_screenshots.py --out docs/screenshots

Needs: pip install playwright && python -m playwright install chromium
"""
import argparse
import asyncio
import socket
import subprocess
import sys
import time
from pathlib import Path

from playwright.async_api import async_playwright

ROOT = Path(__file__).resolve().parent.parent
Q_EN = "How does sleep affect memory consolidation?"
GIBBERISH = "zzzzqqqq xxxxyyyy"
BOX = "موضوع بحثك أو سؤالك"


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def wait_port(port, timeout=30):
    end = time.time() + timeout
    while time.time() < end:
        with socket.socket() as s:
            if s.connect_ex(("127.0.0.1", port)) == 0:
                return True
        time.sleep(0.3)
    return False


async def nudge(page):
    await page.evaluate(
        "() => { const el = document.querySelector("
        "'flt-semantics-placeholder'); if (el) el.click(); }"
    )


async def button(page, name, timeout=60, scroll=False):
    """Wait for a button's accessibility node; scroll down if it is offscreen."""
    loc = page.get_by_role("button", name=name).first
    end = time.time() + timeout
    tries = 0
    while time.time() < end:
        if await loc.count():
            if scroll and tries >= 2:
                await page.mouse.wheel(0, -20000)
            return loc
        await nudge(page)
        if scroll and tries >= 2:
            v = page.viewport_size
            await page.mouse.move(v["width"] / 2, v["height"] / 2)
            await page.mouse.wheel(0, v["height"] * 0.6)
        tries += 1
        await page.wait_for_timeout(1000)
    raise TimeoutError(f"button not found: {name}")


async def fresh(browser, web_url, width, height, scale=1):
    page = await browser.new_page(
        viewport={"width": width, "height": height}, device_scale_factor=scale
    )
    await page.goto(web_url, wait_until="networkidle")
    await page.wait_for_selector("flt-glass-pane, flutter-view", timeout=60000)
    await page.wait_for_timeout(4000)
    await nudge(page)
    await page.wait_for_timeout(1500)
    return page


async def ask(page, question):
    await page.get_by_role("textbox", name=BOX).fill(question)
    await (await button(page, "ابحث")).click()


async def capture(web_url, out):
    async with async_playwright() as pw:
        try:
            browser = await pw.chromium.launch(
                channel="chrome", headless=True, args=["--no-sandbox"]
            )
        except Exception:
            browser = await pw.chromium.launch(headless=True, args=["--no-sandbox"])

        # 1. Phone, Arabic, light: home with the sample library.
        p = await fresh(browser, web_url, 390, 844, 2)
        await button(p, "رفع PDF")
        await p.screenshot(path=str(out / "01-phone-ar-home.png"))
        await p.close()

        # 2. Phone, English, light: results.
        p = await fresh(browser, web_url, 390, 844, 2)
        await ask(p, Q_EN)
        await button(p, "فتح الاقتباس", scroll=True)
        await (await button(p, "English")).click()
        await p.wait_for_timeout(1500)
        await p.screenshot(path=str(out / "02-phone-en-results.png"))
        await p.close()

        # 3. Wide, Arabic, light: results.
        p = await fresh(browser, web_url, 1280, 900)
        await ask(p, Q_EN)
        await button(p, "فتح الاقتباس", scroll=True)
        await p.wait_for_timeout(1500)
        await p.screenshot(path=str(out / "03-results-wide-ar.png"))
        await p.close()

        # 4. Wide, English, dark: results.
        p = await fresh(browser, web_url, 1280, 900)
        await ask(p, Q_EN)
        await button(p, "فتح الاقتباس", scroll=True)
        await (await button(p, "الوضع الداكن")).click()
        await p.wait_for_timeout(1000)
        await (await button(p, "English")).click()
        await p.wait_for_timeout(1500)
        await p.screenshot(path=str(out / "04-dark-en-results.png"))
        await p.close()

        # 5. Tablet portrait, English, light: results.
        p = await fresh(browser, web_url, 768, 1024)
        await ask(p, Q_EN)
        await button(p, "فتح الاقتباس", scroll=True)
        await (await button(p, "English")).click()
        await p.wait_for_timeout(1500)
        await p.screenshot(path=str(out / "05-tablet-en-results.png"))
        await p.close()

        # 6. Wide, Arabic, light: polite error when nothing matches.
        p = await fresh(browser, web_url, 1280, 900)
        await ask(p, GIBBERISH)
        await p.wait_for_timeout(3500)
        await p.screenshot(path=str(out / "06-error-ar.png"))
        await p.close()
        await browser.close()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(ROOT / "docs" / "screenshots"))
    ap.add_argument("--web-dir", default=str(ROOT / "build" / "web"))
    args = ap.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    if not (Path(args.web_dir) / "index.html").exists():
        sys.exit(f"web build not found at {args.web_dir}; run flutter build web first")
    port = free_port()
    web = subprocess.Popen(
        [sys.executable, "-m", "http.server", str(port), "--bind", "127.0.0.1",
         "--directory", args.web_dir],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    try:
        if not wait_port(port):
            sys.exit("web server did not start")
        asyncio.run(capture(f"http://127.0.0.1:{port}", out))
        print(f"screenshots saved to {out}")
    finally:
        web.terminate()


if __name__ == "__main__":
    main()
