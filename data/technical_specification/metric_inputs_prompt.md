# Updating metric_inputs.json

Run this as the last step before each tranche is merged. Paste the prompt below into an AI coding assistant (such as Copilot or Claude) opened at the repo root. Then review the git diff for `metric_inputs.json` and fix anything that looks wrong.

## Prompt

```
Update data/technical_specification/metric_inputs.json so it matches the code in this repo.

Rules:
- Use only what the code shows. Do not guess or use outside knowledge.
- Keep the current JSON structure and field names.
- For each metric, read the files in its folder (the directory field) and check:
  qmd_files, data_sources (names, URLs, API calls), and crosswalks_used.
- Add metrics that are new. Remove metrics whose folder no longer exists.
- If you can't confirm an entry from the code, keep it as it is and flag it.
- Do not change any other file.

When done, give two lists:
1. Each metric you changed and why.
2. Each entry you flagged, with what you couldn't confirm. A person will check these.
```
