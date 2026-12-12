# SOPA website

Static Astro 5 website at https://sopaapp.com. Use a full monorepo checkout and run commands from `website/`. Use Node 22.13 or newer for the TypeScript tests.

```sh
npm ci
npm run dev
npm run check
npm test
npm run build
npm run preview
```

- The home page includes the introductory board, daily game and theme gallery. Support, about, privacy and terms remain separate static pages.
- Astro components use Tailwind through Vite and shared product styles in `src/styles/global.css`. Fonts are served locally. The WebP images in `public/images/` and `public/images/en/` show level 100 in each language.
- The daily game imports `../ios/SOPA/levels/daily.json` at build time. Day 1 is 2026-01-01 UTC. The catalog repeats in order. The browser computes hints locally and keeps moves in memory. The tests check every puzzle against its target.
- Keep the TestFlight destination in `src/components/Home.astro` in sync with the public beta.

## Languages

German is the default at `/` and English is available at `/en/`. The original English URLs for privacy and terms remain valid for existing app links. Their German translations are under `/de/`. The route pairs in `src/routes.ts` drive the language switch and search metadata. Both versions use the same section IDs. After each build, `tests/languages.mjs` checks the generated links and sitemap.

## Page counts

A small script in `src/analytics.ts` sends one page view per document to the self-hosted Umami API. Only paths in `src/routes.ts` are accepted. Paths are generated when Astro builds the page, so query strings, hashes and referrers stay out of the report. The standard tracker, custom events, performance reporting and visitor IDs are disabled.

Use **Views** by path in Umami. All page views use the same synthetic IP and user agent in the JSON body, so visitor, session, bounce, location, device and time metrics are not meaningful. As with other web requests the real IP and HTTP headers are still visible to the receiving infrastructure. Umami currently uses the supplied fields for session calculation. After an Umami upgrade, verify two different browsers still get the same session ID in the same rotation period. Do not retain response IDs.

The counter is disabled on other hosts, with Do Not Track or Global Privacy Control, when local storage is unavailable or when the user has opted out. The only persisted setting is a voluntary opt-out (`sopa.analytics=no`). Old refusals are honoured. The footer can turn counting back on.

## Deployment

GitHub Pages serves **https://sopaapp.com/** from `djschilling/sopa` using GitHub Actions. Keep the custom domain set on this repository in Settings → Pages, with HTTPS enforced. The production site uses root-relative URLs.

The [Pages workflow](../.github/workflows/deploy.yml) runs after pushes to `master` that change the website, the shared daily catalog or the workflow. It also supports manual runs. It checks out the monorepo, runs the checks and build from `website/` and publishes only `website/dist/`. The standalone website repository and the optional Wrangler configuration are not part of this deployment.
