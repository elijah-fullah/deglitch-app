from __future__ import annotations
import json, sys
from pathlib import Path
from typing import Any
ROOT=Path(__file__).resolve().parents[1]
TRAIN=ROOT/'data'/'train.v0_2.candidate.jsonl'
EVAL=ROOT/'data'/'eval.v0_2.candidate.jsonl'
ALLOWED={'pending','approved','rejected'}
def load(path: Path, expected_split: str) -> list[dict[str,Any]]:
    if not path.is_file(): raise FileNotFoundError(path)
    rows=[]
    for n,line in enumerate(path.read_text(encoding='utf-8').splitlines(),1):
        if not line.strip(): continue
        try: item=json.loads(line)
        except json.JSONDecodeError as e: raise ValueError(f'{path.name}:{n}: invalid JSON: {e}') from e
        if not isinstance(item,dict): raise ValueError(f'{path.name}:{n}: each row must be an object')
        prompt=item.get('prompt'); completion=item.get('completion'); meta=item.get('metadata')
        if not isinstance(prompt,list) or len(prompt)<2: raise ValueError(f'{path.name}:{n}: prompt must be a message list')
        if [m.get('role') for m in prompt[:2]] != ['system','user']: raise ValueError(f'{path.name}:{n}: prompt must start system/user')
        if not isinstance(completion,list) or not completion or completion[-1].get('role')!='assistant': raise ValueError(f'{path.name}:{n}: completion must end with assistant')
        if any(not isinstance(m,dict) or not isinstance(m.get('content'),str) or not m['content'].strip() for m in prompt+completion): raise ValueError(f'{path.name}:{n}: every message needs non-empty content')
        if not isinstance(meta,dict): raise ValueError(f'{path.name}:{n}: metadata is required')
        if meta.get('split') != expected_split: raise ValueError(f'{path.name}:{n}: metadata.split must be {expected_split}')
        if meta.get('review_status') not in ALLOWED: raise ValueError(f'{path.name}:{n}: invalid review_status')
        if not isinstance(meta.get('source_refs'),list) or not meta['source_refs']: raise ValueError(f'{path.name}:{n}: source_refs are required')
        if not meta.get('example_id') or not meta.get('category'): raise ValueError(f'{path.name}:{n}: example_id and category are required')
        context=prompt[-1]['content']
        if meta.get('synthetic_context') and 'fixture' not in context.lower(): raise ValueError(f'{path.name}:{n}: synthetic context must carry a fixture marker')
        rows.append(item)
    return rows
def main():
    tr=load(TRAIN,'train'); ev=load(EVAL,'eval')
    train_q={x['prompt'][-1]['content'].strip().casefold() for x in tr}
    eval_q={x['prompt'][-1]['content'].strip().casefold() for x in ev}
    overlap=train_q & eval_q
    if overlap: raise ValueError(f'train/evaluation prompt leakage: {len(overlap)} exact duplicates')
    for name,rows in [('train',tr),('eval',ev)]:
        counts={s:sum(x['metadata']['review_status']==s for x in rows) for s in sorted(ALLOWED)}
        print(f'{name}: {len(rows)} valid examples | review status: {counts}')
    cats=sorted({x['metadata']['category'] for x in tr})
    print(f'training categories: {len(cats)}')
    print(f'exact prompt overlap: {len(overlap)}')
    pending=sum(x['metadata']['review_status']=='pending' for x in tr+ev)
    if pending: print(f'REVIEW REQUIRED: {pending} examples are still pending; training script will refuse them.')
    print('Dataset structure valid. Train/evaluation prompts are disjoint.')
    return 0
if __name__=='__main__':
    try: raise SystemExit(main())
    except Exception as e:
        print(f'DATASET VALIDATION FAILED: {e}',file=sys.stderr); raise SystemExit(1)
