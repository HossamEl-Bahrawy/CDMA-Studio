clc;
clear;
close all;

%% Setup
phase2Folder = fileparts(mfilename('fullpath'));
addpath(phase2Folder);
setup_hybrid_phase2_paths();

K = 3;
Nbits = 1000;
randomSeed = 20261209;

walshValues = [4 8];
goldValues = [7 15 31];

fprintf('\n====================================================\n');
fprintf(' PHASE 2: HYBRID WALSH-GOLD TRANSMITTER VALIDATION\n');
fprintf('====================================================\n');

summary = zeros(numel(walshValues)*numel(goldValues), 6);
caseIndex = 0;

for wi = 1:numel(walshValues)
    for gi = 1:numel(goldValues)

        caseIndex = caseIndex + 1;
        walshSF = walshValues(wi);
        goldLength = goldValues(gi);

        [hybridCodes, codeInfo] = ...
            generate_hybrid_walsh_gold_codes(walshSF, goldLength);

        % Same deterministic payload is used for every configuration.
        [data, bpskSymbols] = generate_user_data(K, Nbits, randomSeed);

        % Three-user spreading and combining.
        spreadSignals = spread_hybrid_symbols(bpskSymbols, hybridCodes);
        compositeSignal = combine_cdma_users(spreadSignals);

        expectedHybridSF = walshSF * goldLength;

        % Dimension checks.
        assert(isequal(size(data), [K Nbits]));
        assert(isequal(size(bpskSymbols), [K Nbits]));
        assert(isequal(size(spreadSignals), [K Nbits expectedHybridSF]));
        assert(isequal(size(compositeSignal), [Nbits expectedHybridSF]));

        % Validate every user's spread waveform.
        for user = 1:K
            expectedUserSpread = ...
                bpskSymbols(user, :).'*hybridCodes(user, :);
            actualUserSpread = squeeze(spreadSignals(user, :, :));
            assert(isequal(actualUserSpread, expectedUserSpread), ...
                'User %d spreading mismatch.', user);
        end

        % Validate combining independently.
        expectedComposite = zeros(Nbits, expectedHybridSF);
        for user = 1:K
            expectedComposite = expectedComposite + ...
                squeeze(spreadSignals(user, :, :));
        end
        assert(isequal(compositeSignal, expectedComposite));

        % Signal amplitude is bounded by K for unit-amplitude BPSK chips.
        assert(max(abs(compositeSignal(:))) <= K);

        % Single-user path check: the combiner must return that user's
        % spread waveform exactly when only one user is active.
        oneUserSpread = spread_hybrid_symbols( ...
            bpskSymbols(1, :), hybridCodes(1, :));
        oneUserComposite = combine_cdma_users(oneUserSpread);
        assert(isequal(oneUserComposite, ...
            squeeze(oneUserSpread(1, :, :))));

        fprintf('\nConfiguration H%d\n', caseIndex);
        fprintf('  Walsh SF          : %d\n', walshSF);
        fprintf('  Gold length       : %d\n', goldLength);
        fprintf('  Hybrid SF         : %d\n', expectedHybridSF);
        fprintf('  Users             : %d\n', K);
        fprintf('  Bits/user         : %d\n', Nbits);
        fprintf('  Spread tensor     : %d x %d x %d\n', ...
            size(spreadSignals,1), size(spreadSignals,2), size(spreadSignals,3));
        fprintf('  Composite matrix  : %d x %d\n', ...
            size(compositeSignal,1), size(compositeSignal,2));
        fprintf('  Max |composite|   : %.0f\n', max(abs(compositeSignal(:))));
        fprintf('  Single-user check : PASS\n');
        fprintf('  Multi-user check  : PASS\n');

        summary(caseIndex,:) = [walshSF, goldLength, expectedHybridSF, ...
            K, Nbits, max(abs(compositeSignal(:)))];

        % Save individual configuration output.
        outputFile = fullfile(phase2Folder, 'Results', ...
            sprintf('Hybrid_TX_H%d.mat', caseIndex));

        save(outputFile, 'data', 'bpskSymbols', 'hybridCodes', ...
            'codeInfo', 'spreadSignals', 'compositeSignal', ...
            'walshSF', 'goldLength', 'expectedHybridSF', ...
            'K', 'Nbits', 'randomSeed');

        % Create one representative visualization for each configuration.
        fig = figure('Visible', 'off', 'Color', 'w');
        bitsToPlot = min(3, Nbits);
        chipsToPlot = min(3*expectedHybridSF, 3*expectedHybridSF);

        subplot(3,1,1);
        stairs(1:bitsToPlot, bpskSymbols(1,1:bitsToPlot), 'LineWidth', 1.2);
        grid on;
        xlabel('Bit index');
        ylabel('BPSK');
        title(sprintf('H%d: User 1 BPSK symbols', caseIndex));

        subplot(3,1,2);
        user1Chips = reshape( ...
            permute(spreadSignals(1,1:bitsToPlot,:), [2 3 1]), 1, []);
        stairs(1:numel(user1Chips), user1Chips, 'LineWidth', 1.0);
        grid on;
        xlabel('Chip index');
        ylabel('Amplitude');
        title('User 1 Hybrid spread chips');

        subplot(3,1,3);
        stairs(1:chipsToPlot, ...
            reshape(compositeSignal(1:3,:), 1, []), 'LineWidth', 1.0);
        grid on;
        xlabel('Chip index');
        ylabel('Amplitude');
        title('Composite multi-user signal (first 3 bits)');

        saveas(fig, fullfile(phase2Folder, 'Results', ...
            sprintf('Hybrid_TX_H%d.png', caseIndex)));
        close(fig);

        fprintf('  PASS\n');
    end
end

summaryTable = array2table(summary, 'VariableNames', ...
    {'WalshSF','GoldLength','HybridSF','Users','BitsPerUser','MaxAbsComposite'});

disp(summaryTable);

save(fullfile(phase2Folder, 'Results', ...
    'Hybrid_Transmitter_Summary.mat'), 'summary', 'summaryTable');

fprintf('\n====================================================\n');
fprintf('PHASE 2 TRANSMITTER TESTS PASSED.\n');
fprintf('Results saved in: %s\n', fullfile(phase2Folder, 'Results'));
fprintf('This test validates transmitter generation and combining only.\n');
fprintf('Receiver recovery and BER will be tested in Phase 3.\n');
fprintf('====================================================\n');
