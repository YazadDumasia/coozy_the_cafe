# Secure remediation guidelines

1. Fix the root cause at the correct trust boundary.
2. Prefer a narrow patch over a broad refactor.
3. Preserve architecture, public contracts, and existing working-tree changes.
4. Respect project `AGENTS.md` / `.agents/AGENTS.md` governance before adding tests (for example, ask the user before adding business-logic unit tests and avoid prohibited widget or integration tests).
5. When authorized to add regression tests, verify both rejection of malicious input and acceptance of valid input.
6. Run code generators (such as `dart run build_runner build` and `dart run scripts/sync_drift_web_assets.dart`) when schema or generated files change.
7. For backend-owned issues, identify the server-side fix; do not present client checks as a complete remedy.
8. Never hardcode replacement credentials or introduce insecure fallbacks.
9. Review `git diff` for unrelated changes, run analyzer/permitted tests, and report commands actually executed with honest results and limitations.
