export type Language = "de" | "en";

// Keep existing URLs in their original language, including the Play Store privacy link.
export const routes = {
  home:    { de: "/",          en: "/en/" },
  support: { de: "/support/",  en: "/en/support/" },
  about:   { de: "/about-us/", en: "/en/about-us/" },
  privacy: { de: "/de/privacy/", en: "/privacy/" },
  terms:   { de: "/de/terms/", en: "/terms/" },
} as const;
export type Page = keyof typeof routes;
