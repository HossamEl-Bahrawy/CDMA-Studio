%% RUN_GOLD_RECEIVER_NOISELESS
% Stage 3: integrate the existing team receiver functions with the Gold TX.
% Uses the saved Stage 2 transmitter output and does not modify member code.
%
% Model: synchronous users, ideal channel, no AWGN, no timing offsets.
% Receiver: chip-matched despreading, zero-threshold BPSK decision, BER.

clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));

resultsDir = fullfile(projectRoot,'Results');
txFile = fullfile(resultsDir,'Gold_Transmitter_Output.mat');
if ~exist(txFile,'file')
    error(['Missing %s. Run MATLAB/Tests/run_gold_transmitter.m ' ...
           'successfully before this receiver test.'],txFile);
end

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA RECEIVER: NOISELESS SYNCHRONOUS TEST\n');
fprintf('====================================================\n');

%% 1. Load the transmitter output
T = load(txFile,'data','bpskSymbols','C','userShifts', ...
    'userChipStreams','compositeSignal','txInfo');

data = T.data;
C = T.C;
compositeSignal = T.compositeSignal;

[K,Nbits] = size(data);
[codeUsers,SF] = size(C);

assert(K == 3 && codeUsers == K, ...
    'Expected three users and three assigned Gold codes.');
assert(numel(compositeSignal) == Nbits*SF, ...
    'Composite chip stream length does not match Nbits*SF.');
assert(all(ismember(data(:),[0 1])), ...
    'Original data must contain binary 0/1 values.');
assert(all(ismember(C(:),[-1 1])), ...
    'Gold code matrix must contain bipolar +/-1 values.');

fprintf('[PASS] Loaded %d users, %d bits/user, SF=%d.\n',K,Nbits,SF);

%% 2. Convert serialized composite chips into symbol-by-chip matrix
% Transmitter serializes chips as:
% [symbol 1: SF chips, symbol 2: SF chips, ...]
% Therefore each row below contains one received spread symbol.
Y = reshape(compositeSignal,SF,Nbits).';

assert(isequal(size(Y),[Nbits SF]));
fprintf('[PASS] Composite stream reshaped to %d x %d (symbols x chips).\n', ...
    size(Y,1),size(Y,2));

%% 3. Despread using Member 5's original function
% despread_cdma_signal_new(Y,C) returns K x Nbits.
despreadSymbols = despread_cdma_signal_new(Y,C);
assert(isequal(size(despreadSymbols),[K Nbits]));
assert(all(isfinite(despreadSymbols(:))));
fprintf('[PASS] Member 5 despreading function executed.\n');

%% 4. Detect BPSK using Member 5's original detector
[detectedSymbols,detectedBits] = detect_bpsk_symbols(despreadSymbols);
assert(isequal(size(detectedBits),size(data)));
fprintf('[PASS] Member 5 BPSK detector executed.\n');

%% 5. Calculate BER using Member 5's original BER function
[BER_per_user,BER_overall,bitErrors] = ...
    calculate_cdma_ber(detectedBits,data);

fprintf('\nNoiseless synchronous reception results:\n');
for k = 1:K
    fprintf('User %d: errors = %d / %d, BER = %.12g\n', ...
        k,bitErrors(k),Nbits,BER_per_user(k));
end
fprintf('Overall: errors = %d / %d, BER = %.12g\n', ...
    sum(bitErrors),numel(data),BER_overall);

%% 6. Verify theoretical interference margin for selected code set
% For normalized correlation, each selected pair has |rho| = 1/31.
% With two interferers, worst-case decision margin is >= 1 - 2/31 > 0.
R = (C*C.')/SF;
offDiag = R - diag(diag(R));
worstCaseMargin = 1 - max(sum(abs(offDiag),2));

fprintf('\nNormalized code correlation matrix:\n');
disp(R);
fprintf('Conservative worst-case noiseless decision margin: %.6f\n', ...
    worstCaseMargin);

%% 7. PASS/FAIL gate
assert(all(bitErrors == 0), ...
    ['Noiseless receiver test failed: one or more users have bit errors. ' ...
     'Inspect code ordering, code assignment, and receiver interfaces.']);
assert(worstCaseMargin > 0, ...
    'Selected code set does not provide a positive worst-case margin.');

fprintf('\n[PASS] All users recovered every bit correctly.\n');
fprintf('GOLD CDMA STAGE 3 RECEIVER VALIDATION: PASS\n');
fprintf('Scope: synchronous, noiseless, integer-chip aligned reception only.\n');
fprintf('AWGN, asynchronous delays, acquisition and tracking are NOT tested.\n');

%% 8. Save receiver outputs
rxInfo.model = 'ideal noiseless synchronous multiuser channel';
rxInfo.receiver = 'team despreader + zero-threshold BPSK detector + BER';
rxInfo.numberOfUsers = K;
rxInfo.numberOfBitsPerUser = Nbits;
rxInfo.spreadingFactor = SF;
rxInfo.normalizedCodeCorrelation = R;
rxInfo.worstCaseDecisionMargin = worstCaseMargin;
rxInfo.note = ['Successful noiseless synchronous round-trip only. ' ...
    'No AWGN, timing offsets, acquisition or tracking.'];

outputFile = fullfile(resultsDir,'Gold_Receiver_Noiseless_Output.mat');
save(outputFile,'Y','despreadSymbols','detectedSymbols','detectedBits', ...
    'BER_per_user','BER_overall','bitErrors','rxInfo','-v7.3');

fprintf('[SAVED] Results/Gold_Receiver_Noiseless_Output.mat\n');
