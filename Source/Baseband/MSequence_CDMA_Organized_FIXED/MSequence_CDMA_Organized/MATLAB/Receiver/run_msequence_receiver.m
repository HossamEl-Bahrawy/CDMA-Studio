%% RUN_MSEQUENCE_RECEIVER
% Standalone synchronous 3-user M-sequence CDMA receiver.
% First test is an ideal noiseless channel: sum user chip streams and
% despread each user with its assigned cyclic-shifted M-sequence.

clc; clear; close all;

fprintf('====================================================\n');
fprintf(' STANDALONE M-SEQUENCE CDMA RECEIVER - NOISELESS TEST\n');
fprintf('====================================================\n');

here = fileparts(mfilename('fullpath'));
projectRoot = fileparts(here);
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
inputFile = fullfile(resultsDir,'MSequence_Transmitter_Output.mat');

assert(isfile(inputFile), ...
    'Transmitter output not found: %s. Run the transmitter first.', inputFile);

S = load(inputFile);
required = {'chipStream','C','data','K','SF','Nbits'};
for i = 1:numel(required)
    assert(isfield(S,required{i}), 'Missing variable "%s" in transmitter MAT file.', ...
        required{i});
end

chipStream = S.chipStream;
C = S.C;
txBits = double(S.data);
K = S.K;
SF = S.SF;
Nbits = S.Nbits;

assert(isequal(size(C),[K SF]), 'Code matrix dimensions are inconsistent.');
assert(isequal(size(txBits),[K Nbits]), 'Data dimensions are inconsistent.');
assert(isequal(size(chipStream),[K Nbits*SF]), ...
    'Per-user chip stream dimensions are inconsistent.');

% Ideal synchronous channel: add all users chip-by-chip.
compositeChipStream = sum(chipStream,1);

% Correlator/despreader and BPSK hard decisions.
softSymbols = despread_msequence_signal(compositeChipStream,C);
[detectedBits,detectedSymbols] = detect_bpsk_symbols(softSymbols);
[berPerUser,overallBER,bitErrors] = ...
    calculate_msequence_ber(txBits,detectedBits);

% Diagnostics: normalized code correlation matrix.
codeCorrelation = (C*C.')/SF;

% Save all receiver outputs for later channel/synchronization stages.
saveFile = fullfile(resultsDir,'MSequence_Receiver_Noiseless_Output.mat');
save(saveFile,'compositeChipStream','softSymbols','detectedBits', ...
    'detectedSymbols','berPerUser','overallBER','bitErrors', ...
    'codeCorrelation','K','SF','Nbits','-v7');

fprintf('\n[PASS] Loaded transmitter output: %d users, %d bits/user, SF=%d.\n', ...
    K,Nbits,SF);
fprintf('[PASS] Composite chip stream dimensions: 1 x %d.\n', ...
    numel(compositeChipStream));
fprintf('[PASS] Despread soft-symbol dimensions: %d x %d.\n', ...
    size(softSymbols,1),size(softSymbols,2));
fprintf('[PASS] Detected bit dimensions: %d x %d.\n', ...
    size(detectedBits,1),size(detectedBits,2));

fprintf('\nNormalized code correlation matrix (C*C''/SF):\n');
disp(codeCorrelation);

fprintf('BER per user:\n');
for k = 1:K
    fprintf('  User %d: BER = %.8g (%d errors)\n', ...
        k,berPerUser(k),bitErrors(k));
end
fprintf('Overall BER: %.8g (%d errors out of %d bits)\n', ...
    overallBER,sum(bitErrors),numel(txBits));

% In this noiseless synchronous setup, the shifted m-sequence family
% should recover all bits if off-peak cross-correlation is not large
% enough to cross the BPSK decision threshold.
if overallBER == 0
    fprintf('\n[PASS] Noiseless multi-user bit recovery.\n');
else
    warning(['Noiseless BER is nonzero. This may be caused by multi-user ' ...
        'interference from the selected code phases; inspect correlation matrix.']);
end

% Plot per-user BER and example soft decisions.
f1 = figure('Name','M-sequence Noiseless BER','Color','w');
bar(1:K,berPerUser);
grid on; xlabel('User'); ylabel('BER');
title('M-sequence CDMA: Noiseless BER per User');
xticks(1:K);
saveas(f1,fullfile(resultsDir,'MSequence_Noiseless_BER.png'));

nShow = min(100,Nbits);
f2 = figure('Name','M-sequence Receiver Decisions','Color','w');
for k = 1:K
    subplot(K,1,k);
    stairs(1:nShow,txBits(k,1:nShow),'LineWidth',1.0); hold on;
    stairs(1:nShow,detectedBits(k,1:nShow),'--','LineWidth',1.0);
    ylim([-0.2 1.2]); grid on;
    ylabel(sprintf('User %d',k));
    if k == 1
        title('First 100 transmitted and detected bits (solid / dashed)');
    end
end
xlabel('Bit index');
saveas(f2,fullfile(resultsDir,'MSequence_Tx_Rx_Bit_Comparison.png'));

fprintf('[SAVED] %s\n',saveFile);
fprintf('\nSCOPE: This test assumes perfect synchronization and no noise.\n');
fprintf('It does not yet test timing acquisition, timing tracking, or AWGN.\n');
