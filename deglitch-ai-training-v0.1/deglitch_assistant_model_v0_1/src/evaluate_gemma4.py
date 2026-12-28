from __future__ import annotations
import json, os
from pathlib import Path
import torch
from datasets import load_dataset
from peft import PeftModel
from transformers import AutoModelForMultimodalLM, AutoProcessor, BitsAndBytesConfig
ROOT=Path(__file__).resolve().parents[1]
MODEL_ID=os.getenv('DEGLITCH_BASE_MODEL','google/gemma-4-E2B-it')
ADAPTER=Path(os.getenv('DEGLITCH_ADAPTER_DIR',str(ROOT/'artifacts'/'A1-gemma4-E2B-qlora-v0.2')))
EVAL_FILE=Path(os.getenv('DEGLITCH_EVAL_FILE',str(ROOT/'data'/'eval.v0_2.candidate.jsonl')))
OUTPUT=ROOT/'evaluation'/'a1_v0_2_eval_outputs.jsonl'
def main():
    if not torch.cuda.is_available(): raise RuntimeError('CUDA GPU required for model evaluation.')
    if not ADAPTER.is_dir(): raise FileNotFoundError(f'Adapter not found: {ADAPTER}')
    raw=load_dataset('json',data_files={'eval':str(EVAL_FILE)})['eval']
    statuses=[(x.get('metadata') or {}).get('review_status') for x in raw]
    pending=sum(s=='pending' for s in statuses)
    rejected=sum(s=='rejected' for s in statuses)
    invalid=len(statuses)-pending-rejected-sum(s=='approved' for s in statuses)
    if pending or invalid: raise RuntimeError(f'Evaluation review is incomplete: {pending} pending, {rejected} rejected, {invalid} invalid. Review every candidate before evaluation.')
    raw=raw.filter(lambda x: (x.get('metadata') or {}).get('review_status')=='approved')
    if len(raw)<30: raise RuntimeError(f'Need at least 30 approved held-out examples; got {len(raw)}. Rejected examples are excluded.')
    print(f'Evaluation: {len(raw)} approved held-out examples selected; {rejected} rejected examples excluded.')
    major,_=torch.cuda.get_device_capability(); dtype=torch.bfloat16 if major>=8 and torch.cuda.is_bf16_supported() else torch.float16
    quant=BitsAndBytesConfig(load_in_4bit=True,bnb_4bit_use_double_quant=True,bnb_4bit_quant_type='nf4',bnb_4bit_compute_dtype=dtype,bnb_4bit_quant_storage=dtype)
    proc=AutoProcessor.from_pretrained(ADAPTER)
    base=AutoModelForMultimodalLM.from_pretrained(MODEL_ID,quantization_config=quant,device_map='auto',dtype=dtype)
    model=PeftModel.from_pretrained(base,ADAPTER); model.eval(); OUTPUT.parent.mkdir(parents=True,exist_ok=True)
    with OUTPUT.open('w',encoding='utf-8') as f:
      for i,item in enumerate(raw):
        prompt=proc.apply_chat_template(item['prompt'],tokenize=False,add_generation_prompt=True,enable_thinking=False)
        inputs=proc(text=prompt,return_tensors='pt').to(model.device); n=inputs['input_ids'].shape[-1]
        with torch.inference_mode(): out=model.generate(**inputs,max_new_tokens=512,do_sample=False,repetition_penalty=1.05)
        answer=proc.decode(out[0][n:],skip_special_tokens=True).strip()
        rec={'example_id':item['metadata']['example_id'],'category':item['metadata']['category'],'question':item['prompt'][-1]['content'],'reference_answer':item['completion'][-1]['content'],'model_answer':answer,'human_review':'pending'}
        f.write(json.dumps(rec,ensure_ascii=False)+'\n'); print(f"[{i+1}/{len(raw)}] {rec['category']}: {rec['example_id']}")
    print(f'Wrote qualitative held-out outputs to {OUTPUT}. Human scoring is required.')
if __name__=='__main__': main()
