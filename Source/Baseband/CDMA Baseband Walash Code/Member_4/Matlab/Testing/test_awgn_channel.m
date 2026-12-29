
%% TEST_AWGN_CHANNEL
% Tests the AWGN channel using Member 4 actual output.
% SNR = 10 dB

clc;
clear;

fprintf('========================================\n');
fprintf('       AWGN CHANNEL TEST - 10 dB\n');
fprintf('========================================\n\n');

%% 1. Locate Project Folders

% Get the directory containing this script
scriptDir = fileparts(mfilename('fullpath'));

% Testing -> MATLAB -> Member_4
member4Dir = fileparts(fileparts(scriptDir));

% Input and output paths
inputFile = fullfile(member4Dir, ...
    'Results', 'Member4_Channel_Output.mat');

outputDir = fullfile(member4Dir, 'Results');

%% 2. Check Input File

if exist(inputFile, 'file') ~= 2
    error(['Input file not found:\n%s\n' ...
        'Check that Member4_Channel_Output.mat exists ' ...
        'inside Member_4/Results.'], inputFile);
end

loadedData = load(inputFile);

if ~isfield(loadedData, 'compositeSignal')
    error('compositeSignal variable is missing from the MAT file.');
end

compositeSignal = loadedData.compositeSignal;

fprintf('Input file loaded successfully.\n');

%% 3. Verify Input Signal

if ~isnumeric(compositeSignal) || ...
        ~isreal(compositeSignal) || ...
        isempty(compositeSignal) || ...
        ~ismatrix(compositeSignal) || ...
        any(~isfinite(compositeSignal(:)))

    error('Invalid composite signal.');
end

[Nbits, SF] = size(compositeSignal);

fprintf('Input dimensions: %d x %d\n', Nbits, SF);

%% 4. Set SNR

SNR_dB = 10;

% Fixed seed for reproducible testing
rng(1, 'twister');

fprintf('Target SNR: %.2f dB\n', SNR_dB);

%% 5. Apply AWGN Channel

[receivedSignal, noise, noisePower] = ...
    apply_awgn_channel(compositeSignal, SNR_dB);

fprintf('PASS: AWGN generation completed.\n');

%% 6. Verify Output Dimensions

assert(isequal(size(receivedSignal), ...
    size(compositeSignal)), ...
    'Output dimensions are incorrect.');

fprintf('PASS: Output dimensions verified.\n');

%% 7. Verify Noise Addition

assert(isequal(receivedSignal, ...
    compositeSignal + noise), ...
    'Noise addition verification failed.');

fprintf('PASS: Noise addition verified.\n');

%% 8. Verify Signal Validity

assert(all(isfinite(receivedSignal(:))), ...
    'Received signal contains NaN or Inf.');

assert(all(isfinite(noise(:))), ...
    'Noise contains NaN or Inf.');

fprintf('PASS: Signal validity verified.\n');

%% 9. Calculate Actual SNR

signalPower = mean(compositeSignal(:).^2);

measuredNoisePower = mean(noise(:).^2);

measuredSNR = 10 * log10( ...
    signalPower / measuredNoisePower);

fprintf('\n========== AWGN PARAMETERS ==========\n');

fprintf('Signal Power       : %.6f\n', signalPower);
fprintf('Theoretical Noise Power: %.6f\n', noisePower);
fprintf('Measured Noise Power   : %.6f\n', measuredNoisePower);
fprintf('Target SNR         : %.2f dB\n', SNR_dB);
fprintf('Measured SNR       : %.2f dB\n', measuredSNR);

%% 10. Display Signal Samples

fprintf('\nOriginal Composite Signal - First 5 Bits:\n');
disp(compositeSignal(1:min(5,Nbits), :));

fprintf('Generated Noise - First 5 Bits:\n');
disp(noise(1:min(5,Nbits), :));

fprintf('Received Signal - First 5 Bits:\n');
disp(receivedSignal(1:min(5,Nbits), :));

%% 11. Save AWGN Results

if ~exist(outputDir, 'dir')
    mkdir(outputDir);
end

outputFile = fullfile(outputDir, ...
    'Member4_AWGN_Output.mat');

save(outputFile, ...
    'compositeSignal', ...
    'receivedSignal', ...
    'noise', ...
    'noisePower', ...
    'signalPower', ...
    'SNR_dB', ...
    'measuredSNR');

fprintf('\nOutput saved successfully:\n%s\n', outputFile);

%% 12. Final Test Result

fprintf('\n========================================\n');
fprintf('       ALL AWGN TESTS PASSED\n');
fprintf('========================================\n');
