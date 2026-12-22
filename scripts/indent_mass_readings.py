#!/usr/bin/env python3
"""
indent_mass_readings.py — Turns the leading indentation of mass readings
(readingParts READING_1 / READING_2 / GOSPEL; not PSALM nor ALLELUIA)
into '>' markers.

Each text is classified from where its lines are shifted right relative to
the previous line (after a sentence end vs inside a sentence):
  A  real sense-line layout: kept at its minimal level (base / base+1);
     only a period forces a sentence start, after '?' or '!' the source
     indentation decides (question/answer lines).
  B  leading space = AELF verse marker: recomputed, sentence start without
     '>', continuation lines '>'.
  C  no leading space at all: only the quote rule applies.
Quote rule (A, B, C): a line starting with « “ or % (biblical citation) opens
an indented quote when the previous line ends with ':', when it continues a
displayed quote closed on the previous line, or when its closing mark ends a
line. A quote nested in another one gets '>>'. In case B every line of a quote
gets the quote level only.

Skipped: texts already containing '>', Passion readings (speaker marks
%L.% %X.%...), texts with unclosed/unbalanced quotes (data errors to fix by
hand), long unsplit paragraphs, and texts the classifier cannot decide
(AMBIGUOUS). Idempotent: re-running only touches texts without '>'.

Only the `content: |-` and `shortContent: |-` (short form) blocks are
rewritten; the rest of the YAML file keeps
its exact formatting, whatever its indentation style.

Usage (from the repo root):
  .venv/bin/python scripts/indent_mass_readings.py [--show] [--write] FILE...
Dry run by default: prints the tally and the texts to review; --show adds
the before/after of every text, --write rewrites the files.
"""
import re
import sys
import yaml

PARTS = {'READING_1', 'READING_2', 'GOSPEL'}
TEXT_KEYS = ('content', 'shortContent')
SENT_END = re.compile(r'[.?!…][»”%)\s\u00a0\u202f]*$')
INTRO = re.compile(r'^((En|À) (ce|ces|cette) (temps|jours?|nuit|époque)-là|(Mes )?[Ff]rères|(Mes )?[Bb]ien[- ]aimée?s?),\s*$')
SPEAKER = re.compile(r'%[A-Z]\.?%')
OPEN = {'«': '»', '“': '”'}
CLOSE = {'»': '«', '”': '“'}


def lead(line):
    return len(line) - len(line.lstrip(' '))


def is_start(prev, cur=None):
    """Does `cur`, the line after `prev`, begin a sentence?
    A line whose first letter is lowercase never does (answer after '?')."""
    if prev is None or not prev.strip():
        return True
    if INTRO.match(prev.strip()):
        return True
    if cur is not None:
        first = next((c for c in cur if c.isalpha()), '')
        if first.islower():
            return False
    p = prev.strip()
    return bool(SENT_END.search(p)) or bool(INTRO.match(p))


TRAILING_PUNCT = set(' .,;:!?…–-)\u00a0\u202f')


def match_quotes(lines):
    """Map each opening mark (line, col) to its closing mark (line, col)."""
    stack, pairs = [], {}
    for li, line in enumerate(lines):
        for ci, ch in enumerate(line):
            if ch in OPEN:
                stack.append((ch, li, ci))
            elif ch == '%':
                if stack and stack[-1][0] == '%':
                    _, l0, c0 = stack.pop()
                    pairs[(l0, c0)] = (li, ci)
                else:
                    stack.append((ch, li, ci))
            elif ch in CLOSE and stack and stack[-1][0] == CLOSE[ch]:
                _, l0, c0 = stack.pop()
                pairs[(l0, c0)] = (li, ci)
    return pairs


def closes_at_line_end(lines, pairs, li, ci):
    end = pairs.get((li, ci))
    if end is None:
        return False
    lj, cj = end
    return all(c in TRAILING_PUNCT or c in CLOSE or c == '%' for c in lines[lj][cj + 1:])


HARD_END = re.compile(r'[.…][»”%)\s\u00a0\u202f]*$')


def hard_start(prev):
    """Case A: only a period (or blank line, opening formula) forces a sentence
    start; after '?' or '!' the source indentation decides (question/answer)."""
    if prev is None or not prev.strip():
        return True
    p = prev.strip()
    return bool(INTRO.match(p)) or bool(HARD_END.search(p))


def quote_levels(lines, flags):
    """For each line: (displayed quote level, raw depth at line start).
    A quote opened at the start of a line is displayed (indented) when the
    previous line ends with ':', when it continues a displayed quote that the
    previous line just closed with the same mark (%...%\n%...%), or when its
    closing mark ends a line (only punctuation after it)."""
    pairs = match_quotes(lines)
    stack = []  # entries: [char, displayed]
    out = []
    prev = None
    prev_closed = set()  # marks of displayed quotes closed on the previous line
    for li, line in enumerate(lines):
        raw_depth = len(stack)
        off = lead(line)
        body = line[off:]
        closed = set()
        i = 0
        while i < len(body) and (body[i] in OPEN or (body[i] == '%' and not (stack and stack[-1][0] == '%'))):
            displayed = ((prev is not None and prev.rstrip().endswith(':'))
                         or body[i] in prev_closed
                         or closes_at_line_end(lines, pairs, li, off + i))
            if not displayed:
                flags.add('quote-without-colon')
            stack.append([body[i], displayed])
            i += 1
            while i < len(body) and body[i] in ' \u00a0\u202f':
                i += 1
        level = sum(1 for _, d in stack if d)
        for ch in body[i:]:
            if ch in OPEN:
                stack.append([ch, False])
            elif ch == '%':
                if stack and stack[-1][0] == '%':
                    if stack.pop()[1]:
                        closed.add('%')
                else:
                    stack.append([ch, False])
            elif ch in CLOSE:
                if stack and stack[-1][0] == CLOSE[ch]:
                    if stack.pop()[1]:
                        closed.add(CLOSE[ch])
                else:
                    flags.add('unbalanced-quote')
        out.append((level, raw_depth))
        if line.strip():
            prev = line
            prev_closed = closed
    if stack:
        flags.add('unclosed-quote')
    return out


def classify(lines, qinfo):
    """'A', 'B', 'C' (no leading space) or 'AMBIGUOUS'.
    Criterion: is a line shifted right relative to the previous line,
    after a sentence end (end) vs inside a sentence (mid)?"""
    if not any(l.startswith(' ') for l in lines):
        return 'C', None
    end, mid = [0, 0], [0, 0]
    prev = None
    for line in lines:
        if line.strip() and prev is not None and prev.strip():
            bucket = end if is_start(prev, line) else mid
            bucket[0 if lead(line) > lead(prev) else 1] += 1
        prev = line
    stats = (end, mid)
    if sum(end) == 0:
        return 'AMBIGUOUS', stats
    e = end[0] / sum(end)
    m = mid[0] / sum(mid) if sum(mid) else 0
    if end[0] >= 2 and e >= 0.3 and e > m:
        return 'B', stats
    if e <= 0.15 and mid[0] >= 1:
        return 'A', stats
    # fallback: shifts clearly more frequent inside sentences than after
    # sentence ends (poetry with question/answer lines, e.g. Is 50)
    if mid[0] >= 2 and m - e >= 0.25:
        return 'A', stats
    return 'AMBIGUOUS', stats


def transform(text):
    flags = set()
    if '>' in text:
        return None, 'DONE', None, flags
    if SPEAKER.search(text):
        return None, 'PASSION', None, flags
    lines = text.split('\n')
    if max(len(l) for l in lines) > 200:
        return None, 'PARAGRAPH', None, flags
    qinfo = quote_levels(lines, flags)
    case, stats = classify(lines, qinfo)
    if flags & {'unclosed-quote', 'unbalanced-quote'}:
        return None, 'QUOTE-ERROR', stats, flags
    if case == 'AMBIGUOUS':
        return None, case, stats, flags
    out = []
    prev = None
    ref = {}  # case A: leading spaces of the last start line, per quote level
    last_q = 0
    for line, (q, _) in zip(lines, qinfo):
        if not line.strip():
            out.append(line)
            prev = line
            continue
        sp = lead(line)
        body = line.lstrip(' ')
        if case == 'C':
            level = q
        elif case == 'B':
            level = q if (q > 0 or is_start(prev, line)) else 1
        else:  # A
            if q > last_q or (hard_start(prev) and is_start(prev, line)) or q not in ref or sp <= ref[q]:
                level = q
                ref[q] = sp
            else:
                level = q + 1
        last_q = q
        out.append('>' * level + body)
        prev = line
    return '\n'.join(out), case, stats, flags


# ---------- YAML text rewriting ----------

def blocks(src_lines):
    """Yield (part_type, start_idx, end_idx, key_indent) of `content: |-` blocks
    inside readingParts, whatever the YAML indentation style."""
    part = None
    rp_indent = None
    for i, l in enumerate(src_lines):
        if not l.strip():
            continue
        ind = lead(l)
        if rp_indent is not None:
            inside = ind > rp_indent or (ind == rp_indent and l.lstrip().startswith('- '))
            if not inside:
                rp_indent = None
                part = None
        m = re.match(r'^(\s*)readingParts:\s*$', l)
        if m:
            rp_indent = len(m.group(1))
            continue
        if rp_indent is None:
            continue
        m = re.match(r'^\s*- partType: (\S+)', l)
        if m:
            part = m.group(1)
            continue
        m = re.match(r'^(\s*)(?:content|shortContent): \|-?\s*$', l)
        if m and part in PARTS:
            key_indent = len(m.group(1))
            j = i + 1
            while j < len(src_lines) and (not src_lines[j].strip() or lead(src_lines[j]) > key_indent):
                j += 1
            while j > i + 1 and not src_lines[j - 1].strip():
                j -= 1
            yield part, i, j, key_indent


def process(path, write, show):
    src = open(path, encoding='utf-8').read()
    src_lines = src.split('\n')
    data = yaml.safe_load(src)
    expected = []
    for mass in data.get('mass') or []:
        for rp in mass.get('readingParts') or []:
            if rp.get('partType') not in PARTS:
                continue
            for pc in rp.get('partContents') or []:
                for key, c in pc.items():
                    if key in TEXT_KEYS and isinstance(c, str):
                        ref = pc.get('biblicalRef')
                        if key == 'shortContent':
                            ref = f'{ref} (forme brève)'
                        expected.append((rp['partType'], ref, c))
    results = []
    edits = []
    used = set()
    # each `content: |-` block is matched to a reading text by its value, so a
    # text written as a plain scalar or a misplaced block cannot shift the rest
    for bpt, i, j, ki in blocks(src_lines):
        body = src_lines[i + 1:j]
        indent = min(lead(l) for l in body if l.strip())
        decoded = '\n'.join(l[indent:] for l in body)
        k = next((n for n, e in enumerate(expected) if n not in used and e[2] == decoded), None)
        if k is None:
            results.append((bpt, f'ligne {i + 1}', 'MISMATCH', None, set()))
            continue
        used.add(k)
        pt, ref, content = expected[k]
        if '\n' not in content:
            continue
        new, case, stats, flags = transform(content)
        results.append((pt, ref, case, stats, flags))
        if show:
            print(f'\n=== {path} | {pt} | {ref} | {case} {stats or ""} {sorted(flags) if flags else ""}')
            if new is not None:
                for a, b in zip(content.split('\n'), new.split('\n')):
                    a_vis = a.replace(' ', '·', lead(a))
                    print(f'  {a_vis[:70]:<70} | {b}')
        if new is not None and new != content:
            edits.append((i, j, [' ' * indent + l if l else l for l in new.split('\n')]))
    for n, (pt, ref, content) in enumerate(expected):
        if n not in used and '\n' in content:
            results.append((pt, ref, 'NOT-FOUND', None, set()))
    if write and edits:
        for i, j, new_body in sorted(edits, reverse=True):
            src_lines[i + 1:j] = new_body
        out = '\n'.join(src_lines)
        yaml.safe_load(out)  # must still parse
        open(path, 'w', encoding='utf-8').write(out)
    return results


if __name__ == '__main__':
    args = sys.argv[1:]
    write = '--write' in args
    show = '--show' in args
    files = [a for a in args if not a.startswith('--')]
    from collections import Counter
    tally = Counter()
    report = []
    for f in files:
        for pt, ref, case, stats, flags in process(f, write, show):
            tally[case] += 1
            if case in ('AMBIGUOUS', 'MISMATCH', 'NOT-FOUND') or flags:
                report.append((f, pt, ref, case, stats, sorted(flags)))
    print('\n#', dict(tally))
    for r in report:
        print('#', *r)
