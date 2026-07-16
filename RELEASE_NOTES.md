# CryptEX v0.6.4 Release Notes

Public contact: `Anon-Sec-BTCC@proton.me`

These notes describe the CryptEX `v0.6.4` maintenance release as of July 16, 2026. This release focuses on network convergence and startup reliability: equal-height forks now reconcile correctly, peer sync state is tracked more accurately, and the GUI recovers stale backend binary paths instead of crashing on launch.

## Highlights

- Fixed equal-height fork convergence so peers on competing tips now request headers and resolve to the better branch instead of stalling
- Strengthened peer announced-height tracking and header-driven sync state so cross-platform nodes stay aligned during reorganizations and catch-up
- Hardened block handling so accepted side-branch blocks trigger follow-up header sync instead of being misread as active-tip advancement
- Added GUI backend path recovery, allowing the desktop app to fall back to the bundled daemon when a saved path points to a stale or deleted development build
- Added focused regressions for equal-height fork resolution and missing-block tail repair

## Network Convergence

- `VERSION` messages now advertise the authoritative attached-chain height instead of cached local metadata
- The node now requests headers on handshake even when a peer is at the same height, which is the case that previously let divergent tips linger
- `HEADERS` processing now infers and stores the remote height as batches arrive
- `INV` and `BLOCK` handling now drive headers-first reconciliation when a peer reveals blocks from a different branch
- Active-tip rebroadcast only happens when the accepted block actually advanced the canonical tip

## Desktop Startup Recovery

- Saved backend executable paths are now validated before launch
- Missing backend paths automatically fall back to the bundled daemon
- Development-build paths are treated as transient and replaced with the bundled daemon inside release app bundles
- The GUI persists the recovered backend path back into settings and logs the recovery in the system log

## Test and Repair Coverage

- Added a regression for equal-height fork resolution after the winning branch extends
- Updated the missing-block active-tail repair regression to use fully valid mined blocks under `regtest`
- Added a simple test filter/trace mechanism so sync and repair regressions can be run directly during release validation

## Packaging and Release Infrastructure

- Updated release metadata to `v0.6.4` across the desktop app, docs, and packaging helpers
- Rebuilt the release assets from the current source tree before tagging
- Regenerated staged release artifacts and SHA-256 checksums for the GitHub release payload

## Upgrade Guidance

- Replace older app bundles with the `v0.6.4` binaries before starting the GUI or miner
- If a node was saved with a stale backend executable path, launch the new GUI once and let it rewrite the saved path to the bundled daemon
- For cross-platform testing, run both nodes on the same `v0.6.4` build so the equal-height fork reconciliation logic matches on both sides
