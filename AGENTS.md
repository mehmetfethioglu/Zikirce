# Remote Agents Rules (Akarworks v7.4 — Cloud Sandbox)

## 1. Architecture & Code Quality
- Keep UI files `<=350` lines and service/data files `<=400` lines.
- Do not embed new logic inside `>500`-line God Files; extract clean SOLID modules with thin wiring (`<=+20` lines) and include a 1-line `ANDON:` split suggestion in the summary.
- Separate models, repository/I/O, state, and atomic `const` widgets; avoid UI-layer I/O and `_buildXxx()` sprawl.
- Verify modified code before finishing (`dart analyze --no-fatal-infos` + tests for Dart/Flutter, `python3 -m py_compile` + unit tests for Python, or matching project checks).

## 2. Cloud Sandbox Boundaries
- Local workstation paths and services (`G:\Drive'ım`, `localhost:3900` VoiceStudio, local `akarworks_bridge.py` / `onay_gate.py`, and local Android/iOS signing keystores) are **not** available in Google-managed Remote Agent sandboxes.
- Use GitHub for code and attached Remote Project Resources (Google Drive / uploads) for documents or media assets.
- Do not hardcode secrets in code, `.agents/environment.json`, or setup scripts; rely on Remote Agents Environment Variables / Network Secrets.

## 3. Git & Release Safety
- Never commit `.keystore`, `.jks`, `.p12`, `.pem`, `.key`, `key.properties`, `.env`, or credential JSON files.
- Work on feature or `remote-sync/*` branches; never merge directly into `main`/`master` or trigger store releases without explicit user approval.
