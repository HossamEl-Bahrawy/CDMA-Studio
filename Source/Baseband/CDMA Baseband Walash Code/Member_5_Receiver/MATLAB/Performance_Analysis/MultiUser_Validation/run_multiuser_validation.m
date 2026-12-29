function results = run_multiuser_validation()
%RUN_MULTIUSER_VALIDATION Evaluate DS-CDMA BER as active user count changes.
%
% Place this folder at:
% Member_5_Receiver/MATLAB/Performance_Analysis/MultiUser_Validation/
%
% Uses the existing Member 3 transmitter output and Member 4 AWGN channel.
% The active users are the first K rows of the existing Walsh-code/data set.
% K is swept from 1 to the number of available transmitter users.
%
% The channel SNR is the composite chip-level SNR, consistent with the
% existing apply_awgn_channel implementation used in this project.

clc;
fprintf('\n==============================================\n');
fprintf('       CDMA MULTI-USER PERFORMANCE VALIDATION\n');
fprintf('==============================================\n');

scriptDir = fileparts(mfilename('fullpath'));
performanceDir = fileparts(scriptDir);
member5MatlabDir = fileparts(performanceDir);
member5Dir = fileparts(member5MatlabDir);
projectRoot = fileparts(member5Dir);

member3File = fullfile(projectRoot, ...
    'Member_3_CDMA_Spreading', 'Results', ...
    'Member3_Transmitter_Output.mat');

member4MatlabDir = fullfile(projectRoot, 'Member_4', 'Matlab');

if ~isfile(member3File)
    error('Cannot find Member 3 output file: %s', member3File);
end
if ~isfolder(member4MatlabDir)
    error('Cannot find Member 4 MATLAB folder: %s', member4MatlabDir);
end

addpath(genpath(member5MatlabDir));
addpath(genpath(member4MatlabDir));

if exist('apply_awgn_channel', 'file') ~= 2
    error('apply_awgn_channel.m was not found on the MATLAB path.');
end

S = load(member3File);
requiredFields = {'C','data','K','SF','Nbits','spreadSignals'};
for i = 1:numel(requiredFields)
    if ~isfield(S, requiredFields{i})
        error('Transmitter MAT file is missing variable: %s', requiredFields{i});
    end
end

C_all = S.C;
data_all = S.data;
K_available = S.K;
SF = S.SF;
Nbits = S.Nbits;
spread_all = S.spreadSignals;

assert(isequal(size(C_all), [K_available, SF]), ...
    'C must have dimensions K_available x SF.');
assert(isequal(size(data_all), [K_available, Nbits]), ...
    'data must have dimensions K_available x Nbits.');
assert(size(spread_all,1) == K_available && ...
       size(spread_all,2) == Nbits && ...
       size(spread_all,3) == SF, ...
    'spreadSignals must have dimensions K_available x Nbits x SF.');

% Evaluate all nested active-user populations supported by the saved data.
K_values = 1:K_available;
SNR_values = 0:2:14;
numK = numel(K_values);
numSNR = numel(SNR_values);

berPerUser = zeros(K_available, numK, numSNR);
overallBER = zeros(numK, numSNR);
theoreticalBER = zeros(numK, numSNR);
measuredSNR = zeros(numK, numSNR);
noiseVariance = zeros(numK, numSNR);
bitErrors = zeros(numK, numSNR);

rng(1, 'twister');

fprintf('Available users = %d | SF = %d | Nbits/User = %d\n', ...
    K_available, SF, Nbits);
fprintf('SNR sweep: %g to %g dB\n\n', SNR_values(1), SNR_values(end));

for ki = 1:numK
    K = K_values(ki);

    C = C_all(1:K, :);
    originalBits = data_all(1:K, :);
    activeSpread = spread_all(1:K, :, :);

    % Rebuild composite signal using only the active users.
    compositeSignal = squeeze(sum(activeSpread, 1));
    assert(isequal(size(compositeSignal), [Nbits, SF]), ...
        'Composite signal dimensions are incorrect for K=%d.', K);

    for si = 1:numSNR
        targetSNR = SNR_values(si);

        [receivedSignal, noise, noisePower, measured] = ...
            apply_awgn_channel(compositeSignal, targetSNR);

        % Despread and detect using the active users' assigned codes.
        softSymbols = (receivedSignal * C.') / SF;  % Nbits x K
        detectedBits = (softSymbols >= 0).';         % K x Nbits

        errors = detectedBits ~= originalBits;
        errorsPerUser = sum(errors, 2);

        berPerUser(1:K, ki, si) = errorsPerUser / Nbits;
        bitErrors(ki, si) = sum(errors(:));
        overallBER(ki, si) = bitErrors(ki, si) / (K * Nbits);

        measuredSNR(ki, si) = measured;
        noiseVariance(ki, si) = noisePower;

        % Under the project's real-AWGN normalization:
        % Eb/N0 = SF * SNR_chip_linear / (2*K).
        ebn0Linear = (SF * 10^(targetSNR/10)) / (2*K);
        theoreticalBER(ki, si) = 0.5 * erfc(sqrt(ebn0Linear));

        fprintf(['K=%d | target SNR=%5.1f dB | measured=%5.2f dB | ' ...
            'noise var=%.6g | BER=%.8g | theory=%.8g\n'], ...
            K, targetSNR, measured, noisePower, ...
            overallBER(ki, si), theoreticalBER(ki, si));
    end
    fprintf('\n');
end

results.K_values = K_values;
results.SNR_values = SNR_values;
results.SF = SF;
results.Nbits = Nbits;
results.berPerUser = berPerUser;
results.overallBER = overallBER;
results.theoreticalBER = theoreticalBER;
results.measuredSNR = measuredSNR;
results.noiseVariance = noiseVariance;
results.bitErrors = bitErrors;
results.activeUserAssumption = ...
    'For each K, the first K users/codes in the saved transmitter output are active.';
results.snrDefinition = 'Composite chip-level SNR';

resultsDir = fullfile(member5Dir, 'Results', ...
    'Performance_Analysis', 'MultiUser_Validation');
if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

save(fullfile(resultsDir, 'MultiUser_Validation_Results.mat'), ...
    'results', '-v7.3');

plot_multiuser_validation(results, resultsDir);

fprintf('==============================================\n');
fprintf('MULTI-USER VALIDATION SCRIPT COMPLETED.\n');
fprintf('Results saved to:\n%s\n', resultsDir);
fprintf('==============================================\n');

end
