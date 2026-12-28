# A1 v0.2.1 review-gate correction — 2026-11-22

- Corrected training and evaluation selection after human review.
- Every candidate must receive an explicit decision (approved or rejected); pending/invalid decisions block the run.
- Approved examples are used; rejected examples remain in the audit source files but are excluded from training/evaluation.
- Minimum approved thresholds remain 100 training and 30 held-out evaluation examples.
- Evaluation remains a separate file and is never merged into training.
