function setup_phase5_paths()
% Add the original Walsh/Gold sources and the project's Phase 1 generator.
    phase5Folder = fileparts(mfilename('fullpath'));
    hybridFolder = fileparts(phase5Folder);
    projectRoot = fileparts(hybridFolder);

    phase1Folder = fullfile(hybridFolder, 'Phase1_Code_Generation');
    if exist(fullfile(phase1Folder, 'generate_hybrid_walsh_gold_codes.m'), 'file') ~= 2
        error('Phase 1 generator not found: %s', phase1Folder);
    end

    addpath(phase1Folder);
    setup_hybrid_paths();
end
