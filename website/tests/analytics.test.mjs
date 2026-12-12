import test from "node:test";
import assert from "node:assert/strict";
import { setupAnalytics } from "../src/analytics.ts";

test("loads Umami by default, respecting opt-outs and browser privacy settings", t => {
  let choice;
  let loads = 0;
  let privacyPage = false;
  const browser = { doNotTrack: "0", globalPrivacyControl: false };
  const button = { dataset: { enable: "Enable", disable: "Disable" } };
  const storage = {
    getItem: key => key === "sopa.analytics" ? choice : null,
    setItem: (key, value) => { assert.equal(key, "sopa.analytics"); choice = value; },
    removeItem: key => { assert.equal(key, "sopa.analytics"); choice = null; },
  };
  const doc = {
    querySelector: selector => selector === "#umami-script" ? { content: "tracker" } : privacyPage ? button : null,
    importNode: node => node,
    head: { append(node) { assert.equal(node, "tracker"); loads++; } },
  };
  const globals = {
    navigator: browser, location: { hostname: "sopaapp.com" }, localStorage: storage,
    document: doc, window: new EventTarget(),
  };
  for (const [name, value] of Object.entries(globals)) {
    const original = Object.getOwnPropertyDescriptor(globalThis, name);
    Object.defineProperty(globalThis, name, { value, configurable: true });
    t.after(() => {
      if (original) Object.defineProperty(globalThis, name, original);
      else delete globalThis[name];
    });
  }

  setupAnalytics();
  assert.equal(choice, undefined);
  assert.equal(loads, 1);
  privacyPage = true;
  setupAnalytics();
  assert.equal(button.textContent, "Disable");
  assert.equal(loads, 2);
  button.onclick();
  assert.equal(choice, "no");
  assert.equal(button.textContent, "Enable");
  setupAnalytics();
  choice = "no:1800000000000";
  setupAnalytics();
  assert.equal(loads, 2);
  button.onclick();
  assert.equal(choice, null);
  setupAnalytics();
  assert.equal(loads, 3);

  location.hostname = "localhost";
  setupAnalytics();
  location.hostname = "sopaapp.com";
  browser.doNotTrack = "1";
  setupAnalytics();
  browser.doNotTrack = "0";
  browser.globalPrivacyControl = true;
  setupAnalytics();
  browser.globalPrivacyControl = false;
  storage.getItem = () => { throw new Error("storage denied"); };
  setupAnalytics();
  assert.equal(loads, 3);
});
