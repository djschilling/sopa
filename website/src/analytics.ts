const preference = "sopa.analytics";

export function setupAnalytics() {
  const browser = navigator as Navigator & { globalPrivacyControl?: boolean };
  if (location.hostname !== "sopaapp.com" || browser.globalPrivacyControl || navigator.doNotTrack === "1") return;

  // Honour both the original consent banner's "no:<expiry>" and the newer "no".
  const optedOut = () => localStorage.getItem(preference)?.split(":")[0] === "no";
  const button = document.querySelector<HTMLButtonElement>("#analytics-opt-out");
  try {
    if (localStorage.getItem("umami.disabled")) return;
    if (button) {
      const update = () => {
        button.textContent = optedOut() ? button.dataset.enable! : button.dataset.disable!;
      };
      update();
      button.hidden = false;
      window.addEventListener("storage", update);
      window.addEventListener("pageshow", update);
      button.onclick = () => {
        try {
          if (optedOut()) localStorage.removeItem(preference);
          else localStorage.setItem(preference, "no");
          update();
        } catch {
          button.textContent = button.dataset.unavailable!;
          button.disabled = true;
        }
      };
    }
    if (optedOut()) return;
  } catch {
    // When storage is unavailable, we cannot verify the opt-out.
    return;
  }

  const template = document.querySelector<HTMLTemplateElement>("#umami-script")!;
  document.head.append(document.importNode(template.content, true));
}
