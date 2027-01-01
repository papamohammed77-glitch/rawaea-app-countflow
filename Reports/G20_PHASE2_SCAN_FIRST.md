# G20 — Phase 2: Scan-First + Continuous Rack/Item Scanning + Feedback

**Date:** 2027-01-01  
**Branch:** main only  
**Phase 0:** b8db70457b1d768874a1d88e76dbb1e743f5cbd6  
**Phase 1:** f8d1c228759cb2a0efa92b2f282da93387c86f6  
**Counter source:** countflow.html — new blob 73f63b18cfa75fe73e1a998be185074764da796d  
**Unit tests:** new blob ba4ec0d5efc3caab3ebc37dfd9aade71dcdefa1a  
**Browser E2E:** new blob 636b32a2207954545d9136128fe22c1956265366

## Implementation

| Change | Evidence |
|---|---|
| Camera handoff after valid terminal rack/shelf selection | countflow.html:1705-1718; starts only after root scope, rack leaf and sequence validation succeed. |
| Preserve an already-running camera stream | applyCounterLocation() starts a stream only when !stream && !cameraStarting; it does not restart/stop the camera while moving to the item stage or a subsequent shelf. |
| Haptic feedback | counterScanFeedback() uses best-effort navigator.vibrate(18); unsupported/denied vibration is safely ignored. |
| Audio confirmation | One short 880 Hz sine confirmation (75 ms envelope) through Web Audio; the AudioContext is prepared on the barcode interaction before lookup awaits where possible, reused, and suspended when the camera stops. Unsupported/restricted audio does not block counting. |
| Duplicate suppression | Existing cameraLookupBusy + lastCameraCode suppression is preserved; feedback runs only after a unique code passes the duplicate guard. The existing scanner clears its remembered code after a blank scan interval (>900 ms), permitting a later intentional rescan. |
| Scanner engines and resource handling | Existing native BarcodeDetector and ZXing fallback, 200 ms frame cadence, permission handling, stop/cleanup, hidden-tab and pagehide behavior are preserved. |

## Flow

1. Counter selects/scans an assigned Store/Warehouse root and a terminal rack/shelf/bin.
2. A successful terminal location selection automatically requests the camera for the item stage. If permission/decoder is unavailable, the existing manual barcode field remains available and displays its camera error status.
3. The same open camera processes the item barcode, then remains ready for the next item after save.
4. «إنهاء الرف» returns the stage to shelf selection without stopping the active camera. The next rack barcode changes the active rack; scanning continues for the next items.
5. A repeated frame for the same barcode is ignored before haptic/audio feedback and cannot increment quantity twice.

## Tests added

- tests/unit/countflow-quality.test.mjs:863-904,890+ — source contract for camera handoff, haptics, Web Audio, duplicate guard, cleanup and audio preparation before asynchronous camera permission/lookup.
- tests/e2e/smoke.spec.ts:4302+ — new browser test:
  - no manual camera-button tap after choosing the terminal shelf;
  - camera stream and ZXing callback become ready;
  - first item scan produces one vibration + one beep;
  - the same repeated frame produces no second vibration/beep and quantity remains 1;
  - saves the item, scans a second item without restarting the camera;
  - saves, finishes the shelf, scans a second shelf through the same still-open camera, and scans another item there.
- Existing camera E2E tests remain in place: ZXing fallback / clean stop, permission-before-remote-decoder, and camera permission denial cleanup.

## Preserved contracts

- No assignment/location scope gate was weakened; only a successfully selected terminal location triggers the camera.
- No auto-save or auto-increment was added; only the explicit existing Save action commits quantity.
- Duplicate suppression prevents repeated frames from incrementing quantity.
- Fast Scan/base-unit and registered-unit rules are unchanged.
- G19 planned/auto-active, blind-count, RLS, unit and lifecycle code not touched in this phase.
- No Admin, Supervisor, Control, Items, schema, migration, RLS, GRANT, or Staging data changes.

## Verification boundary

This commit adds deterministic browser mocks for vibration/audio and ZXing; these validate invocation and flow, not physical phone motor/audio quality. A physical-device acceptance check remains required. The target 40–70 items/min (roughly one item/sec) is not claimed as measured: current camera frame detection remains throttled to 200 ms, and actual end-to-end scan/save throughput depends on device decoder and network.

## Phase 2 Quality & Delight Gate

| Dimension | Score | Evidence | Before → after |
|---|---:|---|---|
| Functional | 4/5 | Auto camera handoff, continuous stream through the next rack, duplicate suppression and new browser test. | Manual camera open after rack → camera-ready item stage after rack. |
| Visual / UX | 4/5 | Removes a redundant camera-button step; retains visible camera permission/decoder status and manual fallback. | User must reopen camera → scan sequence remains available across items/racks. |
| Delight | 4/5 | One haptic + short sound per accepted unique decode; duplicates do not repeat feedback. Physical-device proof pending. | No confirmation feedback → immediate best-effort confirmation. |
| Competitive vs Linear/Vercel/Notion | 3/5 · 🔴 DEFERRED | No measured comparative usability or throughput benchmark exists. | Not claimed; requires measured 1/sec field benchmark. |

**Phase 2 status:** implementation and tests committed. CI and the newly added browser E2E must pass before this phase is marked accepted. Owner physical-device CLICK_OK remains separate.
