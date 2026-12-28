# A1 v0.2 Batch 01 — human review guide

## Status
This is an AI-authored candidate batch. All examples are marked `review_status: pending`. Do not train on it until a qualified reviewer has checked and approved the examples.

## Review each example
1. Confirm the answer addresses the actual question directly.
2. Check technical accuracy and avoid overclaiming.
3. Confirm source_refs match the DēGlitch specification where a product fact is stated.
4. Check current-vs-planned implementation language.
5. Confirm missing/stale/unknown fields are not treated as zero.
6. Confirm synthetic examples are clearly marked and not described as live user observations.
7. Confirm no secrets, browsing content or unnecessary personal data are requested or disclosed.
8. Improve clarity, tone and practical next steps.

## Approval workflow
Use `REVIEW_BATCH_01.csv` as the review worksheet (it opens in Excel). Review each question and candidate answer, edit the candidate answer in the worksheet if needed, then set `review_status` to `approved` only after review or `rejected` if it is incorrect/redundant. Add `reviewer` and `reviewed_date` for every approved/rejected row. Keep the question and example ID unchanged. After completing the sheet, synchronize decisions back into JSONL using `python src/apply_review_decisions.py`. If an answer is edited, the synchronization script writes the edited answer back into the corresponding assistant completion. The script rejects missing IDs, duplicate IDs, invalid statuses and incomplete reviewer details.

Do not alter the evaluation file to make training pass. Evaluation examples remain held out. If a held-out item is found to be incorrect, fix it and record the review, but do not copy its prompt/answer into training.

## Batch 01 composition
- Training candidates: 121
- Held-out evaluation candidates: 31
- Every item has a category and source reference list.
- All candidate review statuses are pending.
- Synthetic telemetry scenarios are flagged individually.

## Larger corpus target
The architecture/dataset expansion plan sets an initial target of 600–1,200 reviewed training dialogues and at least 150 held-out evaluation cases. Batch 01 is the first reviewable tranche, not the final training corpus.
