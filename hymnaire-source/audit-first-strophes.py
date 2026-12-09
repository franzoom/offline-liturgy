"""Check the first-strophe text, melody and SVG hashes of the offline hymnal.
Run from the root of offline-liturgy using Python 3 (no extra packages).
"""
import hashlib
import json
from pathlib import Path
import re
import unicodedata
from xml.etree import ElementTree

assets = Path('assets/hymnaire')
gabc = Path('hymnaire-source/gabc')
catalogue = json.loads((assets / 'catalogue.json').read_text(encoding='utf-8'))

def latin(s):
    s = s.lower().replace('æ', 'ae').replace('œ', 'oe').replace('j', 'i')
    return re.sub('[^a-z]', '', unicodedata.normalize('NFD', s))

def music_file(score_id):
    return (gabc / f'{score_id}.gabc').read_text(encoding='utf-8-sig').split('%%', 1)[1]

def lyrics(body):
    return latin(re.sub(r'\([^)]*\)|<[^>]*>', '', body))

def tune(body):
    notes = re.findall(r'\(([^()]*)\)', body)
    result = []
    for element in notes:
        if element == '':  # A letter printed in italics without an audible syllable.
            continue
        if element in {'z', 'Z'} and result and re.match(r'^[:;,]+$', result[-1]):
            result[-1] += element
        else:
            result.append(element)
        if element.startswith('::'):
            break
    return result

coverage = set()
for table in ['partitions', 'partitionsAdaptees']:
    for score_id, record in catalogue[table].items():
        hymn_id = record['hymneChanteId']
        hymn = catalogue['hymnes'][hymn_id]
        stanza = hymn['strophes'][0]
        expected = latin(''.join(stanza['vers']))
        body = music_file(score_id)
        assert record['strophesNotees'][0] == 1, score_id
        assert lyrics(body).startswith(expected), score_id
        svg = (assets / record['svg']).read_bytes()
        assert hashlib.sha256(svg).hexdigest() == record['sha256'], score_id
        coverage.add(hymn_id)
        if table == 'partitionsAdaptees':
            assert tune(body) == tune(music_file(record['airSourceId'])), score_id
            assert lyrics(body) == expected, score_id
            assert re.findall('<e>(.*?)</e>', body) == [
                e['lettres'] for e in stanza.get('elisions', [])
            ], score_id
            root = ElementTree.fromstring(svg)
            assert root.tag == '{http://www.w3.org/2000/svg}svg', score_id
assert coverage == set(catalogue['hymnes'])
print(f'{len(coverage)} hymns; first strophe verified on all their scores.')
