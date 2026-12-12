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

The shared layout loads the standard self-hosted Umami script on `sopaapp.com` only after explicit consent. It counts ordinary page views and sessions with the original website ID. URL queries and fragments are excluded. There are no custom gameplay events, Web Vitals, replay or error collection.

The tracker is skipped on other hosts, with Do Not Track or Global Privacy Control, with unavailable storage and for existing opt-outs. The footer lets visitors revoke consent in one click or reopen the choice. Decisions are stored for 180 days as `sopa.analytics=v2:yes|no:<expiry>`. Older approvals are ignored. A before-send hook checks permission again for every report, including after revocation in another tab.

## Deployment

GitHub Pages serves **https://sopaapp.com/** from `djschilling/sopa` using GitHub Actions. Keep the custom domain set on this repository in Settings → Pages, with HTTPS enforced. The production site uses root-relative URLs.

The [Pages workflow](../.github/workflows/deploy.yml) runs after pushes to `master` that change the website, the shared daily catalog or the workflow. It also supports manual runs. It checks out the monorepo, runs the checks and build from `website/` and publishes only `website/dist/`. The standalone website repository and the optional Wrangler configuration are not part of this deployment.
