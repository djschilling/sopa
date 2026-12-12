import { routes } from "./routes.ts";

const host = "sopaapp.com";
const choiceKey = "sopa.analytics";
const paths: string[] = Object.values(routes).flatMap(pair => [pair.de, pair.en]);

// Keep the event identical for all visitors to the same static page.
// Umami uses these constant inputs instead of request headers for its session hash.
export function pageView(path: string) {
  if (!paths.includes(path)) return;
  return {
    type: "event",
    payload: {
      website: "357d8091-29b9-4f3d-9138-cc2717817549",
      hostname: host,
      url: path,
      ip: "0.0.0.0",
      userAgent: "Mozilla/5.0 (SOPA; aggregate page counts) SOPA/1.0",
    },
  };
}

export function setupAnalytics(button: HTMLButtonElement) {
  if (location.hostname !== host) return;
  const browser = navigator as Navigator & { globalPrivacyControl?: boolean };
  if (browser.globalPrivacyControl || navigator.doNotTrack === "1") return;

  // No default write. Also respect refusals saved by the old consent prompt.
  function optedOut() {
    try {
      return localStorage.getItem(choiceKey)?.split(":")[0] === "no";
    } catch {
      return true;
    }
  }

  function updateButton() {
    button.textContent = optedOut() ? button.dataset.enable! : button.dataset.disable!;
  }
  updateButton();
  button.hidden = false;
  window.addEventListener("storage", updateButton);
  window.addEventListener("pageshow", updateButton);
  button.onclick = () => {
    try {
      if (optedOut()) localStorage.removeItem(choiceKey);
      else localStorage.setItem(choiceKey, "no");
      updateButton();
    } catch {
      button.textContent = button.dataset.unavailable!;
      button.disabled = true;
    }
  };

  function count() {
    if (optedOut()) return;
    const event = pageView(button.dataset.path!);
    if (!event) return;
    void fetch("https://umami.davidschilling.de/api/send", {
      method: "POST",
      credentials: "omit",
      referrerPolicy: "no-referrer",
      cache: "no-store",
      redirect: "error",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(event),
    }).catch(() => { /* An unavailable counter must never affect the game. */ });
  }

  if ("prerendering" in document && document.prerendering) {
    document.addEventListener("prerenderingchange", count, { once: true });
  } else {
    count();
  }
}
