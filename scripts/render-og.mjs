import { readFile } from "node:fs/promises";
import { chromium } from "playwright";

// Renders website/media/og-whisper-studio.png (1200×630) in the website's design:
// neutral graphite, Instrument Sans and Figtree, and the real transcript screenshot.
const [mark, studio, display, body] = await Promise.all([
  readFile("website/media/mark.svg", "base64"),
  readFile("website/media/app-transcript.webp", "base64"),
  readFile("website/fonts/instrument-sans-latin.woff2", "base64"),
  readFile("website/fonts/figtree-latin.woff2", "base64"),
]);

const browser = await chromium.launch();
const page = await browser.newPage({
  viewport: { width: 1200, height: 630 },
  deviceScaleFactor: 1,
});

await page.setContent(`
  <!doctype html>
  <html lang="en">
    <head>
      <meta charset="utf-8" />
      <style>
        @font-face {
          font-family: "Instrument Sans";
          src: url(data:font/woff2;base64,${display}) format("woff2");
          font-weight: 400 600;
        }
        @font-face {
          font-family: "Figtree";
          src: url(data:font/woff2;base64,${body}) format("woff2");
          font-weight: 400 600;
        }
        :root {
          --paper: #141416;
          --line: #2a2a2e;
          --ink: #ececee;
          --ink-2: #a1a1a6;
          --hover: #242428;
        }
        * { box-sizing: border-box; }
        html, body { width: 1200px; height: 630px; margin: 0; overflow: hidden; }
        body {
          position: relative;
          background: var(--paper);
          color: var(--ink);
          font-family: "Figtree", sans-serif;
          -webkit-font-smoothing: antialiased;
        }
        .copy {
          position: absolute;
          top: 72px;
          left: 72px;
          width: 470px;
        }
        .wordmark {
          display: flex;
          align-items: center;
          gap: 12px;
          font: 500 26px/1 "Instrument Sans", sans-serif;
          letter-spacing: -0.3px;
        }
        .wordmark img { width: 40px; height: 40px; border-radius: 10px; }
        h1 {
          margin: 92px 0 22px;
          font: 500 64px/1.04 "Instrument Sans", sans-serif;
          letter-spacing: -1.6px;
        }
        p {
          margin: 0;
          color: var(--ink-2);
          font-size: 21px;
          line-height: 1.45;
        }
        .pill {
          display: inline-flex;
          align-items: center;
          gap: 8px;
          margin-top: 30px;
          padding: 9px 14px;
          border-radius: 999px;
          background: var(--hover);
          color: var(--ink-2);
          font-size: 15px;
          font-weight: 500;
        }
        .pill svg { width: 15px; height: 15px; }
        .shot {
          position: absolute;
          top: 96px;
          left: 586px;
          width: 920px;
          border: 1px solid var(--line);
          border-radius: 16px;
          box-shadow: 0 40px 90px -10px rgb(0 0 0 / 0.8);
        }
      </style>
    </head>
    <body>
      <section class="copy">
        <div class="wordmark">
          <img src="data:image/svg+xml;base64,${mark}" alt="" />Whisper Studio
        </div>
        <h1>Private transcription for your Mac.</h1>
        <p>Record meetings or import audio and video. Nothing uploaded unless you choose to.</p>
        <div class="pill">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">
            <rect x="4.5" y="10.5" width="15" height="10" rx="2.5" /><path d="M8 10.5V7.5a4 4 0 0 1 8 0v3" />
          </svg>
          Runs on Apple silicon, works offline
        </div>
      </section>
      <img class="shot" src="data:image/webp;base64,${studio}" alt="" />
    </body>
  </html>
`);

await page.evaluate(() => document.fonts.ready);
await page.screenshot({
  path: "website/media/og-whisper-studio.png",
  type: "png",
});
await browser.close();
