import json,sys,collections,re
recs=[json.loads(l) for l in open(sys.argv[1]) if l.strip()]
def interp_status(r):
    if r.get('reflectThrew'): return 'parse-fail'
    if r.get('crashed') is not None: return 'crash'
    if r.get('threw'): return 'threw'
    if r.get('errors'): return 'det-errors'
    # Interpreter messages mean the run can't be trusted, races or not.
    if r.get('console'): return 'console'
    if r.get('races'): return 'races'
    return 'ran'
def gpu_status(r):
    g=r.get('gpu')
    if g is None: return 'n/a'
    if g=='ok': return 'MISMATCH' if r.get('mismatch') else 'match'
    if g.startswith('CRASH'): return 'gpu-crash'
    return 'gpu-error'
c=collections.Counter((interp_status(r),gpu_status(r)) for r in recs)
for k,v in sorted(c.items()): print(f"  {v:4} interp={k[0]:10} gpu={k[1]}")
print()
fx=collections.defaultdict(list)
for r in recs: fx[(r.get('mode'),r['file'])].append(r)
for (m,f),rs in sorted(fx.items()):
    if m!='plain': continue
    sub=fx.get(('subgroups',f),[])
    def cell(rs): return ' '.join(f"{r.get('size','-')}:{interp_status(r)[:5]}/{gpu_status(r)[:8]}" for r in rs)
    print(f"{f:42} plain[{cell(rs)}]  sg[{cell(sub)}]")
print()
for r in recs:
    if gpu_status(r)=='gpu-error': print("GPUERR",r['mode'],r['file'],r.get('size'),r['gpu'][:200])
# The first messages of each run whose result needs a look.
for r in recs:
    s=interp_status(r)
    if s=='det-errors': print("ERRORS",r['mode'],r['file'],r.get('entry'),r.get('size'),r['errors'][:2])
    elif s=='console': print("CONSOLE",r['mode'],r['file'],r.get('entry'),r.get('size'),r['console'][:2])
    elif s=='races': print("RACES",r['mode'],r['file'],r.get('entry'),r.get('size'),r['races'],r.get('raceSites',[])[:4])
