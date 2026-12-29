clc;
clear;
close all;

%% ========================================================
%          MULTI-USER CDMA BER VS SNR ANALYSIS
%
% Member 5: Receiver and BER Analysis
%
% Number of Users = 3
% Spreading Factor = 8
% Bits per User = 1000
% Modulation = BPSK
% Channel = AWGN
%
%% ========================================================


%% 1. DEFINE PROJECT PATHS

scriptDir = fileparts(mfilename('fullpath'));

member5Dir = fileparts(scriptDir);

projectRoot = fileparts(member5Dir);

% Member 4 AWGN function directory
member4MatlabDir = fullfile(projectRoot, ...
    'Member_4', 'Matlab');

% Add required MATLAB directories
addpath(scriptDir);

assert(isfolder(member4MatlabDir), ...
    'Member 4 MATLAB directory not found.');

addpath(member4MatlabDir);

% Input files
member3File = fullfile(projectRoot, ...
    'Member_3_CDMA_Spreading', ...
    'Results', ...
    'Member3_Transmitter_Output.mat');

member4File = fullfile(projectRoot, ...
    'Member_4', ...
    'Results', ...
    'Member4_Channel_Output.mat');

% Output directory
outputDir = fullfile(member5Dir, 'Results');

if ~exist(outputDir, 'dir')
    mkdir(outputDir);
end


%% 2. VERIFY REQUIRED FILES AND FUNCTIONS

fprintf('\n========================================\n');
fprintf('       CDMA BER VS SNR ANALYSIS\n');
fprintf('========================================\n');

assert(isfile(member3File), ...
    'Member 3 transmitter output file not found.');

assert(isfile(member4File), ...
    'Member 4 channel output file not found.');

assert(exist('apply_awgn_channel', 'file') == 2, ...
    'apply_awgn_channel.m function not found.');

assert(exist('despread_cdma_signal_new', 'file') == 2, ...
    'Despreading function not found.');

assert(exist('detect_bpsk_symbols', 'file') == 2, ...
    'BPSK detection function not found.');

fprintf('\nPASS: Member 3 output file found.');
fprintf('\nPASS: Member 4 output file found.');
fprintf('\nPASS: AWGN function found.');
fprintf('\nPASS: Receiver functions found.\n');


%% 3. LOAD TRANSMITTER DATA

load(member3File, ...
    'C', 'data', 'bpskSymbols', 'K', 'SF', 'Nbits');

fprintf('\nTransmitter data loaded successfully.\n');


%% 4. LOAD COMPOSITE SIGNAL

load(member4File, 'compositeSignal');

fprintf('Composite signal loaded successfully.\n');


%% 5. VERIFY INPUT DIMENSIONS

assert(isequal(size(C), [K SF]), ...
    'Spreading code dimensions are incorrect.');

assert(isequal(size(data), [K Nbits]), ...
    'Data dimensions are incorrect.');

assert(isequal(size(bpskSymbols), [K Nbits]), ...
    'BPSK symbol dimensions are incorrect.');

assert(isequal(size(compositeSignal), [Nbits SF]), ...
    'Composite signal dimensions are incorrect.');

fprintf('\nPASS: All input dimensions verified.\n');


%% 6. DISPLAY SYSTEM INFORMATION

fprintf('\nNumber of Users: %d\n', K);
fprintf('Bits per User: %d\n', Nbits);
fprintf('Spreading Factor: %d\n', SF);


%% 7. DEFINE SNR VALUES

SNR_values = 0:2:14;

numberOfSNRs = length(SNR_values);

BER_per_user = zeros(K, numberOfSNRs);

BER_overall = zeros(1, numberOfSNRs);

bitErrorsPerUser = zeros(K, numberOfSNRs);

totalBitErrors = zeros(1, numberOfSNRs);

measuredSNR = zeros(1, numberOfSNRs);

noisePowerValues = zeros(1, numberOfSNRs);


%% 8. SET RANDOM SEED

rng(1, 'twister');


%% 9. AWGN SIMULATION AND RECEIVER PROCESSING

fprintf('\n========================================\n');
fprintf('          SNR SIMULATION\n');
fprintf('========================================\n');

for s = 1:numberOfSNRs

    currentSNR = SNR_values(s);

    fprintf('\nTesting SNR = %.0f dB ...\n', currentSNR);


    %% 9.1 AWGN CHANNEL

    [receivedSignal, noise, noisePower, measuredSNR(s)] = ...
        apply_awgn_channel(compositeSignal, currentSNR);

    noisePowerValues(s) = noisePower;


    %% 9.2 DESPREADING

    despreadSymbols = ...
        despread_cdma_signal_new(receivedSignal, C);


    %% 9.3 BPSK DETECTION

    [detectedSymbols, detectedBits] = ...
        detect_bpsk_symbols(despreadSymbols);


    %% 9.4 CALCULATE BIT ERRORS

    errorMatrix = detectedBits ~= data;

    bitErrorsPerUser(:,s) = sum(errorMatrix, 2);

    totalBitErrors(s) = sum(bitErrorsPerUser(:,s));


    %% 9.5 BER PER USER

    BER_per_user(:,s) = ...
        bitErrorsPerUser(:,s) / Nbits;


    %% 9.6 OVERALL BER

    BER_overall(s) = ...
        totalBitErrors(s) / (K*Nbits);


    %% 9.7 DISPLAY CURRENT RESULTS

    fprintf('Target SNR: %.2f dB\n', currentSNR);

    fprintf('Measured SNR: %.2f dB\n', measuredSNR(s));

    fprintf('Noise Power: %.6f\n', noisePower);

    for k = 1:K

        fprintf('User %d BER: %.6f\n', ...
            k, BER_per_user(k,s));

    end

    fprintf('Overall BER: %.6f\n', BER_overall(s));


    %% 9.8 SAVE LOWEST SNR RESULTS

    if s == 1

        lowestSNR = currentSNR;

        lowestSNRDetectedBits = detectedBits;

        lowestSNRDetectedSymbols = detectedSymbols;

        lowestSNRReceivedSignal = receivedSignal;

        lowestSNRNoise = noise;

    end

end


%% 10. DISPLAY FINAL BER TABLE

fprintf('\n========================================\n');
fprintf('          FINAL BER RESULTS\n');
fprintf('========================================\n');

fprintf('\nSNR(dB)');

for k = 1:K
    fprintf('    User%d', k);
end

fprintf('       Overall\n');

for s = 1:numberOfSNRs

    fprintf('%5.1f', SNR_values(s));

    for k = 1:K

        fprintf('    %.6f', BER_per_user(k,s));

    end

    fprintf('    %.6f\n', BER_overall(s));

end


%% 11. DEFINE BER DISPLAY FLOORS

% Display floors are ONLY for logarithmic visualization.
% Actual BER values remain unchanged.

BER_floor_per_user = 1/Nbits;

BER_floor_overall = 1/(K*Nbits);

BER_overall_plot = BER_overall;

BER_overall_plot(BER_overall_plot == 0) = ...
    BER_floor_overall;

BER_per_user_plot = BER_per_user;

BER_per_user_plot(BER_per_user_plot == 0) = ...
    BER_floor_per_user;


%% ========================================================
% 12. OVERALL BER VS SNR
%% ========================================================

figure('Name', 'Overall BER vs SNR');

hold on;

hOverall = plot(SNR_values, BER_overall_plot, ...
    '-o', ...
    'LineWidth', 1.8, ...
    'MarkerSize', 7);

hOverallFloor = yline(BER_floor_overall, '--k', ...
    'One-error resolution', ...
    'LabelHorizontalAlignment', 'left');

zeroOverallIndices = find(BER_overall == 0);

hZeroOverall = [];

if ~isempty(zeroOverallIndices)

    hZeroOverall = plot( ...
        SNR_values(zeroOverallIndices), ...
        BER_overall_plot(zeroOverallIndices), ...
        'xk', ...
        'MarkerSize', 10, ...
        'LineWidth', 2);

    for i = 1:length(zeroOverallIndices)

        idx = zeroOverallIndices(i);

        text(SNR_values(idx), ...
            BER_overall_plot(idx)*1.35, ...
            'Zero Errors', ...
            'HorizontalAlignment', 'center', ...
            'FontSize', 8);

    end

end

set(gca, 'YScale', 'log');

grid on;
grid minor;

xlabel('SNR (dB)');
ylabel('Overall BER');

title('Overall BER vs SNR - Multi-User CDMA');

if isempty(hZeroOverall)

    legend([hOverall, hOverallFloor], ...
        {'Measured BER', 'One-error resolution'}, ...
        'Location', 'southwest');

else

    legend([hOverall, hOverallFloor, hZeroOverall], ...
        {'Measured BER', 'One-error resolution', ...
         'Zero BER points'}, ...
        'Location', 'southwest');

end

ylim([BER_floor_overall/2, 0.1]);

saveas(gcf, fullfile(outputDir, ...
    'Overall_BER_vs_SNR.png'));


%% ========================================================
% 13. BER PER USER VS SNR
%% ========================================================

figure('Name', 'BER per User vs SNR');

hold on;

hUsers = gobjects(K,1);

for k = 1:K

    hUsers(k) = plot( ...
        SNR_values, ...
        BER_per_user_plot(k,:), ...
        '-o', ...
        'LineWidth', 1.8, ...
        'MarkerSize', 7);

    zeroIndices = find(BER_per_user(k,:) == 0);

    if ~isempty(zeroIndices)

        plot( ...
            SNR_values(zeroIndices), ...
            BER_per_user_plot(k,zeroIndices), ...
            'x', ...
            'Color', hUsers(k).Color, ...
            'MarkerSize', 9, ...
            'LineWidth', 1.8, ...
            'HandleVisibility', 'off');

    end

end

hUserFloor = yline(BER_floor_per_user, '--k', ...
    'One-error resolution per user', ...
    'LabelHorizontalAlignment', 'left');

set(gca, 'YScale', 'log');

grid on;
grid minor;

xlabel('SNR (dB)');
ylabel('Bit Error Rate');

title('BER vs SNR for Individual Users');

legend([hUsers; hUserFloor], ...
    {'User 1', 'User 2', 'User 3', ...
     'One-error resolution'}, ...
    'Location', 'northeast');

ylim([BER_floor_per_user/2, 1]);

saveas(gcf, fullfile(outputDir, ...
    'BER_Per_User_vs_SNR.png'));


%% ========================================================
% 14. TRANSMITTED VS DETECTED BITS AT LOWEST SNR
%% ========================================================

numberOfBitsToPlot = min(30, Nbits);

figure('Name', 'Low SNR Transmitted vs Detected');

for k = 1:K

    subplot(K,1,k);

    stairs(1:numberOfBitsToPlot, ...
        data(k,1:numberOfBitsToPlot), ...
        'LineWidth', 1.5);

    hold on;

    stairs(1:numberOfBitsToPlot, ...
        lowestSNRDetectedBits(k,1:numberOfBitsToPlot), ...
        '--', ...
        'LineWidth', 1.5);

    grid on;

    ylim([-0.2 1.2]);

    ylabel(sprintf('User %d', k));

    title(sprintf('User %d - SNR = %.0f dB', ...
        k, lowestSNR));

    if k == 1

        legend('Transmitted Bits', ...
               'Detected Bits', ...
               'Location', 'best');

    end

    if k == K

        xlabel('Bit Index');

    end

end

sgtitle('Transmitted vs Detected Bits at Lowest SNR');

saveas(gcf, fullfile(outputDir, ...
    'Low_SNR_Transmitted_vs_Detected.png'));


%% ========================================================
% 15. SAVE MATLAB RESULTS
%% ========================================================

save(fullfile(outputDir, 'BER_vs_SNR_Results.mat'), ...
    'SNR_values', ...
    'BER_per_user', ...
    'BER_overall', ...
    'bitErrorsPerUser', ...
    'totalBitErrors', ...
    'measuredSNR', ...
    'noisePowerValues', ...
    'BER_floor_per_user', ...
    'BER_floor_overall', ...
    'lowestSNR', ...
    'lowestSNRDetectedBits', ...
    'lowestSNRDetectedSymbols', ...
    'lowestSNRReceivedSignal', ...
    'lowestSNRNoise');


%% ========================================================
% 16. FINAL STATUS
%% ========================================================

fprintf('\n========================================\n');

fprintf('BER VS SNR SIMULATION COMPLETED.\n');

fprintf('\nResults saved in:\n');

fprintf('%s\n', outputDir);

fprintf('\nGenerated Figures:\n');

fprintf('1. Overall_BER_vs_SNR.png\n');

fprintf('2. BER_Per_User_vs_SNR.png\n');

fprintf('3. Low_SNR_Transmitted_vs_Detected.png\n');

fprintf('\nMATLAB Results:\n');

fprintf('BER_vs_SNR_Results.mat\n');

fprintf('\n========================================\n');