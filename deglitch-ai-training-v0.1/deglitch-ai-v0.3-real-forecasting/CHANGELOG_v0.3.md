# v0.3 patch contents

- Adds leakage-aware, chronological next-window dataset preparation.
- Adds direct target definitions for next-window gateway RTT and ICMP probe loss.
- Adds data-readiness and diversity warnings.
- Adds chronological model selection, holdout evaluation and a persistence baseline.
- Refuses to train from fewer than 100 pairs per target by default.
- Keeps synthetic suitability scoring entirely separate from real-connectivity forecasting.
