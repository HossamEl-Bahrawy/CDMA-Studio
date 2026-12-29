clc;
clear;
close all;

%% MULTI-USER DS-CDMA PERFORMANCE ANALYSIS
% Member 5 - Performance Analysis
% Uses existing Member 3 transmitter output and Member 4 AWGN function.
% Does not modify the transmitter, channel, or receiver implementations.

scriptDir = fileparts(mfilename('fullpath'));
member5MatlabDir = fileparts(scriptDir); % .../Member_5_Receiver/MATLAB
member5Dir = fileparts(member5MatlabDir);
projectRoot = fileparts(member5Dir);

member3ResultsDir = fullfile(projectRoot, ...
    'Member_3_CDMA_Spreading','Results');
member4MatlabDir = fullfile(projectRoot,'Member_4','Matlab');
outputDir = fullfile(member5Dir,'Results','Performance_Analysis');

addpath(member5MatlabDir);
addpath(scriptDir);
assert(isfolder(member4MatlabDir), 'Member 4 MATLAB folder not found: %s', member4MatlabDir);
addpath(member4MatlabDir);

member3File = fullfile(member3ResultsDir,'Member3_Transmitter_Output.mat');
assert(isfile(member3File), 'Member 3 output not found: %s', member3File);
assert(exist('apply_awgn_channel','file') == 2, ...
    'apply_awgn_channel.m not found on MATLAB path.');

if ~isfolder(outputDir)
    mkdir(outputDir);
end

fprintf('\n==============================================\n');
fprintf('       CDMA PERFORMANCE ANALYSIS\n');
fprintf('==============================================\n');

%% 1. Load and validate transmitter data
tx = load(member3File,'C','data','bpskSymbols','K','SF','Nbits');
requiredFields = {'C','data','bpskSymbols','K','SF','Nbits'};
for q = 1:numel(requiredFields)
    assert(isfield(tx,requiredFields{q}), ...
        'Missing variable "%s" in Member 3 output.', requiredFields{q});
end

C = tx.C;
data = tx.data;
K = tx.K;
SF = tx.SF;
Nbits = tx.Nbits;

assert(isequal(size(C),[K SF]), 'Walsh code dimensions are inconsistent.');
assert(isequal(size(data),[K Nbits]), 'Data dimensions are inconsistent.');
assert(isequal(size(tx.bpskSymbols),[K Nbits]), 'BPSK dimensions are inconsistent.');
assert(K == 3 && SF == 8, ...
    'This analysis is configured for the agreed baseline K=3, SF=8.');
assert(Nbits > 0 && Nbits == floor(Nbits), 'Nbits must be a positive integer.');

% Composite signal is reconstructed from the already-saved spread data.
% This avoids relying on a stale composite signal from a different channel run.
spreadFile = fullfile(member3ResultsDir,'Member3_Transmitter_Output.mat');
txAll = load(spreadFile,'spreadSignals');
assert(isfield(txAll,'spreadSignals'), ...
    'spreadSignals is missing from Member 3 output.');
spreadSignals = txAll.spreadSignals;
assert(isequal(size(spreadSignals),[K Nbits SF]), ...
    'spreadSignals must have dimensions K x Nbits x SF.');

compositeSignal = squeeze(sum(spreadSignals,1));
assert(isequal(size(compositeSignal),[Nbits SF]), ...
    'Reconstructed composite signal has unexpected dimensions.');

%% 2. SNR sweep and preallocate
SNR_values = 0:2:14;
nSNR = numel(SNR_values);

BER_per_user = zeros(K,nSNR);
BER_overall = zeros(1,nSNR);
bitErrorsPerUser = zeros(K,nSNR);
totalBitErrors = zeros(1,nSNR);
measuredSNR = zeros(1,nSNR);
noisePowerValues = zeros(1,nSNR);
noiseVarianceMeasured = zeros(1,nSNR);
noiseMeanMeasured = zeros(1,nSNR);
despreadVarianceMeasured = zeros(K,nSNR);
despreadVarianceTheory = zeros(1,nSNR);
EbN0_dB = zeros(1,nSNR);
EbN0_linear = zeros(1,nSNR);
BER_theory = zeros(1,nSNR);

rng(1,'twister');

fprintf('\nK = %d | SF = %d | Nbits/User = %d\n',K,SF,Nbits);
fprintf('SNR sweep: %g to %g dB\n',SNR_values(1),SNR_values(end));

%% 3. Run channel, receiver and performance analysis
for s = 1:nSNR
    currentSNR = SNR_values(s);

    [receivedSignal, noise, noisePower, measuredSNR(s)] = ...
        apply_awgn_channel(compositeSignal,currentSNR);

    assert(isequal(size(receivedSignal),[Nbits SF]), ...
        'Received signal dimensions are incorrect at SNR %.1f dB.',currentSNR);
    assert(isequal(size(noise),[Nbits SF]), ...
        'Noise dimensions are incorrect at SNR %.1f dB.',currentSNR);

    % AWGN variance analysis before despreading
    awgnStats = analyze_awgn_variance(noise,noisePower,currentSNR);
    noisePowerValues(s) = noisePower;
    noiseVarianceMeasured(s) = awgnStats.measuredVariance;
    noiseMeanMeasured(s) = awgnStats.measuredMean;

    % Despread noise variance analysis using the exact same noise realization
    despreadStats = analyze_despread_variance(noise,C,noisePower);
    despreadVarianceMeasured(:,s) = despreadStats.measuredVariancePerUser;
    despreadVarianceTheory(s) = despreadStats.theoreticalVariance;

    % Receiver processing
    despreadSymbols = despread_cdma_signal_new(receivedSignal,C);
    [~,detectedBits] = detect_bpsk_symbols(despreadSymbols);
    [BER_per_user(:,s),BER_overall(s),bitErrorsPerUser(:,s)] = ...
        calculate_cdma_ber(detectedBits,data);
    totalBitErrors(s) = sum(bitErrorsPerUser(:,s));

    % Theory for the project's stated real-AWGN convention
    [EbN0_dB(s),EbN0_linear(s)] = calculate_ebn0(currentSNR,K,SF);
    BER_theory(s) = calculate_theoretical_ber(EbN0_dB(s));

    fprintf(['SNR %5.1f dB | measured %6.2f dB | noise var %.6g ' ...
        '| despread theory %.6g | BER %.6g | theory %.6g\n'], ...
        currentSNR,measuredSNR(s),noiseVarianceMeasured(s), ...
        despreadVarianceTheory(s),BER_overall(s),BER_theory(s));
end

%% 4. Cross-check theoretical BER formulae
snrLinear = 10.^(SNR_values/10);
BER_theory_direct = 0.5.*erfc(sqrt((SF.*snrLinear./K)./2));
assert(max(abs(BER_theory-BER_theory_direct)) < 1e-12, ...
    'Eb/N0 and direct-SNR theoretical BER calculations disagree.');

%% 5. Package and save results
results = struct();
results.K = K;
results.SF = SF;
results.Nbits = Nbits;
results.SNR_values = SNR_values;
results.measuredSNR = measuredSNR;
results.noisePowerValues = noisePowerValues;
results.noiseVarianceTheory = noisePowerValues;
results.noiseVarianceMeasured = noiseVarianceMeasured;
results.noiseMeanMeasured = noiseMeanMeasured;
results.despreadVarianceTheory = despreadVarianceTheory;
results.despreadVarianceMeasured = despreadVarianceMeasured;
results.EbN0_dB = EbN0_dB;
results.EbN0_linear = EbN0_linear;
results.BER_per_user = BER_per_user;
results.BER_overall = BER_overall;
results.bitErrorsPerUser = bitErrorsPerUser;
results.totalBitErrors = totalBitErrors;
results.BER_theory = BER_theory;

save(fullfile(outputDir,'Performance_Analysis_Results.mat'), ...
    'results','K','SF','Nbits','SNR_values','measuredSNR', ...
    'noisePowerValues','noiseVarianceMeasured','noiseMeanMeasured', ...
    'despreadVarianceMeasured','despreadVarianceTheory', ...
    'EbN0_dB','EbN0_linear','BER_per_user','BER_overall', ...
    'bitErrorsPerUser','totalBitErrors','BER_theory');

%% 6. Generate figures
plot_performance_comparison(results,outputDir);

fprintf('\n==============================================\n');
fprintf('PERFORMANCE ANALYSIS SCRIPT COMPLETED.\n');
fprintf('Results saved to:\n%s\n',outputDir);
fprintf('==============================================\n');
