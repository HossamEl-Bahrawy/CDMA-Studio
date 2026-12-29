# Requirement and evidence index

Numbers refer to CDMA_STUDIO_Codex_Full_Prompt.txt. Script names refer to Tests/GUI. Evidence paths start in Tests/Evidence unless indicated. The suite stores a result per group in suite/results.json. Desktop screenshots are in Documentation/Screenshots, with internal view numbers 01–14 across nine sections in both themes.

| Sections | Application behavior | Test and evidence |
| --- | --- | --- |
| 1–3, 23, 28, 30–32 | MATLAB entry points, original architecture, separate package and scientific dependencies | ARCHITECTURE.md, environment.log, baseline.m, check_integrity.m, launcher_smoke.m |
| 4–5, 26 | Navigation, selected state, source indicator, header, status, responsive grids, themes and presentation | desktop_check.m, large_layout.m, desktop.log, Presentation.png, Minimum.png, Dark and Light series |
| 6 | Overview cards, history, ten clickable pipeline stages, quick and full controls | check_controls.m, check_live.m, Dark_01.png |
| 7, 24 | Mode selection, frames, reset, run, cancel, job state, lock, stage logs and cleanup | exercise_modes.m, check_mode.m, check_live.m, workers, suite/suite.out |
| 8–9 | Four baseband links, individual users, bit windows, noise conventions and aligned comparisons | check_controls.m, check_physics.m, check_lab.m, check_edges.m |
| 10 | Codes, periodic correlation, matrices, selectable sequences, H1–H6 and exploratory Gold 15 | check_controls.m, check_lab.m, check_physics.m, Dark_04.png |
| 11–13 | BPSK, spreading, combination, interference, channel, soft symbols, hard bits and errors | check_physics.m, check_controls.m, check_lab.m, pages 05–07 |
| 14 | Both passband links, carrier and sampling rates, waveform, chip recovery, spectrum and noise results | check_views.m, check_controls.m, check_physics.m, page 08 |
| 15 | LTE B3 and NR n78, path loss, link budget experiment, RF, mobility, distance and timing | check_physics.m, check_controls.m, check_views.m, auditRF.m in +studio, strict |
| 16, 18 | Pilot search, lag, estimation, acquisition, trial selection, guard, decoded data and live experiments | check_views.m, check_controls.m, check_physics.m, check_lab.m, page 10 |
| 17 | Study selector, measured errors and BER, BPSK theory, linear and log scale, comparison and timing metrics | check_views.m, check_controls.m, check_baseline.m, check_exports.m, page 11 |
| 19–20 | Isolated sources, switching runs, filters, MAT variables, CSV comparison, PNG and FIG, logs and indexes | check_browser.m, check_html.m, check_mode.m, Guide.png, Index.png |
| 21 | Four export formats, chart selection and export menu | check_exports.m, check_browser.m, original/native.log, exports |
| 22 | Library paths, text reader, PDF, Word launch and HTML viewer | check_controls.m, check_html.m, original/native.log, html.log, KNOWN_LIMITATIONS.md |
| 25 | Invalid and extreme values, missing inputs, corrupt MAT and PNG, recovery and interrupted jobs | check_edges.m, check_browser.m, check_live.m, suite/suite.err |
| 27 | Defaults, saved mode, frames, scale, grid, density, folder and format | check_controls.m, desktop_check.m, original/native.log |
| 29, 33.1–4 | Runtime, baseline, debugging and retesting | environment.log, original, CHANGELOG.md, suite |
| 33.5–7 | Modes, control callbacks, interactive clicks and rendering | Mode table below, desktop.log, suite, Documentation/Screenshots |
| 33.8–10 | Numerical checks, stress, memory, timing and cleanup | check_physics.m, check_baseline.m, check_lab.m, check_live.m, suite/suite.out, strict |
| 33.11–13 | Reopen exports, source hashes and machine results | check_exports.m, check_integrity.m, baseline.sha256, suite/post.sha256, suite/results.json |
| 33.14–16 | Acceptance, delivery, extracted launches and digest | TEST_REPORT.md, launcher_smoke.m and external ARCHIVE_VERIFICATION.md |

## Controller coverage

The ordinary baseline invokes cdma_run with the mode alone. The worker suite uses studio.Job and then check_mode to inspect metadata, log, HTML targets, live source, required MAT count and relevant views. Filenames in workers end in the job configuration value even when a mode has no frame argument. The reduced integration check runs independently.

| Mode | Verified scope | Worker evidence stem | MAT count |
| --- | --- | --- | ---: |
| quick | Six clean paths | quick100 | 26 |
| walsh | Fixed studies | walsh100 | 11 |
| msequence | Organized fixed branch | msequence100 | 15 |
| gold | Gold RUN_ALL | gold100 | 13 |
| hybrid | Original hybrid phases | hybrid100 | 37 |
| passband | Default 100 and 2 hybrid trials | passband2, all100 | 2 |
| clean | Cellular clean tests | clean100 | 1 |
| frames | Default 100, 2 and 1 | frames2, all100, check_live.m | 1 |
| cellular | Full chapter at 2 and 100 | cellular2, cellular100 | 2 |
| all | All six at 100 and separate 2-frame run | all100, check_reduced.m | 80 |

check_strict.m calls the original comparison and checks rejection of a one-ULP perturbation in a disposable copy. check_order.m recomputes both carriers for both code lengths with 1, 2 and 6 threads. See strict and rf/order.log.
