clc;
clear;
close all;

%% Setup project paths
phase3Folder = fileparts(mfilename('fullpath'));
hybridFolder = fileparts(phase3Folder);
phase2Folder = fullfile(hybridFolder, 'Phase2_Hybrid_Transmitter');
resultsFolder = fullfile(phase3Folder, 'Results');

addpath(phase3Folder);
setup_hybrid_phase3_paths();

if exist(fullfile(phase2Folder, 'Results', ...
        'Hybrid_TX_H1.mat'), 'file') ~= 2
    error(['Phase 2 transmitter results were not found. ', ...
        'Run run_hybrid_transmitter before Phase 3.']);
end

fprintf('\n====================================================\n');
fprintf(' PHASE 3: HYBRID WALSH-GOLD RECEIVER VALIDATION\n');
fprintf('====================================================\n');

summary = zeros(6, 8);

for caseIndex = 1:6

    inputFile = fullfile(phase2Folder, 'Results', ...
        sprintf('Hybrid_TX_H%d.mat', caseIndex));

    if exist(inputFile, 'file') ~= 2
        error('Missing transmitter output: %s', inputFile);
    end

    tx = load(inputFile);

    % Validate required transmitter fields.
    requiredFields = {'data','bpskSymbols','hybridCodes', ...
        'compositeSignal','walshSF','goldLength', ...
        'expectedHybridSF','K','Nbits'};

    for f = 1:numel(requiredFields)
        if ~isfield(tx, requiredFields{f})
            error('Field "%s" is missing from %s.', ...
                requiredFields{f}, inputFile);
        end
    end

    %% 1. Despread using original team receiver function
    despreadSymbols = despread_cdma_signal_new( ...
        tx.compositeSignal, tx.hybridCodes);

    %% 2. BPSK detection using original team receiver function
    [detectedSymbols, detectedBits] = ...
        detect_bpsk_symbols(despreadSymbols);

    %% 3. BER using original team receiver function
    [BER_per_user, BER_overall, bitErrors] = ...
        calculate_cdma_ber(detectedBits, tx.data);

    %% 4. Mathematical and dimension checks
    assert(isequal(size(despreadSymbols), [tx.K tx.Nbits]));
    assert(isequal(size(detectedSymbols), [tx.K tx.Nbits]));
    assert(isequal(size(detectedBits), [tx.K tx.Nbits]));

    % In this synchronous noiseless test, orthogonal Hybrid codes should
    % recover each user's BPSK symbol exactly.
    symbolError = max(abs(despreadSymbols(:) - tx.bpskSymbols(:)));
    assert(symbolError < 1e-12, ...
        'Despread symbols differ from transmitted BPSK symbols.');

    assert(all(bitErrors == 0), ...
        'Non-zero bit errors detected in noiseless receiver test.');
    assert(BER_overall == 0, ...
        'Overall BER must be zero in the noiseless synchronous test.');

    % Decision margin: minimum absolute despread value.
    decisionMargin = min(abs(despreadSymbols(:)));

    fprintf('\nConfiguration H%d\n', caseIndex);
    fprintf('  Walsh SF              : %d\n', tx.walshSF);
    fprintf('  Gold length           : %d\n', tx.goldLength);
    fprintf('  Hybrid SF             : %d\n', tx.expectedHybridSF);
    fprintf('  Users                 : %d\n', tx.K);
    fprintf('  Bits/user             : %d\n', tx.Nbits);
    fprintf('  Despread output       : %d x %d\n', ...
        size(despreadSymbols,1), size(despreadSymbols,2));
    fprintf('  Bit errors/user       : ');
    fprintf('%d ', bitErrors);
    fprintf('\n');
    fprintf('  BER/user              : ');
    fprintf('%.6g ', BER_per_user);
    fprintf('\n');
    fprintf('  Overall BER           : %.12g\n', BER_overall);
    fprintf('  Minimum decision margin: %.6f\n', decisionMargin);
    fprintf('  Symbol reconstruction error: %.3g\n', symbolError);
    fprintf('  PASS\n');

    summary(caseIndex,:) = [tx.walshSF, tx.goldLength, ...
        tx.expectedHybridSF, tx.K, tx.Nbits, ...
        BER_overall, decisionMargin, symbolError];

    % Save detailed receiver results.
    save(fullfile(resultsFolder, sprintf('Hybrid_RX_H%d.mat', caseIndex)), ...
        'despreadSymbols', 'detectedSymbols', 'detectedBits', ...
        'BER_per_user', 'BER_overall', 'bitErrors', ...
        'decisionMargin', 'symbolError');

    % Save a diagnostic plot for User 1, first 30 bits.
    nPlot = min(30, tx.Nbits);
    fig = figure('Visible', 'off', 'Color', 'w');

    subplot(2,1,1);
    stem(1:nPlot, tx.bpskSymbols(1,1:nPlot), 'filled');
    hold on;
    plot(1:nPlot, despreadSymbols(1,1:nPlot), 'x');
    grid on;
    xlabel('Bit index');
    ylabel('Amplitude');
    legend('Transmitted BPSK', 'Despread output', 'Location', 'best');
    title(sprintf('H%d: User 1 symbol recovery', caseIndex));

    subplot(2,1,2);
    stairs(1:nPlot, tx.data(1,1:nPlot), 'LineWidth', 1.2);
    hold on;
    stairs(1:nPlot, detectedBits(1,1:nPlot), '--', 'LineWidth', 1.2);
    grid on;
    xlabel('Bit index');
    ylabel('Bit');
    ylim([-0.2 1.2]);
    legend('Original bits', 'Detected bits', 'Location', 'best');
    title('Original vs detected data');

    saveas(fig, fullfile(resultsFolder, ...
        sprintf('Hybrid_RX_H%d.png', caseIndex)));
    close(fig);
end

summaryTable = array2table(summary, 'VariableNames', ...
    {'WalshSF','GoldLength','HybridSF','Users','BitsPerUser', ...
     'OverallBER','MinDecisionMargin','SymbolReconstructionError'});

disp(summaryTable);

save(fullfile(resultsFolder, 'Hybrid_Receiver_Summary.mat'), ...
    'summary', 'summaryTable');

fprintf('\n====================================================\n');
fprintf('PHASE 3 NOISELESS RECEIVER TESTS PASSED.\n');
fprintf('All six configurations recovered all user bits exactly.\n');
fprintf('Results saved in: %s\n', resultsFolder);
fprintf('This phase validates synchronous noiseless recovery only.\n');
fprintf('AWGN and asynchronous receiver performance belong to later phases.\n');
fprintf('====================================================\n');
