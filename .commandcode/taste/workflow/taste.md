# Workflow Preferences

- Prefers a plan-first workflow: asks for a written plan (often reviewing a ROADMAP.md) before implementation, then executes the plan. Confidence: 0.9
- Demands exhaustive final reviews before shipping — repeatedly asks "is it really final, no gaps left?" and requests another full review pass before a version is considered done/publishable. Confidence: 0.85
- Frequently asks for a complete list of features plus an explicit breakdown of which parts must be tested manually. Confidence: 0.85
- Prefers doing E2E testing manually rather than adopting an automated framework (explicitly had Maestro removed: "akan saya lakukan manual saja"). Confidence: 0.8
- Wants roadmap / planning docs kept local and NOT pushed to GitHub. Confidence: 0.7
- Wants a clean, consolidated commit history instead of many tiny commits ("Setiap commit nya sangat sedikit... rapikan semua commit nya agar lebih efisien"). Confidence: 0.75
- Expects CHANGELOG.md and README to be kept accurate and up to date with the latest version and recent revisions — flags anything stale or irrelevant. Confidence: 0.85
- Expects the example/demo app code to stay modular — not piled up in main.dart. Confidence: 0.8
- Scopes packages to Android and iOS first; web/desktop should be marked unsupported / still in development. Confidence: 0.8
- Cares about performance: asks for a full performance review ensuring no jank/lag introduced, without breaking existing features or animations. Confidence: 0.8
- Prefers clarifying questions when requirements or available information are ambiguous, rather than having the agent make unsupported assumptions. Confidence: 0.85
- Prefers strict package boundaries and reusable, generic capabilities: related packages may be used sequentially by consumer projects, but should remain independently publishable without direct dependencies or cross-imports. Confidence: 0.95
- When revising a plan, expects the existing artifact to be updated in place at the same path, implementation to remain explicitly out of scope, and the revised plan to be presented for another review. Confidence: 0.95
- Expects production-readiness reviews to be risk-aware rather than promise impossible zero-bug guarantees: identify failure modes, add lifecycle/concurrency/performance guardrails, define fallbacks, and spell out the corresponding test matrix. Confidence: 0.9
- Once a plan is approved, expects the agent to execute the entire plan rather than stop at planning; implementation should cover core code, demo integration, documentation, tests, and verification. Confidence: 0.9
- For Flutter projects, prefers using FVM for all Flutter commands and validation rather than relying on a system/global SDK. Confidence: 0.95
- Prefers fast, direct execution when the requested scope is clear, with minimal delay before running checks and fixing issues. Confidence: 0.8