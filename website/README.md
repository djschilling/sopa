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
- Astro components use Tailwind through Vite and shared product styles in `src/styles/global.css`. Fonts are served locally. The six WebP images in `public/images/` show the iOS app at level 100.
- The daily game imports `../ios/SOPA/levels/daily.json` at build time. Day 1 is 2026-01-01 UTC. The catalog repeats in order. The browser computes hints locally and keeps moves in memory. The tests check every puzzle against its target.
- Keep the TestFlight destination in `src/pages/index.astro` in sync with the public beta. Update the Android availability note in `src/pages/support.astro` when a working Play listing is available.
- The GitHub Pages workflow builds `dist/` on website changes pushed to master. The optional Wrangler configuration also publishes `dist/`. Use the repository root as the build context so the shared iOS catalog is available.
