%% GOLD CDMA FINAL AUDIT - STAGE 13
% Inventory and integrity checks for the Gold CDMA project.
% This script does NOT modify team source functions or claim full system
% validation merely because output files exist.

clc;
fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 13: FINAL PROJECT AUDIT\n');
fprintf('====================================================\n');

thisFile = mfilename('fullpath');
testDir = fileparts(thisFile);
matlabDir = fileparts(testDir);
projectRoot = fileparts(matlabDir);
resultsDir = fullfile(projectRoot, 'Results');

fprintf('Project root: %s\n', projectRoot);
fprintf('Results dir : %s\n\n', resultsDir);

if ~isfolder(resultsDir)
    error('Results folder not found: %s', resultsDir);
end

% Deliverables explicitly established by the completed stage runs.
expected = {
    'Gold_Code_Validation_Output.mat', ...
    'Gold_Transmitter_Output.mat', ...
    'Gold_Timing_Acquisition_Output.mat', ...
    'Gold_Pilot_Length_Comparison_Output.mat', ...
    'Gold_Pilot_Length_Statistical_Validation.mat', ...
    'Gold_Stage12_EndToEnd_Output.mat'
};

fprintf('--- Required result-file inventory ---\n');
filePresent = false(size(expected));
for k = 1:numel(expected)
    f = fullfile(resultsDir, expected{k});
    filePresent(k) = isfile(f);
    if filePresent(k)
        info = dir(f);
        fprintf('[FOUND]  %-52s (%g bytes)\n', expected{k}, info.bytes);
    else
        fprintf('[MISSING] %s\n', expected{k});
    end
end

% Check key team-owned interfaces and Gold integration function.
fprintf('\n--- MATLAB source/interface inventory ---\n');
requiredFunctions = {
    fullfile(matlabDir, 'Core', 'generate_m_sequences.m'), ...
    fullfile(matlabDir, 'Core', 'generate_gold_code.m'), ...
    fullfile(matlabDir, 'Transmitter', 'generate_user_data.m'), ...
    fullfile(matlabDir, 'Transmitter', 'spread_gold_symbols.m'), ...
    fullfile(matlabDir, 'Receiver', 'detect_bpsk_symbols.m'), ...
    fullfile(matlabDir, 'Receiver', 'despread_cdma_signal_new.m'), ...
    fullfile(matlabDir, 'Receiver', 'calculate_cdma_ber.m')
};
sourcePresent = false(size(requiredFunctions));
for k = 1:numel(requiredFunctions)
    sourcePresent(k) = isfile(requiredFunctions{k});
    [~, nm, ext] = fileparts(requiredFunctions{k});
    if sourcePresent(k)
        fprintf('[FOUND]  %s%s\n', nm, ext);
    else
        fprintf('[MISSING] %s%s\n', nm, ext);
    end
end

% Inspect variable names in MAT files without assuming undocumented fields.
fprintf('\n--- MAT-file content inventory ---\n');
for k = 1:numel(expected)
    f = fullfile(resultsDir, expected{k});
    if isfile(f)
        try
            vars = whos('-file', f);
            names = {vars.name};
            fprintf('%s\n  Variables: %s\n', expected{k}, strjoin(names, ', '));
        catch ME
            fprintf('[READ ERROR] %s: %s\n', expected{k}, ME.message);
        end
    end
end

% List all stage-related outputs actually present, including stages whose
% filenames were not specified in this audit.
fprintf('\n--- All saved MAT outputs ---\n');
allMat = dir(fullfile(resultsDir, '*.mat'));
if isempty(allMat)
    fprintf('No MAT files found.\n');
else
    for k = 1:numel(allMat)
        fprintf('  %s\n', allMat(k).name);
    end
end

fprintf('\n--- Audit summary ---\n');
fprintf('Required result files found: %d/%d\n', nnz(filePresent), numel(filePresent));
fprintf('Required source files found: %d/%d\n', nnz(sourcePresent), numel(sourcePresent));

if all(filePresent) && all(sourcePresent)
    fprintf(['[PASS] Final inventory: all listed artifacts and interfaces exist.\n' ...
        'IMPORTANT: This is an inventory pass only, not proof that every\n' ...
        'stage can be rerun or that all algorithms are independently validated.\n']);
else
    fprintf(['[INCOMPLETE] Missing artifacts/interfaces are listed above.\n' ...
        'Do not declare the Gold project fully validated yet.\n']);
end

fprintf('\nNext validation actions:\n');
fprintf('1) Review the listed MAT variable names and saved plots.\n');
fprintf('2) Re-run the stage scripts from a clean MATLAB session.\n');
fprintf('3) Confirm no missing functions, path dependencies, or stale outputs.\n');
fprintf('4) Only then freeze the Gold CDMA release.\n');
fprintf('\nSTAGE 13 AUDIT SCRIPT FINISHED.\n');
