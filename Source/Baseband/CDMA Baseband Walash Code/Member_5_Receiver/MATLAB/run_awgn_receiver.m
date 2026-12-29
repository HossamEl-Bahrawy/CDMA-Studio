clc;
clear;
close all;

%% ========================================================
%  MULTI-USER CDMA - AWGN RECEIVER INTEGRATION TEST
%
%  Member 5: Receiver and BER Analysis
%  Channel: AWGN
%
%  Functions:
%  1. Despreading
%  2. BPSK Detection
%  3. Error Calculation
%  4. BER Calculation
%  5. Performance Visualization
%% ========================================================

fprintf('\n========================================\n');
fprintf('       AWGN RECEIVER INTEGRATION TEST\n');
fprintf('========================================\n');


%% 1. DEFINE PROJECT PATHS

% Directory containing this script
scriptDir = fileparts(mfilename('fullpath'));

% Member 5 directory
member5Dir = fileparts(scriptDir);

% Project root directory
projectRoot = fileparts(member5Dir);

% Member 5 Receiver functions directory
receiverDir = fullfile(scriptDir, 'Receiver');

% Member 3 Results directory
member3Results = fullfile(projectRoot, ...
    'Member_3_CDMA_Spreading', ...
    'Results');

% Member 4 Results directory
member4Results = fullfile(projectRoot, ...
    'Member_4', ...
    'Results');

% Member 5 Results directory
outputDir = fullfile(member5Dir, 'Results');

% Add Receiver functions to MATLAB Path
assert(isfolder(receiverDir), ...
    'Member 5 Receiver folder not found.');

addpath(scriptDir);
addpath(receiverDir);

% Create output directory
if ~exist(outputDir, 'dir')
    mkdir(outputDir);
end

fprintf('\nProject paths configured successfully.\n');

fprintf('\nProject Root:\n%s\n', projectRoot);


%% 2. DEFINE INPUT FILE PATHS

% Member 3 Transmitter Output
member3File = fullfile(member3Results, ...
    'Member3_Transmitter_Output.mat');

% Member 4 AWGN Output
member4File = fullfile(member4Results, ...
    'Member4_AWGN_Output.mat');


%% 3. VERIFY REQUIRED FILES

assert(isfile(member3File), ...
    'Member 3 transmitter output file not found.');

assert(isfile(member4File), ...
    'Member 4 AWGN output file not found.');

fprintf('\nPASS: Member 3 output file found.\n');
fprintf('PASS: Member 4 AWGN output file found.\n');


%% 4. LOAD TRANSMITTER DATA

S3 = load(member3File, ...
    'C', 'bpskSymbols', 'data', 'K', 'SF', 'Nbits');

requiredFields3 = ...
    {'C', 'bpskSymbols', 'data', 'K', 'SF', 'Nbits'};

for i = 1:numel(requiredFields3)

    assert(isfield(S3, requiredFields3{i}), ...
        'Missing Member 3 variable: %s', ...
        requiredFields3{i});

end

C = S3.C;
bpskSymbols = S3.bpskSymbols;
data = S3.data;

K = S3.K;
SF = S3.SF;
Nbits = S3.Nbits;

fprintf('\nTransmitter data loaded successfully.\n');


%% 5. LOAD AWGN CHANNEL OUTPUT

S4 = load(member4File);

requiredFields4 = ...
    {'receivedSignal', 'SNR_dB', 'measuredSNR'};

for i = 1:numel(requiredFields4)

    assert(isfield(S4, requiredFields4{i}), ...
        'Missing Member 4 variable: %s', ...
        requiredFields4{i});

end

receivedSignal = S4.receivedSignal;

SNR_dB = S4.SNR_dB;

measuredSNR = S4.measuredSNR;

fprintf('AWGN received signal loaded successfully.\n');


%% 6. DISPLAY AND VERIFY RECEIVED SIGNAL DIMENSIONS

fprintf('\n========================================\n');
fprintf('       RECEIVED SIGNAL DEBUG\n');
fprintf('========================================\n');

expectedDimensions = [Nbits, SF];

actualDimensions = size(receivedSignal);

fprintf('Expected dimensions: [%d %d]\n', ...
    Nbits, SF);

fprintf('Actual dimensions: ');

disp(actualDimensions);

fprintf('Number of dimensions: %d\n', ...
    ndims(receivedSignal));

fprintf('Number of elements: %d\n', ...
    numel(receivedSignal));

fprintf('Data type: %s\n', class(receivedSignal));


%% 7. NORMALIZE RECEIVED SIGNAL ORIENTATION

% Expected format:
% Rows    = Nbits
% Columns = SF

if isequal(size(receivedSignal), [Nbits, SF])

    fprintf('\nPASS: Received signal dimensions are correct.\n');

elseif isequal(size(receivedSignal), [SF, Nbits])

    fprintf('\nWARNING: Received signal is transposed.\n');

    receivedSignal = receivedSignal.';

    fprintf('Received signal transposed successfully.\n');

else

    fprintf('\nERROR: Received signal dimensions are incompatible.\n');

    fprintf('Expected: [%d x %d]\n', Nbits, SF);

    fprintf('Actual: [%s]\n', ...
        num2str(size(receivedSignal)));

    fprintf('Total elements: %d\n', ...
        numel(receivedSignal));

    error(['Cannot safely determine the chip/bit arrangement. ' ...
        'Check Member 4 output before continuing.']);

end


%% 8. VERIFY ALL INPUT DIMENSIONS

assert(isequal(size(receivedSignal), [Nbits, SF]), ...
    'Received signal dimensions are incorrect.');

assert(isequal(size(C), [K, SF]), ...
    'Spreading code dimensions are incorrect.');

assert(isequal(size(data), [K, Nbits]), ...
    'Original data dimensions are incorrect.');

assert(isequal(size(bpskSymbols), [K, Nbits]), ...
    'BPSK symbol dimensions are incorrect.');

fprintf('\nPASS: All input dimensions verified.\n');


%% 9. VERIFY INPUT VALUES

assert(all(isfinite(receivedSignal(:))), ...
    'Received signal contains invalid values.');

assert(all(isfinite(C(:))), ...
    'Spreading codes contain invalid values.');

assert(all(data(:) == 0 | data(:) == 1), ...
    'Original data must contain binary values.');

assert(all(bpskSymbols(:) == -1 | bpskSymbols(:) == 1), ...
    'BPSK symbols must contain -1 or +1.');

fprintf('PASS: Input values verified.\n');


%% 10. DISPLAY SYSTEM INFORMATION

fprintf('\n========================================\n');
fprintf('          SYSTEM INFORMATION\n');
fprintf('========================================\n');

fprintf('Number of Users       : %d\n', K);

fprintf('Bits per User         : %d\n', Nbits);

fprintf('Total Transmitted Bits: %d\n', K*Nbits);

fprintf('Spreading Factor      : %d\n', SF);

fprintf('Target SNR             : %.2f dB\n', SNR_dB);

fprintf('Measured SNR           : %.2f dB\n', measuredSNR);


%% 11. DESPREADING

fprintf('\n========================================\n');
fprintf('             DESPREADING\n');
fprintf('========================================\n');

despreadSymbols = ...
    despread_cdma_signal_new(receivedSignal, C);

assert(isequal(size(despreadSymbols), [K, Nbits]), ...
    'Despreading output dimensions are incorrect.');

fprintf('Despreading completed successfully.\n');

fprintf('Despread symbols dimensions: [%d x %d]\n', ...
    size(despreadSymbols,1), ...
    size(despreadSymbols,2));


%% 12. BPSK DETECTION

fprintf('\n========================================\n');
fprintf('           BPSK DETECTION\n');
fprintf('========================================\n');

[detectedSymbols, detectedBits] = ...
    detect_bpsk_symbols(despreadSymbols);

assert(isequal(size(detectedSymbols), [K, Nbits]), ...
    'Detected symbols dimensions are incorrect.');

assert(isequal(size(detectedBits), [K, Nbits]), ...
    'Detected bits dimensions are incorrect.');

fprintf('BPSK detection completed successfully.\n');


%% 13. ERROR CALCULATION

symbolErrorMatrix = detectedSymbols ~= bpskSymbols;

symbolErrorsPerUser = sum(symbolErrorMatrix, 2);

totalSymbolErrors = sum(symbolErrorsPerUser);

fprintf('\nSymbol error calculation completed.\n');


%% 14. BER CALCULATION

[BER_per_user, BER_overall, bitErrorsPerUser] = ...
    calculate_cdma_ber(detectedBits, data);

totalBitErrors = sum(bitErrorsPerUser);

fprintf('BER calculation completed.\n');


%% 15. DISPLAY RESULTS

fprintf('\n========================================\n');
fprintf('          AWGN RECEIVER RESULTS\n');
fprintf('========================================\n');

fprintf('\nNumber of Users: %d\n', K);

fprintf('Bits per User: %d\n', Nbits);

fprintf('Spreading Factor: %d\n', SF);

fprintf('\nTarget SNR   : %.2f dB\n', SNR_dB);

fprintf('Measured SNR : %.2f dB\n', measuredSNR);

fprintf('\nTotal Symbol Errors: %d\n', totalSymbolErrors);

fprintf('Total Bit Errors   : %d\n', totalBitErrors);


fprintf('\n---------- BER PER USER ----------\n');

for k = 1:K

    fprintf('\nUser %d:\n', k);

    fprintf('Symbol Errors = %d\n', ...
        symbolErrorsPerUser(k));

    fprintf('Bit Errors    = %d\n', ...
        bitErrorsPerUser(k));

    fprintf('BER           = %.8g\n', ...
        BER_per_user(k));

end

fprintf('\n----------------------------------\n');

fprintf('Overall BER = %.8g\n', BER_overall);

fprintf('========================================\n');


%% 16. PLOT BER PER USER

figure('Name', 'AWGN BER Per User', ...
    'Color', 'w');

bar(1:K, BER_per_user);

grid on;

xlabel('User');

ylabel('Bit Error Rate');

title(sprintf('BER per User - AWGN Channel (SNR = %.1f dB)', ...
    SNR_dB));

xticks(1:K);

for k = 1:K

    text(k, BER_per_user(k), ...
        sprintf('%.5f', BER_per_user(k)), ...
        'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'bottom');

end

saveas(gcf, fullfile(outputDir, ...
    'AWGN_BER_Per_User.png'));


%% 17. PLOT DETECTED BITS

numberOfBitsToPlot = min(50, Nbits);

figure('Name', 'AWGN Detected Bits', ...
    'Color', 'w');

for k = 1:K

    subplot(K, 1, k);

    stairs(1:numberOfBitsToPlot, ...
        detectedBits(k, 1:numberOfBitsToPlot), ...
        'LineWidth', 1.2);

    ylim([-0.2 1.2]);

    grid on;

    ylabel(sprintf('User %d', k));

    if k == 1

        title('Detected Bits - AWGN Channel');

    end

    if k == K

        xlabel('Bit Index');

    end

end

saveas(gcf, fullfile(outputDir, ...
    'AWGN_Detected_Bits.png'));


%% 18. PLOT TRANSMITTED VS DETECTED BITS

numberOfComparisonBits = min(30, Nbits);

figure('Name', 'Transmitted vs Detected Bits', ...
    'Color', 'w', ...
    'Position', [150 150 900 650]);

for k = 1:K

    subplot(K, 1, k);

    stairs(1:numberOfComparisonBits, ...
        data(k, 1:numberOfComparisonBits), ...
        'LineWidth', 1.5);

    hold on;

    stairs(1:numberOfComparisonBits, ...
        detectedBits(k, 1:numberOfComparisonBits), ...
        '--', ...
        'LineWidth', 1.5);

    grid on;

    ylim([-0.2 1.2]);

    xlim([1 numberOfComparisonBits]);

    yticks([0 1]);

    ylabel('Bit');

    title(sprintf('User %d', k));

    if k == 1

        legend('Transmitted Bits', ...
            'Detected Bits', ...
            'Location', 'best');

    end

    if k == K

        xlabel('Bit Index');

    end

end

sgtitle('Transmitted vs Detected Bits - AWGN Channel');

saveas(gcf, fullfile(outputDir, ...
    'AWGN_Transmitted_vs_Detected_Bits.png'));


%% 19. SAVE MATLAB RESULTS

save(fullfile(outputDir, 'AWGN_Receiver_Results.mat'), ...
    'despreadSymbols', ...
    'detectedSymbols', ...
    'detectedBits', ...
    'symbolErrorsPerUser', ...
    'bitErrorsPerUser', ...
    'totalSymbolErrors', ...
    'totalBitErrors', ...
    'BER_per_user', ...
    'BER_overall', ...
    'SNR_dB', ...
    'measuredSNR', ...
    'K', 'SF', 'Nbits');


%% 20. FINAL STATUS

fprintf('\n========================================\n');

fprintf('AWGN RECEIVER TEST COMPLETED.\n');

fprintf('\nResults saved successfully in:\n');

fprintf('%s\n', outputDir);

fprintf('\nGenerated Figures:\n');

fprintf('1. AWGN_BER_Per_User.png\n');

fprintf('2. AWGN_Detected_Bits.png\n');

fprintf('3. AWGN_Transmitted_vs_Detected_Bits.png\n');

fprintf('\n========================================\n');