# A1 v0.2.1 review-gate correction

Apply this small patch over the A1 v0.2 folder.

The prior scripts accidentally blocked training if any candidate had been marked `rejected`, even though the review guide explicitly allows rejection. The corrected scripts now require every candidate to have a recorded decision, then select only `approved` examples. Rejected candidates remain in the JSONL/CSV audit trail and are excluded from the model data. Pending or invalid decisions still block training/evaluation.

Minimum selected datasets remain at least 100 approved training examples and 30 approved held-out evaluation examples. The evaluation file remains separate and is never added to training.

Do not lower these thresholds or change `review_status` to approved without a real human review.
