%% =========================================================
%  MULTI-USER CDMA SYSTEM
%  MEMBER 5 - NOISELESS RECEIVER
%
%  Functions:
%  1. Despreading
%  2. BPSK Detection
%  3. BER Calculation
%  4. Performance Visualization
%
%  Channel: Ideal Noiseless Channel
%% =========================================================

clc;
clear;
close all;

fprintf('\n========================================\n');
fprintf(' MULTI-USER CDMA - NOISELESS RECEIVER\n');
fprintf('========================================\n');

%% 1. PROJECT PATHS

% Get the directory containing main.m
scriptDir = fileparts(mfilename('fullpath'));

% Get Member 5 directory
member5Dir = fileparts(scriptDir);

% Get main project directory
projectRoot = fileparts(member5Dir);

% Define Member 3 Results directory
member3Results = fullfile(projectRoot, ...
    'Member_3_CDMA_Spreading', 'Results');

% Define Member 4 Results directory
member4Results = fullfile(projectRoot, ...
    'Member_4', 'Results');

% Define Member 5 Results directory
outputDir = fullfile(member5Dir, 'Results');

% Add Member 5 MATLAB functions to MATLAB Path
addpath(scriptDir);

% Create Results directory if it does not exist
if ~exist(outputDir, 'dir')
    mkdir(outputDir);
end

% Define input files
member3File = fullfile(member3Results, ...
    'Member3_Transmitter_Output.mat');

member4File = fullfile(member4Results, ...
    'Member4_Channel_Output.mat');

% Verify input files
assert(isfile(member3File), ...
    'Member 3 transmitter output file not found.');

assert(isfile(member4File), ...
    'Member 4 channel output file not found.');

fprintf('\nProject paths configured successfully.\n');

fprintf('Project Root:\n%s\n', projectRoot);

%% 2. LOAD TRANSMITTER DATA

load(member3File, ...
    'C', 'bpskSymbols', 'data', 'K', 'SF', 'Nbits');

fprintf('\nTransmitter data loaded successfully.\n');

%% 3. LOAD RECEIVED SIGNAL

load(member4File, ...
    'receivedSignal');

fprintf('Received signal loaded successfully.\n');

%% 4. VERIFY INPUT DIMENSIONS

assert(isequal(size(C), [K SF]), ...
    'Invalid Walsh code dimensions.');

assert(isequal(size(bpskSymbols), [K Nbits]), ...
    'Invalid BPSK symbols dimensions.');

assert(isequal(size(data), [K Nbits]), ...
    'Invalid original data dimensions.');

assert(isequal(size(receivedSignal), [Nbits SF]), ...
    'Invalid received signal dimensions.');

fprintf('\nInput dimensions verified.\n');

%% 5. DESPREADING

despreadSymbols = despread_cdma_signal_new(receivedSignal, C);

fprintf('\nDespreading completed.\n');

%% 6. BPSK DETECTION

[detectedSymbols, detectedBits] = ...
    detect_bpsk_symbols(despreadSymbols);

fprintf('BPSK detection completed.\n');

%% 7. SYMBOL ERROR CALCULATION

symbolErrors = sum(detectedSymbols(:) ~= bpskSymbols(:));

fprintf('\nSymbol Errors: %d\n', symbolErrors);

%% 8. BER CALCULATION

[BER_per_user, BER_overall, bitErrors_per_user] = ...
    calculate_cdma_ber(detectedBits, data);

totalBitErrors = sum(bitErrors_per_user);

fprintf('\n========== NOISELESS RESULTS ==========\n');

fprintf('Number of Users: %d\n', K);
fprintf('Bits per User: %d\n', Nbits);
fprintf('Total Transmitted Bits: %d\n', K*Nbits);
fprintf('Spreading Factor: %d\n', SF);

fprintf('\nBit Errors per User:\n');

for user = 1:K

    fprintf('User %d: %d errors | BER = %.6f\n', ...
        user, bitErrors_per_user(user), BER_per_user(user));

end

fprintf('\nTotal Bit Errors: %d\n', totalBitErrors);

fprintf('Overall BER: %.6f\n', BER_overall);

%% 9. VERIFY RECEIVER PERFORMANCE

assert(symbolErrors == 0, ...
    'Symbol detection failed.');

assert(totalBitErrors == 0, ...
    'Bit detection failed.');

fprintf('\nNOISELESS RECEIVER TEST PASSED!\n');

%% 10. PLOT DETECTED BITS

numberOfBitsToPlot = min(50, Nbits);

figure('Name', 'Detected Bits', ...
    'Color', 'w', ...
    'Position', [100 100 900 650]);

for user = 1:K

    subplot(K, 1, user);

    stairs(1:numberOfBitsToPlot, ...
        detectedBits(user, 1:numberOfBitsToPlot), ...
        'LineWidth', 1.5);

    ylim([-0.2 1.2]);
    xlim([1 numberOfBitsToPlot]);

    yticks([0 1]);

    grid on;

    ylabel('Bit');

    title(sprintf('Detected Bits - User %d', user));

    if user == K
        xlabel('Bit Index');
    end

end

sgtitle('BPSK Detected Bits - Ideal Noiseless Channel');

saveas(gcf, fullfile(outputDir, 'Detected_Bits.png'));

%% 11. PLOT ORIGINAL VS DETECTED BITS

numberOfComparisonBits = min(30, Nbits);

figure('Name', 'Original vs Detected Bits', ...
    'Color', 'w', ...
    'Position', [150 150 900 650]);

for user = 1:K

    subplot(K, 1, user);

    stairs(1:numberOfComparisonBits, ...
        data(user, 1:numberOfComparisonBits), ...
        'LineWidth', 1.5);

    hold on;

    stairs(1:numberOfComparisonBits, ...
        detectedBits(user, 1:numberOfComparisonBits), ...
        '--', 'LineWidth', 1.5);

    grid on;

    ylim([-0.2 1.2]);
    xlim([1 numberOfComparisonBits]);

    yticks([0 1]);

    ylabel('Bit');

    title(sprintf('User %d', user));

    if user == 1
        legend('Original Bits', 'Detected Bits', ...
            'Location', 'best');
    end

    if user == K
        xlabel('Bit Index');
    end

end

sgtitle('Original vs Detected Bits - Noiseless Channel');

saveas(gcf, fullfile(outputDir, ...
    'Original_vs_Detected_Bits.png'));

%% 12. PLOT BER PER USER

figure('Name', 'BER per User', ...
    'Color', 'w', ...
    'Position', [200 200 800 500]);

bar(1:K, BER_per_user, 0.5);

grid on;
hold on;

xlabel('User Number');
ylabel('Bit Error Rate');

title('BER per User - Ideal Noiseless Channel');

xticks(1:K);

xticklabels({'User 1', 'User 2', 'User 3'});

ylim([0 0.1]);

for user = 1:K

    text(user, 0.015, ...
        sprintf('BER = %.4f\nErrors = %d', ...
        BER_per_user(user), bitErrors_per_user(user)), ...
        'HorizontalAlignment', 'center', ...
        'FontWeight', 'bold', ...
        'FontSize', 10);

end

saveas(gcf, fullfile(outputDir, 'BER_Per_User.png'));

%% 13. PLOT OVERALL BER

figure('Name', 'Overall BER', ...
    'Color', 'w', ...
    'Position', [250 250 800 500]);

bar(1, BER_overall, 0.5);

grid on;
hold on;

xlabel('System');
ylabel('Bit Error Rate');

title('Overall BER - Ideal Noiseless Channel');

xticks(1);

xticklabels({'Multi-User CDMA'});

ylim([0 0.1]);

text(1, 0.015, ...
    sprintf('BER = %.4f\nErrors = %d / %d', ...
    BER_overall, totalBitErrors, K*Nbits), ...
    'HorizontalAlignment', 'center', ...
    'FontWeight', 'bold', ...
    'FontSize', 12);

saveas(gcf, fullfile(outputDir, 'Overall_BER.png'));

%% 14. SAVE RECEIVER RESULTS

save(fullfile(outputDir, 'Noiseless_Receiver_Results.mat'), ...
    'despreadSymbols', ...
    'detectedSymbols', ...
    'detectedBits', ...
    'BER_per_user', ...
    'BER_overall', ...
    'bitErrors_per_user', ...
    'totalBitErrors', ...
    'symbolErrors', ...
    'K', 'SF', 'Nbits');

fprintf('\nFigures and results saved successfully.\n');

fprintf('\nOutput Directory:\n%s\n', outputDir);

fprintf('\n========================================\n');
fprintf(' MAIN SCRIPT COMPLETED SUCCESSFULLY\n');
fprintf('========================================\n');