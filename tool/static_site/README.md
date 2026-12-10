# Static site prototype

Renders Lauds and Vespers for a range of days as plain HTML pages: no
JavaScript is needed to read them (a few lines only highlight today on the
index). The style follows aelf-flutter: the Libertinus Serif font, the
LiturgicalSymbols font for ℟ ℣ A/ * †, the beige/red/black palette and the
liturgical colour squares, plus a dark mode via `prefers-color-scheme`.

```bash
dart run tool/static_site/build_site.dart --location lyon --from 2026-12-01 --days 31 --out build/site
```

Output layout:

- `index.html`: the list of days, with each day's colour, celebration and links;
- `YYYY-MM-DD/laudes.html`, `YYYY-MM-DD/vepres.html`: the default office;
- `YYYY-MM-DD/laudes-<slug>.html`: the other possible celebrations (a memorial
  or the weekday, first Vespers…), linked from a "Choisir l'office" box.

Files:

- `build_site.dart`: loops over days and calls `morningDetection`/`morningExport`
  and `vespersDetection`/`vespersExport`;
- `page.dart`: HTML templates (Dart string interpolation);
- `markup.dart`: converts the YAML text markup (`{n}`, `_x_`, `%…%`, `>`,
  `[rubric]`, `R/`, `V/`, `*`, `+`, `^e`) to HTML, after aelf-flutter's
  `YamlTextParser`/`PsalmParser`;
- `web/`: `style.css` and the fonts (SIL OFL), copied as is into the output.

## Screenshots

Desktop:

![Laudes](screenshots/desktop-laudes.png)
![Psalmodie](screenshots/desktop-psalmodie.png)
![Vêpres, mode sombre](screenshots/desktop-vepres-sombre.png)
![Index](screenshots/index.png)

Mobile:

| Laudes (mémoire) | Psalmodie | Vêpres, mode sombre |
|---|---|---|
| ![](screenshots/laudes-memoire.png) | ![](screenshots/psalmodie.png) | ![](screenshots/vepres-sombre.png) |

Regenerate them with Playwright after building the site (Chromium, 1280×800 and 430×900).

`.github/workflows/static-site.yml` builds a window from one week back to about four
months ahead every night and deploys it to GitHub Pages.
