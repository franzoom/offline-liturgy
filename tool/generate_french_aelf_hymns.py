#!/usr/bin/env python3
"""Generate a sparse, dated identifier-only table for the French AELF default.

Input from verified AELF API title/incipit-to-existing-id observations and
three baseline context exports. Do not store or commit source hymn text.
"""
import argparse,json,collections,pathlib
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('directory',type=pathlib.Path,help='Directory containing observations.jsonl and contexts/simplified/advanced.jsonl')
parser.add_argument('--output',type=pathlib.Path,default=pathlib.Path('lib/tools/french_aelf_hymn_preferences.dart'))
args=parser.parse_args()
B=args.directory
obs=[json.loads(l) for l in open(B/'observations.jsonl')]
if (B/'observations_extra.jsonl').exists():
 obs += [json.loads(l) for l in open(B/'observations_extra.jsonl')]
contexts={mode:{x['date']:x for l in open(B/f'{mode}.jsonl') if (x:=json.loads(l))} for mode in ['contexts','simplified','advanced']}
# Only reordering differences in the principal/midday Hours. Complies
# are unchanged: sampled matches already first, and missing IDs require
# a separate editorial correction, not an invented default.
rows=collections.defaultdict(set)
stats=collections.Counter()
for r in obs:
 if r['match']!='unique' or r['office']=='complies': continue
 for mode,ctx in contexts.items():
  c=ctx.get(r['date'],{}).get(r['office'])
  if not c or c[0]!=r['context'][0] or c[1]!=r['context'][1] or c[3]!=r['context'][3] or c[5]!=r['context'][5] or c[6]!=r['context'][6]:
   stats[f'{mode} different context']+=1;continue
  if r['expected'] not in c[-1]:stats[f'{mode} absent']+=1;continue
  if c[-1][0]==r['expected']:stats[f'{mode} unchanged']+=1;continue
  # exact observed celebration, ferial base, actual selected Common, eve
  rows[r['date']+'|'+r['office']].add((c[0],c[1],c[2],c[5],bool(c[3]),c[6],r['expected']))
  stats[f'{mode} corrected']+=1
def dart(x):
 return json.dumps(x,ensure_ascii=False).replace('$','\\$') if isinstance(x,str) else json.dumps(x)
names=['celebration','rank','common','ferial','eve','season','hymn']
out=['// Generated from AELF France title-to-identifier observations, December 2026.',
     '// Exact matching contexts, 31 December 2026–30 June 2027. IDs only.',
     '// Key: civil date | office | celebration | rank | common | ferial | eve | season.',
      'const frenchAelfHymnCoverageStart = "2026-12-31";', 'const frenchAelfHymnCoverageEnd = "2027-06-30";', 'const frenchAelfHymnPreferences = <String, String>{' ]
flat={}
for key,records in sorted(rows.items()):
 for c,rank,common,ferial,eve,season,hymn in records:
  k='|'.join([key,c,str(rank) if rank is not None else '',common or '',ferial or '',str(int(eve)),season or ''])
  assert '2026-12-31' <= key.split('|')[0] <= '2027-06-30',key
  assert k not in flat or flat[k]==hymn
  flat[k]=hymn
for k,hymn in sorted(flat.items()):out.append('  '+dart(k)+': '+dart(hymn)+',')
out.append('};')
p=args.output;p.write_text('\n'.join(out)+'\n')
(B/'preferences.json').write_text(json.dumps(flat,ensure_ascii=False,sort_keys=True))
print('slots',len(rows),'records',sum(map(len,rows.values())),'bytes',p.stat().st_size,'stats',dict(stats))
