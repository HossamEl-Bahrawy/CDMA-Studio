%% RUN_GOLD_AWGN_BER
% Stage 4: AWGN experiment using the already-generated transmitter output.
% IMPORTANT: This script does NOT rerun Gold-code generation or the transmitter.
% It loads Results/Gold_Transmitter_Output.mat and reuses the original
% Member 5 receiver functions without modifying them.
%
% SNR definition:
%   SNR_chip = 10*log10(mean(compositeSignal.^2)/noiseVariance)
% This is composite-chip SNR, NOT Eb/N0 and NOT per-user SNR.

clc; close all;
scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));

resultsDir = fullfile(projectRoot,'Results');
txFile = fullfile(resultsDir,'Gold_Transmitter_Output.mat');
if ~exist(txFile,'file')
    error('Missing existing transmitter result: %s. Restore the supplied Results folder; do not rerun earlier stages unless the file is genuinely absent.',txFile);
end

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 4: AWGN BER EXPERIMENT\n');
fprintf('====================================================\n');

T = load(txFile,'data','C','compositeSignal','txInfo');
data = T.data;
C = T.C;
x = T.compositeSignal(:).';
[K,Nbits] = size(data);
[codeUsers,SF] = size(C);
assert(K == codeUsers && numel(x) == Nbits*SF, ...
    'Saved transmitter data dimensions are inconsistent.');

Pcomp = mean(x.^2);
assert(Pcomp > 0,'Composite signal power must be positive.');

SNRdB = [-5 0 5 10 15 20];
nSNR = numel(SNRdB);
BER_per_user = zeros(K,nSNR);
BER_overall = zeros(1,nSNR);
bitErrors = zeros(K,nSNR);
noiseVariance = zeros(1,nSNR);
measuredSNRdB = zeros(1,nSNR);

rng(4104,'twister');  % reproducible noise sequence

fprintf('[PASS] Loaded saved TX output: %d users, %d bits/user, SF=%d.\n',K,Nbits,SF);
fprintf('Composite chip power = %.8g\n',Pcomp);
fprintf('SNR is measured composite-chip SNR (not Eb/N0).\n\n');

for ii = 1:nSNR
    noiseVariance(ii) = Pcomp / 10^(SNRdB(ii)/10);
    noise = sqrt(noiseVariance(ii))*randn(size(x));
    y = x + noise;
    measuredSNRdB(ii) = 10*log10(mean(x.^2)/mean(noise.^2));

    % Preserve transmitter's symbol-major chip serialization.
    Y = reshape(y,SF,Nbits).';

    % Existing team receiver functions, used unchanged.
    despreadSymbols = despread_cdma_signal_new(Y,C);
    [~,detectedBits] = detect_bpsk_symbols(despreadSymbols);
    [BER_per_user(:,ii),BER_overall(ii),bitErrors(:,ii)] = ...
        calculate_cdma_ber(detectedBits,data);

    fprintf(['Target SNR %6.1f dB | measured %6.2f dB | ' ...
        'BER U1=%g U2=%g U3=%g | overall=%g\n'], ...
        SNRdB(ii),measuredSNRdB(ii),BER_per_user(1,ii), ...
        BER_per_user(2,ii),BER_per_user(3,ii),BER_overall(ii));
end

% Use a plotting floor only for zero observed BER values.
berFloor = 1/(K*Nbits);
fig = figure('Color','w','Name','Gold CDMA AWGN BER');
semilogy(measuredSNRdB,max(BER_per_user,berFloor),'-o','LineWidth',1.4);
hold on;
semilogy(measuredSNRdB,max(BER_overall,berFloor),'--s','LineWidth',1.6);
grid on;
xlabel('Measured composite-chip SNR (dB)');
ylabel('BER');
title('Gold CDMA BER over AWGN channel');
legend('User 1','User 2','User 3','Overall','Location','southwest');
ylim([berFloor 1]);
saveas(fig,fullfile(resultsDir,'Gold_AWGN_BER.png'));

awgnInfo.model = 'real zero-mean AWGN added to synchronous composite chip stream';
awgnInfo.SNRDefinition = '10*log10(mean(compositeSignal.^2)/noiseVariance)';
awgnInfo.SNRdB_target = SNRdB;
awgnInfo.SNRdB_measured = measuredSNRdB;
awgnInfo.noiseVariance = noiseVariance;
awgnInfo.randomSeed = 4104;
awgnInfo.users = K;
awgnInfo.bitsPerUser = Nbits;
awgnInfo.spreadingFactor = SF;
awgnInfo.synchronization = 'perfect synchronous chip alignment';
awgnInfo.receiver = 'existing team despreader, BPSK detector and BER utility';
awgnInfo.limitations = 'No timing offsets, acquisition, tracking, fading, pulse shaping or channel estimation.';
save(fullfile(resultsDir,'Gold_AWGN_BER_Output.mat'), ...
    'SNRdB','measuredSNRdB','noiseVariance','BER_per_user', ...
    'BER_overall','bitErrors','awgnInfo','-v7.3');

fprintf('\n[SAVED] Results/Gold_AWGN_BER_Output.mat\n');
fprintf('[SAVED] Results/Gold_AWGN_BER.png\n');
fprintf('Stage 4 run complete. Review the BER trend before declaring validation PASS.\n');
fprintf('A zero observed BER at finite test length is not proof of zero theoretical BER.\n');
