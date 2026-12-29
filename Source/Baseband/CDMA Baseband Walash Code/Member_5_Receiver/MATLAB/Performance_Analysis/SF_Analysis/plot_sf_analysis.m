function plot_sf_analysis(results, resultsDir)
%PLOT_SF_ANALYSIS Plot BER, processing gain, and despread-noise variance.

if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

SF_values = results.SF_values;
SNR_values = results.SNR_values;
numSF = numel(SF_values);

% Figure 1: simulated and theoretical BER versus SNR for each SF.
figure('Name', 'BER versus SNR for Different SF', 'Color', 'w');
hold on;
legendEntries = cell(1, 2*numSF);
for i = 1:numSF
    floorValue = 1/(results.K*results.Nbits);
    semilogy(SNR_values, max(results.overallBER(i,:), floorValue), ...
        '-o', 'LineWidth', 1.5);
    legendEntries{i} = sprintf('Simulated SF=%d', SF_values(i));
end
for i = 1:numSF
    semilogy(SNR_values, results.theoreticalBER(i,:), '--', ...
        'LineWidth', 1.4);
    legendEntries{numSF+i} = sprintf('Theory SF=%d', SF_values(i));
end
grid on;
xlabel('Composite chip-level SNR (dB)');
ylabel('Overall BER');
title('Overall BER versus SNR for Different Spreading Factors');
legend(legendEntries, 'Location', 'southwest');
hold off;
saveas(gcf, fullfile(resultsDir, 'BER_vs_SNR_Different_SF.png'));

% Figure 2: overall BER versus SF at selected SNR values.
selectedSNR = [0, 4, 8, 12];
figure('Name', 'BER versus Spreading Factor', 'Color', 'w');
hold on;
for j = 1:numel(selectedSNR)
    idx = find(SNR_values == selectedSNR(j), 1);
    y = results.overallBER(:, idx);
    floorValues = 1 ./ (results.K*results.Nbits) * ones(size(y));
    semilogy(SF_values, max(y, floorValues), '-o', ...
        'LineWidth', 1.4, ...
        'DisplayName', sprintf('SNR = %d dB', selectedSNR(j)));
end
grid on;
xlabel('Spreading Factor (SF)');
ylabel('Overall BER');
title('Overall BER versus Spreading Factor');
xticks(SF_values);
legend('Location', 'best');
hold off;
saveas(gcf, fullfile(resultsDir, 'BER_vs_SF_Selected_SNR.png'));

% Figure 3: measured and theoretical post-despreading noise variance.
figure('Name', 'Despread Noise Variance versus SNR', 'Color', 'w');
hold on;
for i = 1:numSF
    measuredMean = squeeze(mean(results.measuredDespreadVariance(:,i,:), 1));
    semilogy(SNR_values, measuredMean, '-o', 'LineWidth', 1.4, ...
        'DisplayName', sprintf('Measured SF=%d', SF_values(i)));
    semilogy(SNR_values, results.theoreticalDespreadVariance(i,:), '--', ...
        'LineWidth', 1.4, ...
        'DisplayName', sprintf('Theory SF=%d', SF_values(i)));
end
grid on;
xlabel('Composite chip-level SNR (dB)');
ylabel('Despread noise variance');
title('Measured and Theoretical Despread Noise Variance');
legend('Location', 'best');
hold off;
saveas(gcf, fullfile(resultsDir, 'Despread_Noise_Variance.png'));

% Figure 4: processing gain.
figure('Name', 'Processing Gain versus SF', 'Color', 'w');
stem(SF_values, results.processingGain_dB, 'filled', 'LineWidth', 1.4);
grid on;
xlabel('Spreading Factor (SF)');
ylabel('Processing Gain (dB)');
title('Processing Gain versus Spreading Factor');
xticks(SF_values);
saveas(gcf, fullfile(resultsDir, 'Processing_Gain_vs_SF.png'));

end
