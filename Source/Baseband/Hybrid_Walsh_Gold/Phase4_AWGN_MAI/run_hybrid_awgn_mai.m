% RUN_HYBRID_AWGN_MAI
% Run the complete Phase 4 AWGN and synchronous MAI analysis.
phase4Folder = fileparts(mfilename('fullpath'));
run(fullfile(phase4Folder, 'test_hybrid_awgn_mai.m'));
