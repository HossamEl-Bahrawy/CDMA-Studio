function plot_performance_comparison(results, outputDir)
%PLOT_PERFORMANCE_COMPARISON Generate performance-analysis figures.

if ~isfolder(outputDir)
    mkdir(outputDir);
end

% 1) AWGN noise variance
figure('Name','AWGN Noise Variance','Color','w');
semilogy(results.SNR_values, results.noiseVarianceMeasured, '-o', ...
    'LineWidth',1.6,'MarkerSize',6);
hold on;
semilogy(results.SNR_values, results.noiseVarianceTheory, '--s', ...
    'LineWidth',1.6,'MarkerSize',6);
grid on; grid minor;
xlabel('Composite chip-level SNR (dB)');
ylabel('Noise variance per chip');
title('AWGN Noise Variance vs SNR');
legend('Measured','Theoretical','Location','southwest');
saveas(gcf, fullfile(outputDir,'AWGN_Variance_vs_SNR.png'));

% 2) Despread noise variance
figure('Name','Despread Noise Variance','Color','w');
semilogy(results.SNR_values, results.despreadVarianceMeasured.', '-o', ...
    'LineWidth',1.5,'MarkerSize',5);
hold on;
semilogy(results.SNR_values, results.despreadVarianceTheory, '--k', ...
    'LineWidth',1.8);
grid on; grid minor;
xlabel('Composite chip-level SNR (dB)');
ylabel('Despread noise variance');
title('Despread Noise Variance vs SNR');
userNames = arrayfun(@(k)sprintf('User %d',k),1:results.K,'UniformOutput',false);
legend([userNames, {'Theoretical'}],'Location','southwest');
saveas(gcf, fullfile(outputDir,'Despread_Variance_vs_SNR.png'));

% 3) Simulated BER vs SNR (preserve actual zero BER values in MAT file)
figure('Name','BER vs SNR','Color','w');
floorBER = 1/(results.K*results.Nbits);
berPlot = results.BER_overall;
berPlot(berPlot == 0) = floorBER;
semilogy(results.SNR_values, berPlot, '-o', ...
    'LineWidth',1.7,'MarkerSize',6);
grid on; grid minor;
xlabel('Composite chip-level SNR (dB)');
ylabel('Overall BER');
title('Simulated BER vs SNR');
saveas(gcf, fullfile(outputDir,'Simulated_BER_vs_SNR.png'));

% 4) Simulated and theoretical BER vs Eb/N0
figure('Name','BER vs EbN0','Color','w');
floorBER = 1/(results.K*results.Nbits);
simPlot = results.BER_overall;
simPlot(simPlot == 0) = floorBER;
semilogy(results.EbN0_dB, simPlot, 'o', ...
    'LineWidth',1.7,'MarkerSize',7);
hold on;
denseEbN0_dB = linspace(min(results.EbN0_dB), max(results.EbN0_dB), 300);
denseTheory = calculate_theoretical_ber(denseEbN0_dB);
semilogy(denseEbN0_dB, denseTheory, '-', 'LineWidth',1.8);
grid on; grid minor;
xlabel('E_b/N_0 (dB)');
ylabel('BER');
title('Simulated and Theoretical BPSK BER vs E_b/N_0');
legend('Simulated overall BER (zero shown at 1/N display floor)', ...
    'Theoretical coherent BPSK','Location','southwest');
saveas(gcf, fullfile(outputDir,'BER_Simulation_vs_Theory_EbN0.png'));
end
