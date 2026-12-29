% TEST_HYBRID_CODE_GENERATION
% Phase 1 validation for all six Walsh-Gold configurations.
% Run this script from any current MATLAB folder.

clc;
clear;
close all;

thisFile = mfilename('fullpath');
phaseFolder = fileparts(thisFile);
addpath(phaseFolder);
setup_hybrid_paths();

walshValues = [4 8];
goldValues = [7 15 31];
K = 3;

numberOfCases = numel(walshValues) * numel(goldValues);
results = zeros(numberOfCases, 4);
caseNumber = 0;

fprintf('\n===============================================\n');
fprintf(' PHASE 1: HYBRID WALSH-GOLD CODE VALIDATION\n');
fprintf('===============================================\n');

for w = 1:numel(walshValues)
    for g = 1:numel(goldValues)

        walshSF = walshValues(w);
        goldLength = goldValues(g);
        caseNumber = caseNumber + 1;

        [hybridCodes, info] = ...
            generate_hybrid_walsh_gold_codes(walshSF, goldLength);

        expectedSF = walshSF * goldLength;
        R = info.correlationMatrix;

        % Independent checks in the test script.
        assert(size(hybridCodes, 1) == K, ...
            'Incorrect number of user codes.');
        assert(size(hybridCodes, 2) == expectedSF, ...
            'Incorrect Hybrid spreading factor.');
        assert(all(ismember(hybridCodes(:), [-1 1])), ...
            'Non-bipolar chip value found.');
        assert(size(unique(hybridCodes, 'rows'), 1) == K, ...
            'Duplicate Hybrid codes found.');
        assert(max(abs(diag(R) - 1)) < 1e-12, ...
            'Code energy normalization failed.');

        offDiagonal = R - eye(K);
        maxCross = max(abs(offDiagonal(:)));

        assert(maxCross < 1e-12, ...
            'Zero-lag cross-correlation is not zero.');

        results(caseNumber,:) = ...
            [walshSF, goldLength, expectedSF, maxCross];

        fprintf('\nConfiguration H%d\n', caseNumber);
        fprintf('  Walsh SF       : %d\n', walshSF);
        fprintf('  Gold length    : %d\n', goldLength);
        fprintf('  Hybrid SF      : %d\n', expectedSF);
        fprintf('  Gold shifts    : [%d %d %d]\n', info.goldShifts);
        fprintf('  Max zero-lag normalized cross-correlation: %.3g\n', ...
            maxCross);
        disp(R);
        fprintf('  PASS\n');
    end
end

% Save machine-readable results in a dedicated Results folder.
resultsFolder = fullfile(phaseFolder, 'Results');
if exist(resultsFolder, 'dir') ~= 7
    mkdir(resultsFolder);
end

resultTable = array2table(results, 'VariableNames', ...
    {'WalshSF', 'GoldLength', 'HybridSF', ...
     'MaxZeroLagNormalizedCrossCorrelation'});

save(fullfile(resultsFolder, 'Hybrid_Phase1_Validation.mat'), ...
    'results', 'resultTable');

fprintf('\n===============================================\n');
fprintf('PHASE 1 CODE-GENERATION TESTS PASSED\n');
fprintf('MATLAB execution is required to confirm this result locally.\n');
fprintf('Results saved to: %s\n', resultsFolder);
fprintf('===============================================\n');
