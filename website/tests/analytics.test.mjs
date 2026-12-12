import test from "node:test";
import assert from "node:assert/strict";
import { pageView, setupAnalytics } from "../src/analytics.ts";
import { routes } from "../src/routes.ts";

test("the only variable in the Umami report is a prebuilt path", () => {
  for (const path of Object.values(routes).flatMap(Object.values)) {
    assert.deepEqual(pageView(path), {
      type: "event",
      payload: {
        website: "357d8091-29b9-4f3d-9138-cc2717817549",
        hostname: "sopaapp.com",
        url: path,
        ip: "0.0.0.0",
        userAgent: "Mozilla/5.0 (SOPA; aggregate page counts) SOPA/1.0",
      },
    });
  }
  for (const path of ["/?name=Alice", "/en/#app", "/private/", "https://example.com/"]) {
    assert.equal(pageView(path), undefined);
  }
});

test("respects browser privacy settings and opt-outs without default storage writes", t => {
  const calls = [];
  let choice;
  const browser = { doNotTrack: "0", globalPrivacyControl: false };
  const button = { dataset: { path: "/en/" } };
  const storage = {
    getItem: () => choice,
    setItem: (key, value) => { assert.equal(key, "sopa.analytics"); choice = value; },
    removeItem: () => { choice = null; },
  };
  const globals = {
    navigator: browser, location: { hostname: "sopaapp.com" }, localStorage: storage,
    document: {}, window: new EventTarget(),
    fetch: async (url, opts) => { calls.push({url, opts}); },
  };
  for (const [name, value] of Object.entries(globals)) {
    const original = Object.getOwnPropertyDescriptor(globalThis, name);
    Object.defineProperty(globalThis, name, { value, configurable: true });
    t.after(() => {
      if (original) Object.defineProperty(globalThis, name, original);
      else delete globalThis[name];
    });
  }

  setupAnalytics(button);
  assert.equal(choice, undefined);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].url, "https://umami.davidschilling.de/api/send");
  assert.equal(calls[0].opts.credentials, "omit");
  assert.equal(calls[0].opts.referrerPolicy, "no-referrer");
  assert.deepEqual(JSON.parse(calls[0].opts.body), pageView("/en/"));

  button.onclick();
  assert.equal(choice, "no");
  setupAnalytics(button);
  choice = "no:1800000000000";
  setupAnalytics(button);
  button.onclick();
  assert.equal(choice, null);
  browser.doNotTrack = "1";
  setupAnalytics(button);
  browser.doNotTrack = "0";
  browser.globalPrivacyControl = true;
  setupAnalytics(button);
  browser.globalPrivacyControl = false;
  storage.getItem = () => { throw new Error("storage denied"); };
  setupAnalytics(button);
  assert.equal(calls.length, 1);
});
