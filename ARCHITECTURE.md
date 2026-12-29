# CDMA Studio architecture

## Data contract

The public controller remains cdma_run(mode,nFrames). Studio passes a frame count only to passband, frames, cellular and all. The backend defaults to 100. Quick runs the four baseband clean paths, both clean passband links and cellular tests 1–3. All runs all six modules. Clean uses cellular tests 1–3 only. Frames uses tests 1–6. Cellular adds RF, mobility and distance sweeps. At 100 frames both cellular and all invoke the original strict regression. Each execution writes a fresh Runs/<timestamp>_<mode> tree. The original controller copies MATLAB files and recreates empty result directories before running any experiments. It handles the two relocated M-sequence scripts and resets paths between jobs. The GUI never adds Source recursively.

| Controller | Inputs and scope | Principal files and interpretation |
| --- | --- | --- |
| walsh | 3 users, SF 8, 100000 bits each, seed 1, composite chip SNR | Member3_Transmitter_Output, Member4_Channel_Output, Noiseless_Receiver_Results and Performance_Analysis_Results. The latter stores measured errors and coherent BPSK theory. SF, multi-user and chip offset studies are separate. |
| msequence | Organized FIXED branch, phases 0, 5, 12 of period 31, 100000 bits each, seed 1 | MSequence_Transmitter_Output, MSequence_Receiver_Noiseless_Output, Pilot32_EndToEnd, Residual_Timing and User_Count results. The sweep uses signal-to-noise ratio. |
| gold | Gold_CDMA/Results only, 31-chip XOR codes, payload seed 2026 | Gold_Code_Validation_Output, Gold_Transmitter_Output, Gold_Receiver_Noiseless_Output, equal-energy and stage 12 payload comparisons. Length 15 failed preferred-pair validation. |
| hybrid | H1–H6 combine Walsh 4 or 8 with Gold 7, 15 or 31. H3 has 124 chips and 1000 bits per user, seed 20261209 | Hybrid_TX_Hn and Hybrid_RX_Hn, phases 4–7.5. Phase 5 compares aligned links at equal energy. Phase 7.5 compares estimated and perfect timing. |
| passband | 1 kbit/s per user, 32 samples per chip and two cycles per chip. Only the hybrid noisy sweep uses the requested trials | walsh_passband and hybrid_passband store a clean RF prefix, linear PSD, chips, recovered errors and a noisy results table. The receiver uses an ideal coherent carrier. |
| clean, frames, cellular | Hybrid H3, 0/7/15-chip offsets, search 0–24, guard 24, pilots 128/256, payload 1000 | Clean_Checks.R, Full_Frames.F and CDMA_Bands.R respectively. Trial rows identify frame, user, pilot and operating point. The full run includes linkBudget, mobile, timing, control, rfCheck, rf and spectra. |
| quick, all | Six modules with the scope described above | Union of participating outputs with Run_log.txt and Results.html. Quick does not create noisy sweeps. |

Reference joins the documented Source/Baseband results with Reference/Passband and Reference/Cellular. Older duplicate Gold and M-sequence trees and OriginalBands are excluded from the reference catalog. A run catalog is rooted solely at its own output directory. Missing files cannot resolve to other runs. The controller itself loads the archived OriginalBands matrix only after generating the 100-frame cellular results.

## Scientific boundaries

For real unit-amplitude chips, noise variance at a specified energy ratio is L/(2 gamma), with gamma in linear units. The composite SNR depends on measured combined power. Walsh composite SNR converts to Eb/N0 by multiplication by L/(2K) in linear units for the aligned orthogonal case. The application keeps measurements with incompatible definitions in separate views. Zero error counts remain zero. Independent captures have silent guard chips and an observation tail. Adjacent frames in the diagram represent separate trials.

No configuration changes are applied to the legacy code. A separate aligned experiment uses copies of the actual generators, spreading and matched-filter routines. Frame replay uses the original timing stream and drawing order, including all earlier pilot lengths. An independent scientific check compares decoded counts and lags to the saved trials. The archived results keep their original provenance.

## UI and execution

Nine navigation groups retain all fourteen internal view identifiers. Workspace tabs select the active view. A single Export menu offers PNG and PDF for charts, CSV and MAT for tables.

CDMA_GUI constructs a studio.App handle. START_GUI and the Windows command file delegate to the same application. The figure holds the handle so launching without a return value keeps the session alive. The entry point restores the caller RNG. The +studio namespace keeps the new layer independent of the old paths.

- +studio/@App/App.m owns navigation, selection, current source, error boundaries and the 0.8 s progress timer. Each page populates a new content grid. Axes occupy individual panels. The shell applies studio.palette, enforces a scrollable minimum and leaves numerical state outside the controls. studio.preferences stores local presentation choices in StudioPreferences.json.
- studio.catalog collects full paths within one selected source. studio.read resolves a requested table or MAT dataset. Changes of source clear cached data and selections. Downstream pages report unavailable studies explicitly. Results Explorer compares frame BER only after checking the bit counts, energy grid and pilot lengths.
- studio.Job takes an exclusive Java file lock, records a request with a unique ID and starts a separate MATLAB executable through .NET. The worker records its PID and start time. The UI reads bounded tails of the logs and real stage messages. On cancellation it verifies the child identity, executable and start time before terminating it. The parent releases the lock on completion and disposes of its timer on close. Partial files remain available.
- studio.worker dispatches cellular and all to studio.runStrict, an isolated derivative of cdma_run. It adjusts the base path and substitutes two dot products only in the run-local copy of run_cdma_bands. All other jobs use cdma_run directly. The supplied cdma_regression runs unchanged. Any error propagates and partial results remain available. studio.auditRF is diagnostic and its strict flag must be true in the test suite. See Documentation/RF_REPRODUCTION.md.
- The 14 files in +studio/private are byte copies of original functions. check_integrity compares each against Reference/Source_SHA256.txt. studio.chain normalizes the saved layouts. studio.codes, studio.experiment and studio.trial support in-memory experiments. studio.replay reconstructs a recorded trial and checks saved decisions. Test inputs and random streams stay local.
- +studio/@App/export.m copies the selected plot to a temporary figure for PNG or PDF. CSV and MAT use the displayed dataset. MAT carries provenance. Results Explorer opens the selected folder. CDMA_Viewer.html loads the guide and run indexes in a same-origin frame hosted by uihtml. The wrapper adjusts the viewport without writing to the documents.

## Verification map

See Tests/GUI/TRACEABILITY.md for page, mode and evidence coverage. run_all_gui_tests defaults to an isolated copy. Its optional argument names a prepared disposable installation with exercise_modes outputs. Never supply a genuine historical results directory. check_reduced runs the two-frame integrated case independently. desktop_check, large_layout and check_html capture real figures. launcher_smoke checks the extracted distribution.
