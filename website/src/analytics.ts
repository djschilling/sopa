type Properties = Record<string, string | number>;
type Tracker = {
  track(name: string, data: Properties): Promise<void>;
};

declare global {
  interface Window {
    umami?: Tracker;
    umamiConfig?: { beforeSend(type: string, payload: Record<string, unknown>): object | null };
  }
}

const key = "sopa.analytics";
const lifetime = 180 * 24 * 60 * 60 * 1000;
let allowed = false;
let expires = 0;

// The game also runs if the tracker is blocked or the network is offline.
export function track(name: string, data: Properties = {}) {
  if (!allowed || Date.now() >= expires) return;
  window.umami?.track(name, { lang: document.documentElement.lang, ...data })?.catch(() => {});
}

export function setupAnalytics() {
  const panel = document.querySelector<HTMLElement>("#analytics-choice")!;
  const settings = document.querySelector<HTMLButtonElement>("#analytics-settings")!;
  const template = document.querySelector<HTMLTemplateElement>("#analytics-script")!;
  const browser = navigator as Navigator & { globalPrivacyControl?: boolean };
  if (location.hostname !== "sopaapp.com" || browser.globalPrivacyControl || navigator.doNotTrack === "1") return;

  // This also gates automatic performance reports after consent is withdrawn.
  window.umamiConfig = {
    beforeSend(_type, payload) {
      if (!allowed || Date.now() >= expires) return null;
      if (typeof payload.referrer === "string" && payload.referrer) {
        try { payload.referrer = new URL(payload.referrer, location.origin).origin; }
        catch { delete payload.referrer; }
      }
      return payload;
    },
  };

  let loaded = false;
  let fromSettings = false;
  function apply(choice: string | null) {
    const [value, until] = choice?.split(":") ?? [];
    expires = Number(until);
    const valid = (value === "yes" || value === "no") && expires > Date.now();
    allowed = valid && value === "yes";
    panel.hidden = valid;
    settings.setAttribute("aria-expanded", String(!valid));
    settings.textContent = allowed ? settings.dataset.on! : settings.dataset.off!;
    if (allowed && !loaded) {
      loaded = true;
      document.head.append(document.importNode(template.content, true));
    }
  }

  function restore() {
    try { apply(localStorage.getItem(key)); }
    catch { apply(null); }
  }
  restore();
  window.addEventListener("storage", event => {
    if (event.key === key || event.key === null) restore();
  });
  window.addEventListener("pageshow", event => { if (event.persisted) restore(); });

  settings.hidden = false;
  settings.onclick = () => {
    fromSettings = true;
    panel.hidden = false;
    settings.setAttribute("aria-expanded", "true");
    panel.querySelector("button")?.focus({ preventScroll: true });
  };
  panel.querySelectorAll("button").forEach(button => button.onclick = () => {
    const choice = button.value + ":" + (Date.now() + lifetime);
    try { localStorage.setItem(key, choice); } catch { /* This page only. */ }
    apply(choice);
    if (fromSettings) settings.focus({ preventScroll: true });
    fromSettings = false;
  });

  const sections = ["#app", "#anleitung", "#tagesraetsel", "#designs", "#level", "#blitz"];
  document.addEventListener("click", event => {
    const link = event.target instanceof Element && event.target.closest("a");
    if (!link || link.hasAttribute("aria-current")) return;
    if (link.hostname === "testflight.apple.com") track("testflight-open");
    else if (link.hreflang) track("language-switch", { to: link.hreflang });
    else if (link.origin === location.origin && sections.includes(link.hash)) {
      const source = link.closest("[data-section-source]")?.getAttribute("data-section-source") ?? "content";
      track("section-open", { section: link.hash.slice(1), source });
    }
  });
}
