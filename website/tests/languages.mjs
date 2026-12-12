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

    // Astro must keep the entire tracker inert until the visitor opts in.
    const tracker = html.match(/<template id="analytics-script">([\s\S]*?)<\/template>/)?.[1];
    assert.ok(tracker?.includes('src="https://umami.davidschilling.de/script.js"'), path);
    assert.ok(tracker.includes('data-performance="true"'), path);
    assert.ok(!html.replace(tracker, "").includes("umami.davidschilling.de/script.js"), path);
    const choice = html.match(/<aside id="analytics-choice"[^>]*>([\s\S]*?)<\/aside>/)?.[1];
    assert.ok(choice?.includes('value="no"') && choice.includes('value="yes"'), path);
    assert.ok(choice.includes(`href="${routes.privacy[lang]}#umami"`), path);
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
