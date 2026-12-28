from __future__ import annotations
import json, os
from pathlib import Path
import torch
from datasets import load_dataset
from peft import LoraConfig
from transformers import AutoProcessor, BitsAndBytesConfig
from trl import SFTConfig, SFTTrainer
ROOT=Path(__file__).resolve().parents[1]
MODEL_ID=os.getenv('DEGLITCH_BASE_MODEL','google/gemma-4-E2B-it')
TRAIN_FILE=Path(os.getenv('DEGLITCH_TRAIN_FILE',str(ROOT/'data'/'train.v0_2.candidate.jsonl')))
EVAL_FILE=Path(os.getenv('DEGLITCH_EVAL_FILE',str(ROOT/'data'/'eval.v0_2.candidate.jsonl')))
OUTPUT_DIR=Path(os.getenv('DEGLITCH_OUTPUT_DIR',str(ROOT/'artifacts'/'A1-gemma4-E2B-qlora-v0.2')))
MIN_TRAIN=100
MIN_EVAL=30

def assert_reviewed(ds, split_name, minimum_approved):
    # Every candidate must have a human decision. Rejected examples are retained
    # in the audit dataset but excluded from training/evaluation.
    statuses=[(row.get('metadata') or {}).get('review_status') for row in ds]
    pending=sum(status=='pending' for status in statuses)
    approved=sum(status=='approved' for status in statuses)
    rejected=sum(status=='rejected' for status in statuses)
    invalid=len(statuses)-pending-approved-rejected
    if pending or invalid:
        raise RuntimeError(f'{split_name} review is incomplete: {approved} approved, {pending} pending, {rejected} rejected, {invalid} invalid. Complete every review decision before proceeding.')
    selected=ds.filter(lambda row: (row.get('metadata') or {}).get('review_status')=='approved')
    if len(selected)<minimum_approved:
        raise RuntimeError(f'{split_name} has only {len(selected)} approved examples; at least {minimum_approved} are required. Rejected examples are excluded.')
    print(f'{split_name}: {len(selected)} approved examples selected; {rejected} rejected examples excluded.')
    return selected.select_columns(['prompt','completion','chat_template_kwargs'])

def main():
    if not torch.cuda.is_available(): raise RuntimeError('CUDA GPU required. In Colab select Runtime > Change runtime type > GPU.')
    if not TRAIN_FILE.is_file() or not EVAL_FILE.is_file(): raise FileNotFoundError('Candidate training/evaluation JSONL files are missing.')
    major,_=torch.cuda.get_device_capability(); bf16=major>=8 and torch.cuda.is_bf16_supported()
    dtype=torch.bfloat16 if bf16 else torch.float16
    _,total_bytes=torch.cuda.mem_get_info(); total_gb=total_bytes/(1024**3)
    print(f'GPU: {torch.cuda.get_device_name(0)} | VRAM: {total_gb:.1f} GB | compute={dtype}')
    if total_gb<10: raise RuntimeError(f'This controlled first run targets >=10 GB VRAM; detected {total_gb:.1f} GB.')
    raw=load_dataset('json',data_files={'train':str(TRAIN_FILE),'eval':str(EVAL_FILE)})
    train=assert_reviewed(raw['train'],'Training',MIN_TRAIN)
    ev=assert_reviewed(raw['eval'],'Evaluation',MIN_EVAL)
    tq={x['prompt'][-1]['content'].strip().casefold() for x in train}
    eq={x['prompt'][-1]['content'].strip().casefold() for x in ev}
    if tq & eq: raise RuntimeError('Exact evaluation prompt leakage detected.')
    quant=BitsAndBytesConfig(load_in_4bit=True,bnb_4bit_use_double_quant=True,bnb_4bit_quant_type='nf4',bnb_4bit_compute_dtype=dtype,bnb_4bit_quant_storage=dtype)
    processor=AutoProcessor.from_pretrained(MODEL_ID)
    tokenizer=processor.tokenizer
    # Gemma 4 domain adaptation default: rank 32 / alpha 32, across all seven text decoder projections.
    peft=LoraConfig(r=32,lora_alpha=32,lora_dropout=0.0,bias='none',target_modules=['q_proj','k_proj','v_proj','o_proj','gate_proj','up_proj','down_proj'],exclude_modules=r'model\.(vision_tower|audio_tower)\..*',task_type='CAUSAL_LM')
    OUTPUT_DIR.mkdir(parents=True,exist_ok=True)
    cfg=SFTConfig(output_dir=str(OUTPUT_DIR),max_length=2048,num_train_epochs=2,per_device_train_batch_size=1,per_device_eval_batch_size=1,gradient_accumulation_steps=8,gradient_checkpointing=True,optim='paged_adamw_8bit',logging_steps=5,save_strategy='epoch',eval_strategy='epoch',eval_on_start=True,learning_rate=1e-4,weight_decay=0.01,warmup_ratio=0.05,lr_scheduler_type='cosine',max_grad_norm=1.0,bf16=bf16,fp16=not bf16,model_init_kwargs={'dtype':dtype},report_to='none',push_to_hub=False)
    trainer=SFTTrainer(model=MODEL_ID,args=cfg,train_dataset=train,eval_dataset=ev,processing_class=tokenizer,quantization_config=quant,peft_config=peft)
    trainer.train(); trainer.save_model(str(OUTPUT_DIR)); processor.save_pretrained(str(OUTPUT_DIR))
    manifest={'model_id':MODEL_ID,'method':'Gemma 4 QLoRA supervised fine-tuning','train_file':TRAIN_FILE.name,'eval_file':EVAL_FILE.name,'train_examples':len(train),'eval_examples':len(ev),'lora_rank':32,'lora_alpha':32,'gpu':torch.cuda.get_device_name(0),'gpu_vram_gb':round(total_gb,2),'compute_dtype':str(dtype),'production_approved':False,'review_status':'all examples approved before training','note':'Candidate adapter only; release requires held-out human review, safety evaluation, serving compatibility, load tests and approval.'}
    (OUTPUT_DIR/'training_manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
    print(f'Saved candidate adapter to {OUTPUT_DIR}. Production approval remains false.')
if __name__=='__main__': main()
