#!/usr/bin/env python3
"""Observe AELF France office IDs using already available local hymn entries.

No scores, audio, or hymn texts are stored. This is maintainer tooling, never
run by the app or CI. Use --date-range and --offices for a focused refresh,
and allow time between requests. Abort after a site access/rate limit denial.
"""
import argparse
import datetime
import html
import json
import pathlib
import re
import time
import unicodedata
import urllib.error
import urllib.request

import yaml

OFFICES = {"laudes", "lectures", "vepres", "tierce", "sexte", "none", "complies"}


def norm(text):
    return re.sub(
        r"[^a-z0-9]", "",
        unicodedata.normalize("NFKD", (text or "").casefold().replace("œ", "oe").replace("æ", "ae")),
    )


def library(path):
    result = {}
    for p in path.glob("*.yaml"):
        hymn = yaml.safe_load(p.read_text(encoding="utf-8"))
        if not isinstance(hymn, dict) or "title" not in hymn:
            continue
        body = re.sub(r"\[rubric\].*?\[/rubric\]", "", hymn.get("content") or "", flags=re.S)
        result[p.stem] = norm(hymn["title"]), norm(body), norm(hymn.get("author"))
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("contexts", type=pathlib.Path)
    parser.add_argument("output", type=pathlib.Path)
    parser.add_argument("--date-range", nargs=2, required=True, metavar=("FROM", "TO"))
    parser.add_argument("--offices", nargs="+", choices=sorted(OFFICES), default=sorted(OFFICES))
    parser.add_argument("--hymns", type=pathlib.Path, default=pathlib.Path("assets/hymns"))
    parser.add_argument("--interval", type=float, default=1.0)
    args = parser.parse_args()
    start, end = map(datetime.date.fromisoformat, args.date_range)
    if end < start:
        parser.error("date range reversed")
    libs = library(args.hymns)
    prior = set()
    if args.output.exists():
        prior = {(r["date"], r["office"]) for l in args.output.read_text().splitlines() if (r := json.loads(l))}
    with args.output.open("a", encoding="utf-8") as out:
        for line in args.contexts.read_text().splitlines():
            row = json.loads(line)
            date = row["date"]
            if not start <= datetime.date.fromisoformat(date) <= end:
                continue
            for office in args.offices:
                ctx = row.get(office)
                if ctx is None or len(ctx[-1]) < 2 or (date, office) in prior:
                    continue
                result = dict(date=date, office=office, season=ctx[6])
                url = f"https://api.aelf.org/v1/{office}/{date}/france"
                try:
                    req = urllib.request.Request(url, headers={"User-Agent": "AELF compatibility audit (hymn identifiers only)"})
                    with urllib.request.urlopen(req, timeout=15) as response:
                        data = json.load(response)
                    hymn = data.get(office, {}).get("hymne", {}) or {}
                    title, author = norm(hymn.get("titre")), norm(hymn.get("auteur"))
                    text = norm(html.unescape(re.sub(r"<[^>]+>", "", hymn.get("texte") or "")))
                    matches = {}
                    for code in dict.fromkeys(ctx[-1]):
                        if code not in libs:
                            continue
                        t, b, a = libs[code]
                        named = bool(title and (t == title or len(title) >= 16 and b.startswith(title)))
                        incipit = bool(len(text) >= 22 and b.startswith(text[:60]))
                        if named or incipit:
                            matches[code] = int(incipit), int(named), int(bool(author and author in a))
                    if matches:
                        best = [i for i, score in matches.items() if score == max(matches.values())]
                        if len(best) == 1:
                            result.update(context=ctx[:-1], expected=best[0], native=ctx[-1][0], match="unique")
                        else:
                            result.update(match="ambiguous", candidates=best)
                    else:
                        result.update(match="missing", title=hymn.get("titre"))
                except urllib.error.HTTPError as e:
                    result.update(match="error", error=f"HTTP {e.code}")
                    if e.code in (403, 429):
                        print(f"Rate/access denial: {e.code}. Stop.")
                        return
                except (OSError, ValueError) as e:
                    result.update(match="error", error=type(e).__name__)
                out.write(json.dumps(result, ensure_ascii=False) + "\n")
                out.flush()
                time.sleep(max(args.interval, 0.85))


if __name__ == "__main__":
    main()
