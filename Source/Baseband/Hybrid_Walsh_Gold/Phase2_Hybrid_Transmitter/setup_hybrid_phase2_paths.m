function setup_hybrid_phase2_paths()
% SETUP_HYBRID_PHASE2_PATHS Add existing project dependencies.
% Original Walsh, data-generation, and combining functions are unchanged.

    phase2Folder = fileparts(mfilename('fullpath'));
    hybridFolder = fileparts(phase2Folder);
    projectRoot = fileparts(hybridFolder);

    phase1Folder = fullfile(hybridFolder, 'Phase1_Code_Generation');

    if exist(fullfile(phase1Folder, 'setup_hybrid_paths.m'), 'file') ~= 2
        error('Phase 1 folder is missing or incomplete.');
    end

    % Adds the existing Walsh and Gold source folders.
    addpath(phase1Folder);
    setup_hybrid_paths();

    dataFolder = fullfile(projectRoot, ...
        'CDMA Baseband Walash Code', ...
        'Random Data Generation and BPSK Modulation', 'MATLAB');

    combineFolder = fullfile(projectRoot, ...
        'CDMA Baseband Walash Code', 'Member_4', 'Matlab');

    requiredFiles = { ...
        fullfile(dataFolder, 'generate_user_data.m'), ...
        fullfile(combineFolder, 'combine_cdma_users.m'), ...
        fullfile(phase1Folder, 'generate_hybrid_walsh_gold_codes.m')};

    for idx = 1:numel(requiredFiles)
        if exist(requiredFiles{idx}, 'file') ~= 2
            error('Required Phase 2 dependency not found: %s', requiredFiles{idx});
        end
    end

    addpath(dataFolder);
    addpath(combineFolder);
end
