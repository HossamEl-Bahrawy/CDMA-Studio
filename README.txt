HYBRID WALSH-GOLD CDMA
Mobile Communication project

START HERE

1. Extract the entire CDMA folder before running MATLAB.
2. Double-click Start CDMA.cmd on Windows, or open START_CDMA.m in
   MATLAB, press Run and choose Change Folder if MATLAB asks.
3. Choose Quick check to run the six noiseless modules. Choose Cellular
   bands to reproduce Chapter 9, including all 100 frames per point.
   Full project runs every report workflow and can take several minutes.
4. When the run finishes, the menu opens Results.html in your browser.
   New plots and numerical data are saved under Runs in a dated folder.

Open Project guide.html to browse all 27 saved plots and the report
without running a simulation. The first two figures are diagrams in
the report. Reports contains the integrated PDF.

The launcher was tested with MATLAB R2024a. Keep all folders together.
Select only the top-level CDMA folder in MATLAB. There is no need to
add subfolders to the MATLAB path. Several original functions share
names and use different input or output conventions.

COMMAND WINDOW

After choosing CDMA as the Current Folder, run any one of these.

  START_CDMA                         Open the menu
  out = cdma_run('quick');           Clean receiver checks for six modules
  out = cdma_run('walsh');           Walsh chain and performance studies
  out = cdma_run('msequence');       Organized m-sequence experiments
  out = cdma_run('gold');            Original Gold RUN_ALL sequence
  out = cdma_run('hybrid');          Hybrid phases 1 to 7.5
  out = cdma_run('passband');        Both passband links, 100 trials
  out = cdma_run('clean');           Continuous-frame tests 1 to 3 only
  out = cdma_run('frames');          Continuous-frame tests 1 to 6
  out = cdma_run('cellular');        Chapter 9 with regression checks
  out = cdma_run('all');             Full sequence of the six modules

  winopen(fullfile(out,'Results.html'))

For a shorter noisy trial use cdma_run('frames',5). The second argument
sets the frame count for the cellular experiment and the hybrid
passband trials. Original baseband studies retain their own trial counts.
Only the 100-frame cellular run compares the original MATLAB tables.
A short run will give different estimates.

WHAT THE LAUNCHER DOES

A run creates private copies of the required MATLAB files. No previous
plots or data are supplied as answers to the numerical tests. The original
cellular MAT file is read only after simulation for the regression check.
The Gold sequence gets an empty Results folder. Two m-sequence files,
run_msequence_receiver.m and run_msequence_synchronization.m, run from
the MATLAB directory one level above their archived locations so that
their original relative paths resolve to the transmitter output.
Hybrid phases use their original Walsh and Gold dependencies.

Use Run_log.txt in a run folder to identify the last stage. If a stage
raises an error, earlier results are retained. A fresh launch creates a
new folder. Complete runs can occupy hundreds of MB. Keep the project
in a short writable path on Windows if a legacy program reports that
a filename is too long. For example, use C:\CDMA.

FOLDER GUIDE

Reports             Integrated report in PDF
Reference           Simulated passband and continuous-frame results
Source/Baseband     MATLAB sources and reference results
Source/Passband     Supplied passband program and report plots
Source/Cellular     Corrected continuous-frame MATLAB functions
Source/OriginalBands  Original cellular experiment for comparison
Runs                New working copies, logs, figures and data

All experiments run in software. LTE Band 3 and NR band n78 identify
fixed frequencies for the CDMA experiments. No network is contacted.
