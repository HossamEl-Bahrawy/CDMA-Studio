function results = run_sf_analysis()
%RUN_SF_ANALYSIS Study spreading-factor effects on DS-CDMA performance.
%
% Expected placement:
% Member_5_Receiver/MATLAB/Performance_Analysis/SF_Analysis/
%
% Uses K=3 fixed users and compares SF=4 and SF=8.
% SF=8 uses the exact codes saved by the existing transmitter.
% SF=4 uses the first K rows of the Sylvester Walsh-Hadamard matrix H4.
% The data bits are identical across SF cases.
%
% The existing Member 4 AWGN channel is used. SNR is composite chip-level
% SNR, consistent with the project's channel implementation.

clc;
fprintf('\n==============================================\n');
fprintf('       CDMA SPREADING FACTOR ANALYSIS\n');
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

C_saved = S.C;
data = S.data;
K = S.K;
SF_saved = S.SF;
Nbits = S.Nbits;

assert(K == 3, ...
    'This analysis is configured for the current three-user project baseline.');
assert(SF_saved == 8, ...
    'Expected the current saved Stage 1 baseline to use SF=8.');
assert(isequal(size(data), [K, Nbits]), ...
    'Transmitted data must have dimensions K x Nbits.');

% Validate the existing SF=8 spreading codes and use them unchanged.
assert(isequal(size(C_saved), [K, SF_saved]), ...
    'Saved spreading-code matrix has unexpected dimensions.');
assert(all(abs(C_saved(:)) == 1), ...
    'Saved spreading codes must be bipolar.');

% SF=4 is generated from the Sylvester Walsh-Hadamard construction.
SF_values = [4, 8];
C4_all = generate_walsh_codes(4);
C4 = C4_all(1:K, :);

% Ensure SF=4 code rows are mutually orthogonal.
orthogonalityError = norm(C4 * C4.' - 4*eye(K), 'fro');
assert(orthogonalityError < 1e-10, ...
    'Generated SF=4 Walsh codes are not mutually orthogonal.');

C_set = {C4, C_saved};

SNR_values = 0:2:14;
numSF = numel(SF_values);
numSNR = numel(SNR_values);

overallBER = zeros(numSF, numSNR);
berPerUser = zeros(K, numSF, numSNR);
theoreticalBER = zeros(numSF, numSNR);
measuredSNR = zeros(numSF, numSNR);
noiseVariance = zeros(numSF, numSNR);
measuredDespreadVariance = zeros(K, numSF, numSNR);
theoreticalDespreadVariance = zeros(numSF, numSNR);
processingGain_dB = 10*log10(SF_values);

rng(1, 'twister');

fprintf('K = %d | Nbits/User = %d\n', K, Nbits);
fprintf('Spreading factors: %s\n', mat2str(SF_values));
fprintf('SNR sweep: %g to %g dB\n\n', SNR_values(1), SNR_values(end));

for fi = 1:numSF
    SF = SF_values(fi);
    C = C_set{fi};

    % Spread the same BPSK data using the current SF.
    bpskSymbols = 2*double(data) - 1;  % 0 -> -1, 1 -> +1
    spreadSignals = zeros(K, Nbits, SF);

    for user = 1:K
        spreadSignals(user,:,:) = ...
            reshape(bpskSymbols(user,:).', 1, Nbits, 1) .* ...
            reshape(C(user,:), 1, 1, SF);
    end

    compositeSignal = squeeze(sum(spreadSignals, 1));
    assert(isequal(size(compositeSignal), [Nbits, SF]), ...
        'Composite signal dimensions are incorrect for SF=%d.', SF);

    signalPower = mean(compositeSignal(:).^2);

    fprintf('--- SF = %d | Processing Gain = %.2f dB ---\n', ...
        SF, processingGain_dB(fi));

    for si = 1:numSNR
        targetSNR = SNR_values(si);

        [receivedSignal, noise, noisePower, measured] = ...
            apply_awgn_channel(compositeSignal, targetSNR);

        % Receiver despreading and BPSK hard decision.
        softSymbols = (receivedSignal * C.') / SF;  % Nbits x K
        detectedBits = (softSymbols >= 0).';         % K x Nbits

        errors = detectedBits ~= data;
        errorsPerUser = sum(errors, 2);

        berPerUser(:, fi, si) = errorsPerUser / Nbits;
        overallBER(fi, si) = sum(errors(:)) / (K*Nbits);

        measuredSNR(fi, si) = measured;
        noiseVariance(fi, si) = noisePower;

        % Noise variance after normalized Walsh despreading.
        measuredDespreadVariance(:, fi, si) = ...
            var((noise * C.') / SF, 1, 1).';
        theoreticalDespreadVariance(fi, si) = noisePower / SF;

        % Project-specific theoretical model for real AWGN:
        % Eb/N0 = SF * SNR_chip_linear / (2*K).
        ebn0Linear = SF * 10^(targetSNR/10) / (2*K);
        theoreticalBER(fi, si) = 0.5 * erfc(sqrt(ebn0Linear));

        fprintf(['SNR=%5.1f dB | measured=%5.2f dB | ' ...
            'noiseVar=%.6g | despreadVarTheory=%.6g | ' ...
            'BER=%.8g | theory=%.8g\n'], ...
            targetSNR, measured, noisePower, ...
            theoreticalDespreadVariance(fi, si), ...
            overallBER(fi, si), theoreticalBER(fi, si));
    end
    fprintf('\n');
end

results.K = K;
results.Nbits = Nbits;
results.SF_values = SF_values;
results.SNR_values = SNR_values;
results.processingGain_dB = processingGain_dB;
results.overallBER = overallBER;
results.berPerUser = berPerUser;
results.theoreticalBER = theoreticalBER;
results.measuredSNR = measuredSNR;
results.noiseVariance = noiseVariance;
results.measuredDespreadVariance = measuredDespreadVariance;
results.theoreticalDespreadVariance = theoreticalDespreadVariance;
results.C_SF4 = C4;
results.C_SF8 = C_saved;
results.data = data;
results.snrDefinition = 'Composite chip-level SNR';
results.assumptions = ...
    'K=3 synchronous users, perfect synchronization, equal power, real AWGN, coherent BPSK.';

resultsDir = fullfile(member5Dir, 'Results', ...
    'Performance_Analysis', 'SF_Analysis');
if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

save(fullfile(resultsDir, 'SF_Analysis_Results.mat'), ...
    'results', '-v7.3');

plot_sf_analysis(results, resultsDir);

fprintf('==============================================\n');
fprintf('SPREADING FACTOR ANALYSIS SCRIPT COMPLETED.\n');
fprintf('Results saved to:\n%s\n', resultsDir);
fprintf('==============================================\n');

end
