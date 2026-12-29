# Verification of the local package

MATLAB R2024a, Windows x64. These checks used a separate working copy of the project. The original [26-check suite](Tests/Evidence/suite/results.md) belongs to the development build and was not rerun in full.

| Check | Outcome |
| --- | --- |
| Integrity manifest | 522 packaged files matched, including the 184 original MATLAB source digests. All 14 isolated functions matched their source copies. |
| Archived physics | Three clean links at 300,000 bits each and the hybrid link at 3,000 bits had zero errors. |
| RF projections | No differences against stored chips at 1, 2 or 6 threads. |
| Quick workflow | Walsh, m-sequence, Gold, hybrid, passband and cellular workflows completed and produced a results index. |
| Desktop launch | 216 reference files indexed. The launcher opened the seven views selected by the smoke test. |
| Frame 14 replay | User 2 peaked at 12 chips with the short pilot and 7 with the long pilot. The replay checked bit counts against the saved trials. |
| Data explorer | All 2,400 rows reconciled with the eight summary points for both error counts and joint acquisition. |

The public package uses a report without student numbers, an HTML slide deck and a portable output folder label in the archived cellular data. The launcher checks for the PDF and HTML deck. The package integrity manifest covers the distributed reference files instead of the original working directory with its backups and duplicate archives.

To repeat the targeted checks, run these commands in a disposable copy.

```matlab
addpath('Tests/GUI')
check_integrity(pwd,fullfile(tempdir,'cdma-check.sha256'))
check_physics(studio.catalog(pwd))
check_order
out = cdma_run('quick');
plot_study
launcher_smoke
```
