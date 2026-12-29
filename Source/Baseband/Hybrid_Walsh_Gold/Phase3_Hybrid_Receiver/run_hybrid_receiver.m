% RUN_HYBRID_RECEIVER
% Executes the Phase 3 noiseless Hybrid receiver validation.

phase3Folder = fileparts(mfilename('fullpath'));
run(fullfile(phase3Folder, 'test_hybrid_receiver.m'));
