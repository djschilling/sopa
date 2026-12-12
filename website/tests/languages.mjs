import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { routes } from "../src/routes.ts";

const origin = "https://sopaapp.com";
const sitemap = readFileSync("dist/sitemap-0.xml", "utf8");
const pages = Object.values(routes);
for (const pair of pages) {
  for (const [lang, path] of Object.entries(pair)) {
    const html = readFileSync(`dist${path}index.html`, "utf8");
    const has = (text) => assert.ok(html.includes(text), `${path} is missing ${text}`);
    assert.ok(sitemap.includes(`<loc>${origin}${path}</loc>`), `Missing from sitemap: ${path}`);
    has(`<html lang="${lang}">`);
    has(`rel="canonical" href="${origin}${path}"`);
    for (const [language, target] of Object.entries(pair)) {
      has(`rel="alternate" hreflang="${language}" href="${origin}${target}"`);
      has(`href="${target}" lang="${language}" hreflang="${language}"`);
    }

    const tracker = html.match(/<template id="umami-script">([\s\S]*?)<\/template>/)?.[1];
    assert.ok(tracker?.includes('src="https://umami.davidschilling.de/script.js"'), path);
    assert.ok(tracker.includes('data-website-id="357d8091-29b9-4f3d-9138-cc2717817549"'), path);
    for (const option of ["exclude-search", "exclude-hash", "do-not-track"]) {
      assert.ok(tracker.includes(`data-${option}="true"`), path);
    }
    assert.doesNotMatch(html.replace(tracker, ""), /umami\.davidschilling\.de\/script\.js|analytics-opt-out|page-count|data-umami-event|umami\.davidschilling\.de\/api\/send/);
    has('id="analytics-settings"');
    const panel = html.match(/<aside id="analytics-choice"[^>]*>([\s\S]*?)<\/aside>/)?.[1];
    assert.ok(panel?.includes('value="no"') && panel.includes('value="yes"'), path);
    assert.ok(panel.includes(`href="${routes.privacy[lang]}#web-analytics"`), path);
    if (pair === routes.privacy) has('id="web-analytics"');

    // Only the language switch should take visitors to the other language.
    for (const [tag, href] of html.matchAll(/<a\b[^>]*?\shref="(\/[^"]*)"[^>]*>/g)) {
      if (tag.includes("hreflang=")) continue;
      const target = new URL(href, origin).pathname;
      assert.ok(pages.some(page => page[lang] === target), `Unexpected link on ${path}: ${href}`);
    }
  }
}
console.log(`Verified language links on ${pages.length} pairs of pages.`);
