function setup_hybrid_paths()
% SETUP_HYBRID_PATHS Add the existing Walsh and Gold source folders.
% Original team functions are used without modification.

    thisFile = mfilename('fullpath');
    phaseFolder = fileparts(thisFile);
    hybridFolder = fileparts(phaseFolder);
    projectRoot = fileparts(hybridFolder);

    walshFolder = fullfile(projectRoot, ...
        'CDMA Baseband Walash Code', ...
        'Member_1_Walsh_Codes', 'MATLAB');

    goldCoreFolder = fullfile(projectRoot, ...
        'Gold_CDMA_Submission_Candidate', ...
        'Gold_CDMA', 'MATLAB', 'Core');

    requiredFiles = { ...
        fullfile(walshFolder, 'generate_walsh_codes.m'), ...
        fullfile(goldCoreFolder, 'generate_m_sequences_for_sf.m'), ...
        fullfile(goldCoreFolder, 'generate_gold_code.m')};

    for k = 1:numel(requiredFiles)
        if exist(requiredFiles{k}, 'file') ~= 2
            error(['Required source file not found: ' requiredFiles{k}]);
        end
    end

    addpath(walshFolder);
    addpath(goldCoreFolder);
end
