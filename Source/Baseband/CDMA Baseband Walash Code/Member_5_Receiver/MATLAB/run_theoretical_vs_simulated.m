clc;
clear;
close all;

%% ==========================================
% THEORETICAL VS SIMULATED BER
% Member 5 - CDMA Receiver Performance
%% ==========================================

fprintf('\n========================================\n');
fprintf(' THEORETICAL VS SIMULATED BER ANALYSIS\n');
fprintf('========================================\n');


%% 1. PROJECT PATHS

scriptDir = fileparts(mfilename('fullpath'));

member5Dir = fileparts(scriptDir);

resultsDir = fullfile(member5Dir, 'Results');

if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

resultsFile = fullfile(resultsDir, ...
    'BER_vs_SNR_Results.mat');

assert(isfile(resultsFile), ...
    'BER_vs_SNR_Results.mat not found.');


%% 2. LOAD SIMULATION RESULTS

S = load(resultsFile);

requiredFields = {
    'SNR_values'
    'BER_overall'
    'BER_per_user'
    'BER_floor_overall'
};

for i = 1:numel(requiredFields)

    assert(isfield(S, requiredFields{i}), ...
        'Missing variable: %s', requiredFields{i});

end

SNR_values = S.SNR_values;

BER_simulated = S.BER_overall;

BER_per_user = S.BER_per_user;

BER_floor = S.BER_floor_overall;

fprintf('\nSimulation results loaded successfully.\n');


%% 3. SYSTEM PARAMETERS

K = 3;

SF = 8;

Nbits = 100000;

fprintf('\nSystem Parameters:\n');

fprintf('Number of Users: %d\n', K);

fprintf('Spreading Factor: %d\n', SF);

fprintf('Bits per User: %d\n', Nbits);


%% 4. CALCULATE Eb/N0

SNR_linear = 10.^(SNR_values / 10);

EbN0 = (SF / (2*K)) .* SNR_linear;


%% 5. CALCULATE THEORETICAL BER

BER_theoretical = ...
    0.5 .* erfc(sqrt(EbN0));


%% 6. HANDLE ZERO SIMULATED BER

% A logarithmic plot cannot display zero.
% Replace zero values with the BER resolution floor
% for visualization only.

BER_simulated_plot = BER_simulated;

BER_simulated_plot(BER_simulated_plot == 0) = ...
    BER_floor;


%% 7. DISPLAY COMPARISON TABLE

fprintf('\n========================================\n');

fprintf('       BER COMPARISON RESULTS\n');

fprintf('========================================\n');

fprintf('\n');

fprintf('SNR(dB)      Simulated BER      Theoretical BER\n');

fprintf('------------------------------------------------\n');

for i = 1:length(SNR_values)

    fprintf('%5.1f        %.8e       %.8e\n', ...
        SNR_values(i), ...
        BER_simulated(i), ...
        BER_theoretical(i));

end

fprintf('------------------------------------------------\n');


%% 8. PLOT OVERALL BER COMPARISON

figure('Name', 'Theoretical vs Simulated BER', ...
    'Color', 'w');

semilogy(SNR_values, ...
    BER_simulated_plot, ...
    'o-', ...
    'LineWidth', 1.8, ...
    'MarkerSize', 7);

hold on;

semilogy(SNR_values, ...
    BER_theoretical, ...
    's--', ...
    'LineWidth', 1.8, ...
    'MarkerSize', 7);

grid on;

xlabel('SNR (dB)');

ylabel('Bit Error Rate (BER)');

title('Theoretical vs Simulated BER - CDMA');

legend('Simulated BER', ...
       'Theoretical BER', ...
       'Location', 'southwest');

xlim([min(SNR_values) max(SNR_values)]);

ylim([1e-8 1]);


%% 9. SAVE FIGURE

saveas(gcf, fullfile(resultsDir, ...
    'Theoretical_vs_Simulated_BER.png'));


%% 10. PLOT BER PER USER

figure('Name', 'BER Per User', ...
    'Color', 'w');

for k = 1:K

    subplot(K,1,k);

    userBER = BER_per_user(k,:);

    userBER(userBER == 0) = 1/Nbits;

    semilogy(SNR_values, ...
        userBER, ...
        'o-', ...
        'LineWidth', 1.5);

    hold on;

    semilogy(SNR_values, ...
        BER_theoretical, ...
        '--', ...
        'LineWidth', 1.5);

    grid on;

    ylabel('BER');

    title(sprintf('User %d', k));

    legend('Simulated BER', ...
           'Theoretical BER', ...
           'Location', 'southwest');

end

xlabel('SNR (dB)');

sgtitle('BER Performance Per User');


%% 11. SAVE SECOND FIGURE

saveas(gcf, fullfile(resultsDir, ...
    'Theoretical_vs_Simulated_BER_Per_User.png'));


%% 12. SAVE COMPARISON DATA

save(fullfile(resultsDir, ...
    'Theoretical_vs_Simulated_Results.mat'), ...
    'SNR_values', ...
    'BER_simulated', ...
    'BER_theoretical', ...
    'BER_per_user', ...
    'EbN0', ...
    'K', ...
    'SF', ...
    'Nbits');


%% 13. FINAL STATUS

fprintf('\n========================================\n');

fprintf('THEORETICAL VS SIMULATED BER COMPLETED.\n');

fprintf('\nResults saved in:\n');

fprintf('%s\n', resultsDir);

fprintf('\nGenerated Figures:\n');

fprintf('1. Theoretical_vs_Simulated_BER.png\n');

fprintf('2. Theoretical_vs_Simulated_BER_Per_User.png\n');

fprintf('\nMATLAB Results:\n');

fprintf('Theoretical_vs_Simulated_Results.mat\n');

fprintf('\n========================================\n');