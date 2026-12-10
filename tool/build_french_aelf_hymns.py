#!/usr/bin/env python3
"""Build a reference of hymn IDs from observed AELF France responses.

Supply caches in oldest-first order; the latest observation wins. Cache rows
carry date, office, url, title as "ref", and preferably incipit and author.
Only a unique match within the resolved menu can be recorded.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
import unicodedata
import yaml


def norm(text):
    return re.sub(r'[^a-z0-9]', '', unicodedata.normalize(
        'NFKD', (text or '').casefold().replace('œ', 'oe').replace('æ', 'ae')))


def rows(path):
    if path.suffix == '.json':
        yield from json.loads(path.read_text(encoding='utf-8'))
    else:
        for line in path.read_text(encoding='utf-8').splitlines():
            if line:
                yield json.loads(line)


OFFICES = {'laudes', 'lectures', 'tierce', 'sexte', 'none', 'vepres', 'complies'}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('contexts', type=Path)
    parser.add_argument('observations', type=Path, nargs='+')
    parser.add_argument('--assets', type=Path, default=Path('assets'))
    parser.add_argument('--output', type=Path, default=Path('assets/calendar_data/french_aelf_hymns.json'))
    args = parser.parse_args()
    contexts = {row['date']: row for row in rows(args.contexts)}
    library = {}
    for path in (args.assets / 'hymns').glob('*.yaml'):
        h = yaml.safe_load(path.read_text(encoding='utf-8'))
        if not isinstance(h, dict):
            continue
        content = re.sub(r'\[rubric\].*?\[/rubric\]', '', h.get('content') or '', flags=re.S)
        # Compare printed letters, not punctuation, apostrophes, or line breaks.
        library[path.stem] = (norm(h.get('title')), norm(content), norm(h.get('author')))

    options = {}
    for file in args.observations:
        for row in rows(file):
            date = row.get('date', '')
            office = row.get('office', '')
            if office not in OFFICES or not re.fullmatch(r'\d{4}-\d{2}-\d{2}', date):
                continue
            if row.get('url') not in {
                f'https://api.aelf.org/v1/{office}/{date}/france',
                f'https://www.aelf.org/{date}/france/{office}',
            } or row.get('error'):
                continue
            options[date, office] = row

    output = defaultdict(dict)
    counts = Counter()
    for (date, office), row in sorted(options.items()):
        title = norm(row.get('ref'))
        incipit = norm(row.get('incipit'))
        author = norm(row.get('auteur') or row.get('author'))
        context = contexts.get(date, {}).get(office)
        if not title or context is None:
            counts['aucun texte ou contexte vérifiable'] += 1
            continue
        codes = list(dict.fromkeys(context[-1]))
        matches = {}
        for code in codes:
            if code not in library:
                continue
            t, body, who = library[code]
            exact = t == title or (len(title) >= 16 and body.startswith(title))
            words = len(incipit) >= 22 and body.startswith(incipit)
            if exact or words:
                matches[code] = (int(words), int(exact), int(bool(author and author in who)))
        if not matches:
            counts['hymne absente du menu'] += 1
            continue
        best = [code for code, rank in matches.items() if rank == max(matches.values())]
        if len(best) != 1:
            counts['hymne ambiguë'] += 1
            continue
        code = best[0]
        output[date][office] = [*context[:-1], code]
        counts['ordre déjà correct' if codes.index(code) == 0 else 'hymne remontée'] += 1

    with args.output.open('w', encoding='utf-8') as f:
        f.write('{\n')
        rows_out = [json.dumps(date) + ':' + json.dumps(day, separators=(',', ':'))
                    for date, day in sorted(output.items())]
        f.write(',\n'.join('  '+row for row in rows_out) + '\n}\n')
    print(f'{len(output)} jours ; {sum(map(len,output.values()))} offices identifiés')
    print(dict(counts))


if __name__ == '__main__':
    main()
