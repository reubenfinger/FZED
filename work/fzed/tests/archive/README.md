# Archived tests (RH41)

Older checks kept for reference, not run by regress.py: one-off investigations that print values without PASS / FAIL
(assign_check, cap_w-cap_z2, n39a-b, nv_flow, wave_bank_flow), checks that need builds or files no longer kept
(cap_s-cap_v, n39c, lcdcmp, rxan, rxscan, stepscan, echodiff, runfix, dis41, keepbank40), long measurements (ad5,
smooth), and checks overtaken by later behaviour: stretch40 (STRETCH moved to tools overlay 4: stretch40l replaces it),
capdis41 (its model predates the timer-seeded dropout pattern), wave40 (addresses from PERF40). They would need their
paths updated (they expect to run from tests/) to run again.
