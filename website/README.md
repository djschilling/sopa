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

## Website analytics

Umami loads only on `sopaapp.com` after opt-in. The footer reopens the choice. The browser remembers it for 180 days. Do Not Track and Global Privacy Control disable the integration. No replay or heatmap script is installed. URL queries and fragments are excluded, and only the origin of the referrer is retained.

- **Performance** shows the metrics supported by each browser (CLS, INP, LCP, FCP and TTFB).
- **Events** include `section-open` (section and source), `language-switch` (destination), `theme-select` (theme) and `testflight-open` (invitation click, not installation). All custom events carry the page language as `lang`.
- For a puzzle funnel, filter `puzzle-start` and `puzzle-solved` by `mode` (`intro` or `daily`). Each counts once per attempt, even after undo. A restart starts a new attempt on the next effective move. The start source is `manual`, `demo` or `hint`. Daily solutions include the star count. `puzzle-hint`, `puzzle-undo` and `puzzle-restart` count actual actions.

## Deployment

GitHub Pages serves **https://sopaapp.com/** from `djschilling/sopa` using GitHub Actions. Keep the custom domain set on this repository in Settings → Pages, with HTTPS enforced. The production site uses root-relative URLs.

The [Pages workflow](../.github/workflows/deploy.yml) runs after pushes to `master` that change the website, the shared daily catalog or the workflow. It also supports manual runs. It checks out the monorepo, runs the checks and build from `website/` and publishes only `website/dist/`. The standalone website repository and the optional Wrangler configuration are not part of this deployment.
