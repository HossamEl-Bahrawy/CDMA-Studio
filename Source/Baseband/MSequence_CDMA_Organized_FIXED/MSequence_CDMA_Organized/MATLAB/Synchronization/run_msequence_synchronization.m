%% RUN_MSEQUENCE_SYNCHRONIZATION
% Demonstrates integer-chip code acquisition for the existing 3-user
% M-sequence CDMA transmitter output.
%
% This experiment injects a known common chip delay, searches all possible
% offsets using the first user's known M-sequence, aligns the stream, and
% verifies recovery with the existing correlator receiver.

clc; clear; close all;

fprintf('====================================================\n');
fprintf(' M-SEQUENCE CDMA - TIMING ACQUISITION TEST\n');
fprintf('====================================================\n');

here = fileparts(mfilename('fullpath'));
projectRoot = fileparts(here);
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
inputFile = fullfile(resultsDir,'MSequence_Transmitter_Output.mat');

assert(isfile(inputFile), ...
    'Transmitter output not found. Run run_msequence_transmitter.m first.');

S = load(inputFile);
required = {'chipStream','C','data','K','SF','Nbits'};
for i=1:numel(required)
    assert(isfield(S,required{i}), ...
        'Missing variable "%s" in transmitter MAT file.',required{i});
end

chipStream = S.chipStream;
C = S.C;
txBits = double(S.data);
K = S.K; SF = S.SF; Nbits = S.Nbits;

% Choose a deliberate common integer-chip delay for the test.
actualOffset = 5;

% Ideal channel with unknown leading delay and enough trailing chips so
% the acquisition algorithm can evaluate every candidate phase.
receivedDelayed = [zeros(1,actualOffset), sum(chipStream,1), zeros(1,SF)];

% Search all feasible chip offsets using User 1's known reference code.
[estimatedOffset,metrics,candidateOffsets] = ...
    acquire_msequence_timing(receivedDelayed,C(1,:),SF,Nbits);

% Align by removing the estimated leading delay and keep exactly the
% original composite chip-stream length.
alignedStream = receivedDelayed(estimatedOffset+1 : ...
    estimatedOffset+Nbits*SF);

% Despread using all three known user codes after timing acquisition.
softSymbols = despread_msequence_signal(alignedStream,C);
[detectedBits,detectedSymbols] = detect_bpsk_symbols(softSymbols);
[berPerUser,overallBER,bitErrors] = ...
    calculate_msequence_ber(txBits,detectedBits);

timingError = estimatedOffset-actualOffset;

fprintf('\nActual injected delay:    %d chips\n',actualOffset);
fprintf('Estimated timing offset:  %d chips\n',estimatedOffset);
fprintf('Timing estimation error:  %d chips\n',timingError);
fprintf('\nBER after acquisition:\n');
for k=1:K
    fprintf('  User %d: BER = %.8g (%d errors)\n', ...
        k,berPerUser(k),bitErrors(k));
end
fprintf('Overall BER: %.8g (%d errors / %d bits)\n', ...
    overallBER,sum(bitErrors),numel(txBits));

if timingError==0
    fprintf('\n[PASS] Integer-chip timing acquisition.\n');
else
    warning('Timing acquisition did not recover the injected delay exactly.');
end

if overallBER==0
    fprintf('[PASS] Noiseless data recovery after timing alignment.\n');
else
    warning('BER is nonzero after alignment; inspect acquisition and code correlation.');
end

saveFile = fullfile(resultsDir,'MSequence_Synchronization_Output.mat');
save(saveFile,'actualOffset','estimatedOffset','timingError', ...
    'candidateOffsets','metrics','alignedStream','softSymbols', ...
    'detectedBits','detectedSymbols','berPerUser','overallBER', ...
    'bitErrors','K','SF','Nbits','-v7');

f1=figure('Name','M-sequence Acquisition Metric','Color','w');
plot(candidateOffsets,metrics,'LineWidth',1.2); hold on;
xline(actualOffset,'--','Actual offset');
xline(estimatedOffset,':','Estimated offset');
grid on; xlabel('Candidate timing offset (chips)');
ylabel('Accumulated absolute correlation');
title('M-sequence Code Acquisition Metric');
saveas(f1,fullfile(resultsDir,'MSequence_Acquisition_Metric.png'));

f2=figure('Name','M-sequence Timing BER','Color','w');
bar(1:K,berPerUser);
grid on; xlabel('User'); ylabel('BER');
title('BER After M-sequence Timing Acquisition');
xticks(1:K);
saveas(f2,fullfile(resultsDir,'MSequence_BER_After_Acquisition.png'));

fprintf('\n[SAVED] %s\n',saveFile);
fprintf('\nSCOPE: Common integer-chip delay, noiseless channel, known reference\n');
fprintf('code, and perfect code identity. This is acquisition, not continuous\n');
fprintf('tracking, fractional-chip synchronization, or independent user timing.\n');
