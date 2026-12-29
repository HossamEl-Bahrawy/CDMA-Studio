function setup_hybrid_phase4_paths()
% Configure paths for Hybrid Phase 4.
    phase4Folder = fileparts(mfilename('fullpath'));
    hybridFolder = fileparts(phase4Folder);
    phase1Folder = fullfile(hybridFolder, 'Phase1_Code_Generation');

    if exist(fullfile(phase1Folder, 'generate_hybrid_walsh_gold_codes.m'), 'file') ~= 2
        error('Phase 1 code generator not found. Install Phase 1 first.');
    end

    addpath(phase1Folder);
end
