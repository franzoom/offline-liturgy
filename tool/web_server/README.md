# Web server

Renders Lauds and Vespers on demand, for any place of the app's picker and any
day (1970–2100). Everything liturgical is computed by `offline_liturgy`; the
server only routes requests, renders the package's exports with the HTML
templates of `tool/static_site/`, and caches the result.

```bash
dart run tool/web_server/server.dart --port 8080      # from the repository root
dart run tool/web_server/server.dart --root /srv/offline-liturgy --host 127.0.0.1 --port 8080
```

`--root` is the directory holding `assets/` and `tool/`. The server listens on
127.0.0.1 by default: put a reverse proxy (HTTPS, gzip) in front of it.

| URL | |
|---|---|
| `/` | place chooser |
| `/lieux/YYYY-MM-DD/laudes` | place chooser, keeping the day and the office |
| `/<place>` | redirects to today's office (Lauds before 15:00, Vespers after, Paris time) |
| `/<place>/YYYY-MM-DD` | redirects to that day's Lauds |
| `/<place>/YYYY-MM-DD/laudes` or `/vepres` | the office |
| `/healthz` | `ok`, for monitoring |

Simple mode: one page per office and day, the default celebration only (no
choice between memorials). Places are the ids of `LiturgyData.locationTree`
(the app's picker); anything else is a 404, as is any date that is not a real
`YYYY-MM-DD`.

Caches (in memory): calendars per place, and the last 1500 rendered pages;
pages are sent with `Cache-Control: public, max-age=3600`. Data is read at
start-up, so an update of the YAML files needs a restart.

Test: `dart test test/web_server_test.dart`.
