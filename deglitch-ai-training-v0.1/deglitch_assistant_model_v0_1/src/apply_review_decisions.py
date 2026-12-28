from __future__ import annotations
import csv, json, sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
DATA=ROOT/'data'
SHEET=DATA/'REVIEW_BATCH_01.csv'
FILES={'train':'train.v0_2.candidate.jsonl','eval':'eval.v0_2.candidate.jsonl'}
VALID={'pending','approved','rejected'}
def main():
    if not SHEET.is_file(): raise FileNotFoundError(SHEET)
    decisions={}
    with SHEET.open(encoding='utf-8-sig',newline='') as f:
        for row in csv.DictReader(f):
            eid=(row.get('example_id') or '').strip()
            status=(row.get('review_status') or '').strip().lower()
            if not eid or eid in decisions: raise ValueError(f'Missing or duplicate example_id: {eid!r}')
            if status not in VALID: raise ValueError(f'{eid}: review_status must be one of {sorted(VALID)}')
            reviewer=(row.get('reviewer') or '').strip()
            reviewed_date=(row.get('reviewed_date') or '').strip()
            if status in {'approved','rejected'} and (not reviewer or not reviewed_date):
                raise ValueError(f'{eid}: reviewer and reviewed_date are required for approved/rejected decisions')
            decisions[eid]={'review_status':status,'reviewer':reviewer or None,'reviewed_date':reviewed_date or None,'review_notes':(row.get('review_notes') or '').strip() or None,'candidate_answer':(row.get('candidate_answer') or '').strip()}
    seen=set()
    totals={}
    for split,filename in FILES.items():
        path=DATA/filename; out=[]
        for line_no,line in enumerate(path.read_text(encoding='utf-8').splitlines(),1):
            if not line.strip(): continue
            item=json.loads(line); meta=item['metadata']; eid=meta['example_id']
            if eid not in decisions: raise ValueError(f'{filename}:{line_no}: example missing from review CSV: {eid}')
            d=decisions[eid]
            if meta['split']!=split: raise ValueError(f'{eid}: split mismatch')
            meta['review_status']=d['review_status']; meta['reviewer']=d['reviewer']; meta['reviewed_date']=d['reviewed_date']; meta['review_notes']=d['review_notes']
            if not d['candidate_answer']: raise ValueError(f'{eid}: candidate_answer cannot be blank')
            item['completion'][-1]['content']=d['candidate_answer']
            item['metadata']=meta; out.append(json.dumps(item,ensure_ascii=False)); seen.add(eid)
        path.write_text('\n'.join(out)+'\n',encoding='utf-8')
        totals[split]={s:sum(1 for line in out if json.loads(line)['metadata']['review_status']==s) for s in sorted(VALID)}
    extra=set(decisions)-seen
    if extra: raise ValueError(f'Review CSV contains unknown examples: {sorted(extra)[:5]}')
    print(json.dumps(totals,indent=2))
    print('Review decisions synchronized. Evaluation examples remain in the held-out evaluation file.')
if __name__=='__main__':
    try: main()
    except Exception as e:
        print(f'REVIEW SYNC FAILED: {e}',file=sys.stderr); raise SystemExit(1)
