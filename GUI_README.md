# CDMA STUDIO

Advanced Wireless Communication Simulator

## Start on Windows

Extract the entire distribution to a short writable directory. Keep the project together. Open that directory in MATLAB R2024a and run `CDMA_GUI`. Alternatively run `START_GUI` or double-click **Start CDMA GUI.cmd**. Add only the project root to the path if calling from another folder. The original menu is still available through START_CDMA.

The tested platform is Windows 11 x64 with MATLAB R2024a, Java and .NET. Earlier MATLAB releases are untested. Studio uses a second MATLAB process for controller runs. No parallel pool is needed. Allow 1 GB of available storage for running experiments and more for repeated full runs. Keep the installation path under 89 characters for the legacy code.

## Compact navigation

The sidebar has eight sections. Baseband CDMA contains Signals and Spreading Codes. Signal Chain contains Transmitter, Channel and Receiver. Cellular Bands includes Synchronization. Results Explorer has Files and Performance tabs. Use Export above the workspace to choose an available format. Press Esc to dismiss the menu.

## A five-minute demonstration

1. Start in **Reference** and follow the numbered stages on Overview. Archived studies are immediately available.
2. In Baseband CDMA inspect a clean link, switch users, then compare four aligned families at equal Eb/N0. Different chip rates still matter. In Spreading Codes compare two cyclic shifts, switch between the chip matrix and correlation heatmap, and inspect Gold length 15.
3. In Channel choose an aligned experiment. Use Eb/N0 or composite chip SNR. In Receiver select the aligned experiment with the same settings and jump to a wrong decision. The zero threshold acts on the despread soft symbol.
4. In Passband compare the 16 kHz Walsh and 248 kHz hybrid signals. The waveform is a stored clean prefix. The oscillator is evaluated from the stored sample rate. The noise experiments saved statistics only.
5. In Cellular Bands compare LTE B3 and NR n78, then inspect link budget, mobility and timing. These are CDMA experiments at selected carrier frequencies. No physical network or transmitter is used.
6. In Cellular Bands > Synchronization set pilot 128, −10 dB, frame 14 and user 2 in Reference. Inspect the missed correlation peak, payload, and expanded guard. Frame replay verifies lags and error counts against the saved trial rows. Neighboring rows in the diagram are independent trials.
7. Results Explorer > Performance separates incompatible studies. Log plots omit zero measurements, which stay zero in the table. If every measured value is zero, a linear axis shows the zeros. Theoretical curves are dashed.
8. F11 or Present enters full-screen presentation. Esc exits. Use the axes toolbar to zoom, pan, restore limits and inspect data. Scroll the inspector to reach more controls on smaller displays.

## Live runs and reference results

Simulation Control launches the original controller in an isolated MATLAB process. Quick check covers the six clean modules. Frames per point applies to frames, cellular, passband hybrid trials and all. Use 100 to exercise the documented cellular regression. Baseband studies retain their own counts. For an earlier stop, Cancel terminates only the child whose MATLAB executable, process ID and start time match the job. Files written before cancellation remain available and may be incomplete.

Runs contains the timestamped private workspaces. Job logs and requests are retained in Runs/.studio. During execution the selected data source remains identified separately from job status. Completed jobs open in Results Explorer. Studio runs cellular and all through studio.runStrict. The original comparator must report exact equality on all nine fields at 100 frames. The Windows x64 RF helper needs an FMA-capable processor. Older runs showing RF tolerance were created before the correction. Failed runs never load reference data in their place.

The aligned lab, pilot trial and link experiment compute new measurements in memory, independently of the controller. Lab controls do not change report parameters. Lab outputs are explicitly labeled. The four-family comparison uses the same payload seed, active user count and Eb/N0 grid, with lengths 8, 31, 31 and 124. The EIRP experiment uses the selected stored path loss, derives received Eb/N0 and simulates a new aligned H3 AWGN link. It does not model mobility.

## Browsing and saving

Select a run in Results Explorer. Filter by part of a filename and press Enter. Choose a MAT variable to view its dimensions, field inventory, table or numerical preview. Matrix previews orient the longest dimension vertically and show at most 5,000 rows and 50 columns. Open folder gives access to the complete original file. FIG files use a matching PNG when supplied. Only open trusted project files.

In ber.csv, choose a second run to overlay the estimated P128 curve on matching energy and bit-count grids. Incompatible comparisons are rejected. The other run's estimated BER is also appended to the table. Open index displays the original HTML in the local Studio viewer. Open Reports & Documentation to launch the supplied PDF report with Windows. Use the native Explorer previews for data files linked from HTML.

Export writes to the project Exports folder. PNG and PDF save the selected plot. CSV and MAT save the full current table including rows beyond the visible viewport. MAT includes provenance. Local display defaults are stored in StudioPreferences.json. Default workflow and frames are applied on startup or with Reset parameters.

## Verification

See Tests/Evidence/suite/results.md for the original suite and TEST_REPORT.md for the local checks. To rerun the automated suite from the root, execute `addpath('Tests/GUI'); run_all_gui_tests`. The default creates a dedicated copy below Tests/Sandbox and runs all workflows including the 100-frame full study. The suite appends a sandbox directory to the root, so use a root of 55 characters or fewer and several GB of free storage. Keep a copy of the delivered evidence if rerunning tests because new reports replace the files in Tests/Evidence/suite. Any strict mismatch yields a failed job and a nonzero test status. Run desktop_check and large_layout from Tests/GUI with a screenshot destination in a separate test installation for the visual checks.


## Exact RF reproduction

From the project root, run studio.runStrict('cellular',100) or studio.runStrict('all',100) for the same verified path as Studio. The supplied cdma_run remains unchanged and uses the host BLAS order. For reproduction details see Documentation/RF_REPRODUCTION.md.
