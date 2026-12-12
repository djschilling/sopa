import test from "node:test";
import assert from "node:assert/strict";
import { readChoice, setupAnalytics } from "../src/analytics.ts";

test("only current, unexpired choices apply, with earlier refusals preserved", () => {
  for (const value of [null, "yes", "yes:2000", "v2:yes:", "v2:yes:1000", "v2:yes:9999999999999", "v2:no:900"]) {
    assert.equal(readChoice(value, 1000), null);
  }
  assert.equal(readChoice("no"), "no");
  assert.equal(readChoice("no:1000"), "no");
  assert.equal(readChoice("v2:no:2000", 1000), "no");
  assert.equal(readChoice("v2:yes:2000", 1000), "yes");
});

test("Umami loads once after opt-in and stops sending after withdrawal", t => {
  let choice;
  let loads = 0;
  const browser = { doNotTrack: "0", globalPrivacyControl: false };
  const settings = { focus() {}, dataset: { manage: "Settings", disable: "Disable" } };
  const yes = {}, no = { focus() {} };
  const panel = { querySelector: selector => selector === "[value=no]" ? no : yes };
  const elements = { "#analytics-settings": settings, "#analytics-choice": panel, "#umami-script": { content: "tracker" } };
  const storage = {
    getItem: key => key === "sopa.analytics" ? choice : null,
    setItem: (key, value) => { assert.equal(key, "sopa.analytics"); choice = value; },
    removeItem: key => { assert.equal(key, "sopa.analytics"); choice = null; },
  };
  const doc = {
    querySelector: selector => elements[selector],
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
  assert.equal(panel.hidden, false);
  assert.equal(loads, 0);
  no.onclick();
  assert.equal(panel.hidden, true);
  setupAnalytics();
  assert.equal(panel.hidden, true);
  assert.equal(loads, 0);

  settings.onclick();
  assert.equal(panel.hidden, false);
  yes.onclick();
  assert.equal(loads, 1);
  assert.equal(settings.textContent, "Disable");
  const report = () => window.umamiConfig.beforeSend("event", { page: "/" });
  assert.deepEqual(report(), { page: "/" });
  settings.onclick();
  assert.equal(report(), null);
  assert.equal(settings.textContent, "Settings");
  settings.onclick();
  yes.onclick();
  assert.equal(loads, 1);
  setupAnalytics();
  assert.equal(loads, 2);
  const approved = choice;
  choice = "no";
  assert.equal(report(), null);
  choice = approved;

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
  assert.equal(loads, 2);
});
