% RUN_HYBRID_TRANSMITTER
% Convenience entry point for the Phase 2 transmitter validation.
% Run this script from MATLAB; it calls the full test suite.

phase2Folder = fileparts(mfilename('fullpath'));
run(fullfile(phase2Folder, 'test_hybrid_transmitter.m'));
