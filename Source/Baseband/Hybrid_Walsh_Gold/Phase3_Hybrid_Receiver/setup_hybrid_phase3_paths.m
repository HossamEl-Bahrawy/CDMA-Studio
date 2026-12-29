function setup_hybrid_phase3_paths()
% SETUP_HYBRID_PHASE3_PATHS Configure Phase 1, 2, and original receiver paths.

    phase3Folder = fileparts(mfilename('fullpath'));
    hybridFolder = fileparts(phase3Folder);
    projectRoot = fileparts(hybridFolder);

    phase2Folder = fullfile(hybridFolder, 'Phase2_Hybrid_Transmitter');
    if exist(fullfile(phase2Folder, 'setup_hybrid_phase2_paths.m'), 'file') ~= 2
        error('Phase 2 folder is missing. Install Phase 2 add-on first.');
    end

    addpath(phase2Folder);
    setup_hybrid_phase2_paths();

    receiverFolder = fullfile(projectRoot, ...
        'CDMA Baseband Walash Code', ...
        'Member_5_Receiver', 'MATLAB', 'Receiver');

    required = { ...
        fullfile(receiverFolder, 'despread_cdma_signal_new.m'), ...
        fullfile(receiverFolder, 'detect_bpsk_symbols.m'), ...
        fullfile(receiverFolder, 'calculate_cdma_ber.m')};

    for idx = 1:numel(required)
        if exist(required{idx}, 'file') ~= 2
            error('Required original receiver function not found: %s', required{idx});
        end
    end

    addpath(receiverFolder);
end
