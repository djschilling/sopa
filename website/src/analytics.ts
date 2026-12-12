const key = "sopa.analytics";
const lifetime = 180 * 24 * 60 * 60 * 1000;
type Choice = "yes" | "no";

declare global {
  interface Window {
    umamiConfig?: { beforeSend(type: string, payload: object): object | null };
  }
}

export function readChoice(value: string | null, now = Date.now()): Choice | null {
  // Retain earlier refusals. Older approvals covered a different tracker configuration.
  if (value === "no" || value?.startsWith("no:")) return "no";
  const match = /^v2:(yes|no):(\d+)$/.exec(value ?? "");
  if (!match) return null;
  const expires = Number(match[2]);
  if (expires <= now || expires > now + lifetime) return null;
  return match[1] === "yes" ? "yes" : "no";
}

export function setupAnalytics() {
  const browser = navigator as Navigator & { globalPrivacyControl?: boolean };
  if (location.hostname !== "sopaapp.com" || browser.globalPrivacyControl || navigator.doNotTrack === "1") return;

  const panel = document.querySelector<HTMLElement>("#analytics-choice")!;
  const settings = document.querySelector<HTMLButtonElement>("#analytics-settings")!;
  const decline = panel.querySelector<HTMLButtonElement>("[value=no]")!;
  const allow = panel.querySelector<HTMLButtonElement>("[value=yes]")!;
  let loaded = false;
  let fromFooter = false;
  let blocked = false;

  function choice() {
    try {
      if (blocked || localStorage.getItem("umami.disabled")) return "blocked";
      return readChoice(localStorage.getItem(key));
    } catch {
      return "blocked";
    }
  }

  // Recheck before every request, including after withdrawal in a different tab.
  window.umamiConfig = {
    beforeSend: (_, payload) => choice() === "yes" ? payload : null,
  };

  function update() {
    const current = choice();
    panel.hidden = current !== null;
    settings.hidden = current === "blocked";
    settings.textContent = current === "yes" ? settings.dataset.disable! : settings.dataset.manage!;
    if (current === "yes" && !loaded) {
      loaded = true;
      const template = document.querySelector<HTMLTemplateElement>("#umami-script")!;
      document.head.append(document.importNode(template.content, true));
    }
  }

  function save(value: Choice) {
    try {
      localStorage.setItem(key, `v2:${value}:${Date.now() + lifetime}`);
    } catch {
      // If the choice cannot be saved, keep analytics off.
      blocked = true;
      try { localStorage.removeItem(key); } catch { /* Storage is disabled. */ }
    }
    update();
    if (fromFooter) settings.focus({ preventScroll: true });
    fromFooter = false;
  }

  allow.onclick = () => save("yes");
  decline.onclick = () => save("no");
  settings.onclick = () => {
    if (choice() === "yes") return save("no");
    fromFooter = true;
    panel.hidden = false;
    decline.focus();
  };
  window.addEventListener("storage", event => {
    if (!event.key || event.key === key || event.key === "umami.disabled") update();
  });
  window.addEventListener("pageshow", event => { if (event.persisted) update(); });
  update();
}
