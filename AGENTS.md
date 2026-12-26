# Release rules

- The app version lives in `Info.plist`.
- Before pushing a `vX.Y.Z` tag, set `CFBundleShortVersionString` to `X.Y.Z` and commit it.
- The Release workflow rejects a tag that does not match `Info.plist`.
- Do not add a separate `VERSION` file; local `make dmg` uses the committed `Info.plist`.

## Agent skills

### Issue tracker

Issues live in GitHub Issues at `dhb52/eye-guardian` using the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default triage vocabulary: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` at the repo root plus `docs/adr/`. See `docs/agents/domain.md`.
