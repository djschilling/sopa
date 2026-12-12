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

    has(`data-path="${path}"`);
    has('id="page-count"');
    assert.doesNotMatch(html, /analytics-choice|umami\.davidschilling\.de\/script\.js|data-umami-event|data-performance=/);
    if (pair === routes.privacy) has('id="umami"');

    // Only the language switch should take visitors to the other language.
    for (const [tag, href] of html.matchAll(/<a\b[^>]*?\shref="(\/[^"]*)"[^>]*>/g)) {
      if (tag.includes("hreflang=")) continue;
      const target = new URL(href, origin).pathname;
      assert.ok(pages.some(page => page[lang] === target), `Unexpected link on ${path}: ${href}`);
    }
  }
}
console.log(`Verified language links on ${pages.length} pairs of pages.`);
