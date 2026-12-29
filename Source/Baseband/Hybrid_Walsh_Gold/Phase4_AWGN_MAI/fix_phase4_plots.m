% FIX_PHASE4_PLOTS
% Regenerate Phase 4 figures from saved MAT results without rerunning simulations.

phase4Folder = fileparts(mfilename('fullpath'));
resultsFolder = fullfile(phase4Folder, 'Results');
matFile = fullfile(resultsFolder, 'Hybrid_Phase4_Complete_Results.mat');

if exist(matFile, 'file') ~= 2
    error('Saved Phase 4 results not found: %s', matFile);
end

S = load(matFile);

% AWGN BER plot.
fig1 = figure('Color','w');
for c = 1:size(S.configTable,1)
    ber = S.awgnOverallBER(c,:);
    plotBER = max(ber, 0.5/S.Nbits); % display floor only for zero-count points
    semilogy(S.EbN0dB, plotBER, '-o', 'LineWidth', 1.2, ...
        'DisplayName', sprintf('W=%d, G=%d', ...
        S.configTable(c,1), S.configTable(c,2)));
    hold on;
end
semilogy(S.EbN0dB, S.theoryBER, 'k--', 'LineWidth', 1.8, ...
    'DisplayName', 'Coherent BPSK theory');
grid on;
xlabel('E_b/N_0 (dB)');
ylabel('BER');
title('Hybrid Walsh-Gold: AWGN BER (3 active users)');
legend('Location','southwest');
saveas(fig1, fullfile(resultsFolder, 'Hybrid_AWGN_BER.png'));

% Active-user load plot with fixed log scale.
fig2 = figure('Color','w');
for c = 1:size(S.configTable,1)
    semilogy(1:3, max(S.loadBER(c,:), 0.5/(3*S.Nbits)), '-o', ...
        'LineWidth', 1.2, ...
        'DisplayName', sprintf('W=%d, G=%d', ...
        S.configTable(c,1), S.configTable(c,2)));
    hold on;
end
grid on;
xlim([0.8 3.2]);
ylim([1e-3 1e-2]);
xticks(1:3);
xlabel('Number of active users');
ylabel('BER');
title(sprintf('Hybrid AWGN BER vs Active Users at E_b/N_0=%g dB', S.loadEbN0dB));
legend('Location','best');
saveas(fig2, fullfile(resultsFolder, 'Hybrid_Active_User_Load_BER.png'));

% MAI-only result card because all numerical BER values are zero.
fig3 = figure('Color','w', 'Position', [100 100 900 480]);
axis off;
text(0.5, 0.82, 'Synchronous MAI-only test (no AWGN)', ...
    'Units','normalized', 'HorizontalAlignment','center', ...
    'FontSize',16, 'FontWeight','bold');
text(0.5, 0.62, ...
    'Measured BER = 0 for every configuration and active-user load', ...
    'Units','normalized', 'HorizontalAlignment','center', 'FontSize',13);
text(0.5, 0.47, sprintf('Configurations: %d | Active-user loads: K = 1, 2, 3', ...
    size(S.configTable,1)), ...
    'Units','normalized', 'HorizontalAlignment','center', 'FontSize',12);
text(0.5, 0.32, sprintf('Maximum zero-lag normalized cross-correlation = %.3g', ...
    max(S.maiOnlyMaxInterference(:))), ...
    'Units','normalized', 'HorizontalAlignment','center', 'FontSize',12);
text(0.5, 0.14, ...
    'This zero-MAI result applies to synchronous, zero-relative-delay users only.', ...
    'Units','normalized', 'HorizontalAlignment','center', ...
    'FontSize',11, 'FontAngle','italic');
saveas(fig3, fullfile(resultsFolder, 'Hybrid_MAI_Only_BER.png'));

fprintf('Phase 4 plots regenerated from saved MAT results.\n');
fprintf('No simulations were rerun. Results folder: %s\n', resultsFolder);
