%% RUN_GOLD_STAGE12_END_TO_END_COMPARISON
% Stage 12: compare perfect-timing reference with pilot-acquired timing.
%
% Uses existing Gold project/team functions unchanged:
%   generate_user_data, spread_gold_symbols,
%   acquire_gold_timing_pilot, detect_bpsk_symbols.
%
% Same payload, pilot, channel realization, and AWGN sample are used for
% both receiver cases in each trial. Only the timing supplied to the
% payload despreader differs:
%   (1) Perfect timing: receiver is given the true user delays.
%   (2) Acquired timing: receiver uses pilot-based estimated user delays.
%
% Assumptions: 3 users, SF=31, unit channel gains, integer-chip delays,
% real AWGN, synchronous chip clock, no multipath/fading/fractional delay.
% This is acquisition + payload detection, not continuous timing tracking.

clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));

resultsDir = fullfile(projectRoot,'Results');
txFile = fullfile(resultsDir,'Gold_Transmitter_Output.mat');
codeFile = fullfile(resultsDir,'Gold_Code_Validation_Output.mat');

if ~exist(txFile,'file')
    error('Missing %s. Run the Gold transmitter stage first.',txFile);
end
if ~exist(codeFile,'file')
    error('Missing %s. Run Gold code validation first.',codeFile);
end

T = load(txFile,'data','C');
G = load(codeFile,'C');
data = T.data;
C = T.C;
[K,Nbits] = size(data);
SF = size(C,2);

if K ~= 3 || SF ~= 31
    error('Stage 12 expects the established 3-user, SF=31 configuration.');
end
if ~isequal(C,G.C)
    error('Gold code matrix mismatch between transmitter and code validation outputs.');
end
if any(~ismember(data(:),[0 1]))
    error('Saved payload data must contain binary 0/1 values.');
end

% Rebuild payload chip streams using the existing transmitter function.
% The saved transmitter MAT file stores data and C, but may not store
% userChipStreams as a named field.
payloadBPSK = 2*double(data)-1;
[~,payloadChipStreams,~] = spread_gold_symbols(payloadBPSK,C);

% Keep the established Stage 10 timing/channel setup for a direct comparison.
actualDelays = [0 7 15];
maxDelay = 24;
Npilot = 128;
pilotChips = Npilot*SF;
guardChips = maxDelay+SF;
EbN0dB = [-15 -10 -5 0 5];
nSNR = numel(EbN0dB);
Ntrials = 20;

% Per-user BER and aggregate BER.
berPerfectUser = zeros(K,nSNR);
berAcquiredUser = zeros(K,nSNR);
berPerfectOverall = zeros(1,nSNR);
berAcquiredOverall = zeros(1,nSNR);
errorsPerfect = zeros(K,nSNR);
errorsAcquired = zeros(K,nSNR);
bitsPerfect = zeros(K,nSNR);
bitsAcquired = zeros(K,nSNR);

% Timing acquisition statistics measured on the same trials.
acqSuccessUser = zeros(K,nSNR);
acqSuccessAll = zeros(1,nSNR);
timingRMSEUser = zeros(K,nSNR);

rng(121212,'twister');

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 12: END-TO-END PERFORMANCE\n');
fprintf('====================================================\n');
fprintf('[PASS] Loaded payload: %d users x %d bits, SF=%d.\n',K,Nbits,SF);
fprintf('Actual delays: '); fprintf('%d ',actualDelays); fprintf('chips\n');
fprintf('Pilot: %d symbols/user (%d chips); guard: %d chips\n', ...
    Npilot,pilotChips,guardChips);
fprintf('Timing search: 0:%d chips; Monte-Carlo trials/SNR: %d\n',maxDelay,Ntrials);
fprintf('SNR convention: equal Eb/N0; real AWGN variance = SF/(2*10^(Eb/N0/10)).\n');
fprintf('Comparison uses identical noisy records and identical payload-bit indices.\n');

% Noiseless pilot acquisition and payload receiver sanity checks.
[~,pilotBits0] = generate_user_data(K,Npilot,812345);
[~,pilotStreams0,~] = spread_gold_symbols(pilotBits0,C);
rxPilot0 = local_async_sum(pilotStreams0,actualDelays);
rxPilot0 = [rxPilot0 zeros(1,maxDelay)];
est0 = acquire_gold_timing_pilot(rxPilot0,pilotStreams0,maxDelay);
assert(isequal(est0,actualDelays), ...
    'Noiseless pilot timing acquisition failed.');

% A noiseless full-frame check: perfect and acquired timing must agree.
frameStreams0 = [pilotStreams0, zeros(K,guardChips), payloadChipStreams];
rxFrame0 = local_async_sum(frameStreams0,actualDelays);
rxFrame0 = [rxFrame0 zeros(1,maxDelay-max(actualDelays))];
[decP0,idxP0] = local_decode_all_users(rxFrame0,Nbits,C, ...
    actualDelays,pilotChips,guardChips);
[decA0,idxA0] = local_decode_all_users(rxFrame0,Nbits,C, ...
    est0,pilotChips,guardChips);

% The helper returns cell arrays: one decision vector and one nominal
% payload-index vector per user.
noiselessPass = true;
for u = 1:K
    refP0 = logical(data(u,idxP0{u}+1));
    refA0 = logical(data(u,idxA0{u}+1));
    noiselessPass = noiselessPass && ...
        all(decP0{u} == refP0) && all(decA0{u} == refA0) && ...
        isequal(idxP0{u},idxA0{u}) && isequal(decP0{u},decA0{u});
end
assert(noiselessPass, ...
    'Noiseless end-to-end payload sanity check failed.');
fprintf('[PASS] Noiseless acquisition estimates [0 7 15].\n');
fprintf('[PASS] Noiseless payload BER is zero for both receiver references.\n');

for si = 1:nSNR
    sigma2 = SF/(2*10^(EbN0dB(si)/10));
    sigma = sqrt(sigma2);

    totalErrPerfect = zeros(K,1);
    totalErrAcquired = zeros(K,1);
    totalBitsPerfect = zeros(K,1);
    totalBitsAcquired = zeros(K,1);
    delayErrAll = zeros(K,Ntrials);

    fprintf('\n----------------------------------------------------\n');
    fprintf('Eb/N0 = %g dB | noise variance = %.6g\n',EbN0dB(si),sigma2);

    for tr = 1:Ntrials
        % Generate a fresh user-specific pilot for this trial.
        [~,pilotBits] = generate_user_data(K,Npilot, ...
            700000 + 1000*si + tr);
        [~,pilotStreams,~] = spread_gold_symbols(pilotBits,C);

        % Each user transmits: pilot | zero guard | payload.
        fullUserStreams = [pilotStreams, zeros(K,guardChips), payloadChipStreams];
        rxClean = local_async_sum(fullUserStreams,actualDelays);
        rxClean = [rxClean zeros(1,maxDelay-max(actualDelays))];

        % One common AWGN realization is shared by both receiver cases.
        rxNoisy = rxClean + sigma*randn(size(rxClean));

        % Estimate each user's integer-chip timing from the pilot prefix.
        estimatedDelays = acquire_gold_timing_pilot( ...
            rxNoisy,pilotStreams,maxDelay);
        delayErrAll(:,tr) = estimatedDelays(:)-actualDelays(:);

        % Perfect timing reference and pilot-acquired timing receiver.
        [decP,idxP] = local_decode_all_users(rxNoisy,Nbits,C, ...
            actualDelays,pilotChips,guardChips);
        [decA,idxA] = local_decode_all_users(rxNoisy,Nbits,C, ...
            estimatedDelays,pilotChips,guardChips);

        % Compare the two receivers on the intersection of transmitted
        % payload-symbol indices available to BOTH timing hypotheses.
        for u = 1:K
            [commonIdx,locP,locA] = intersect(idxP{u},idxA{u},'stable');
            if isempty(commonIdx)
                warning('No common payload symbols for user %d in trial %d.',u,tr);
                continue;
            end
            ref = logical(data(u,commonIdx+1));
            totalErrPerfect(u) = totalErrPerfect(u) + ...
                sum(decP{u}(locP) ~= ref);
            totalErrAcquired(u) = totalErrAcquired(u) + ...
                sum(decA{u}(locA) ~= ref);
            totalBitsPerfect(u) = totalBitsPerfect(u) + numel(commonIdx);
            totalBitsAcquired(u) = totalBitsAcquired(u) + numel(commonIdx);
        end
    end

    assert(all(totalBitsPerfect == Nbits*Ntrials) && isequal(totalBitsPerfect,totalBitsAcquired), ...
        'Incomplete or unequal BER denominators.');
    errorsPerfect(:,si) = totalErrPerfect;
    errorsAcquired(:,si) = totalErrAcquired;
    bitsPerfect(:,si) = totalBitsPerfect;
    bitsAcquired(:,si) = totalBitsAcquired;

    berPerfectUser(:,si) = totalErrPerfect./max(totalBitsPerfect,1);
    berAcquiredUser(:,si) = totalErrAcquired./max(totalBitsAcquired,1);
    berPerfectOverall(si) = sum(totalErrPerfect)/sum(totalBitsPerfect);
    berAcquiredOverall(si) = sum(totalErrAcquired)/sum(totalBitsAcquired);

    acqSuccessUser(:,si) = mean(delayErrAll==0,2);
    acqSuccessAll(si) = mean(all(delayErrAll==0,1));
    timingRMSEUser(:,si) = sqrt(mean(delayErrAll.^2,2));

    fprintf('Acquisition success per user: ');
    fprintf('%.3f ',acqSuccessUser(:,si)); fprintf('\n');
    fprintf('All-users acquisition success: %.3f\n',acqSuccessAll(si));
    fprintf('Timing RMSE per user (chips): ');
    fprintf('%.3f ',timingRMSEUser(:,si)); fprintf('\n');
    fprintf('Perfect-timing BER per user: ');
    fprintf('%.6g ',berPerfectUser(:,si)); fprintf('\n');
    fprintf('Acquired-timing BER per user: ');
    fprintf('%.6g ',berAcquiredUser(:,si)); fprintf('\n');
    fprintf('Overall BER: perfect = %.8g (%d/%d), acquired = %.8g (%d/%d)\n', ...
        berPerfectOverall(si),sum(totalErrPerfect),sum(totalBitsPerfect), ...
        berAcquiredOverall(si),sum(totalErrAcquired),sum(totalBitsAcquired));
end

% Save results and the exact assumptions needed for interpretation.
stage12Info.actualDelaysChips = actualDelays;
stage12Info.maxSearchDelayChips = maxDelay;
stage12Info.pilotSymbols = Npilot;
stage12Info.pilotChips = pilotChips;
stage12Info.guardChips = guardChips;
stage12Info.trialsPerEbN0 = Ntrials;
stage12Info.EbN0dB = EbN0dB;
stage12Info.noiseVariance = 'sigma^2 = SF/(2*10^(Eb/N0_dB/10))';
stage12Info.channel = 'Unit gain, integer-chip user delays, real AWGN';
stage12Info.comparison = ...
    'Same noisy record; nominal frame indices 0:Nbits-1; no oracle relabeling';
stage12Info.receiver = ...
    'Per-user despreading on each user-specific chip grid; zero-threshold BPSK detector';
stage12Info.limitations = ...
    'No timing tracking, fractional-chip offsets, multipath, fading, or carrier offset';

save(fullfile(resultsDir,'Gold_Stage12_EndToEnd_Output.mat'), ...
    'EbN0dB','actualDelays','maxDelay','Npilot','pilotChips','guardChips', ...
    'Ntrials','berPerfectUser','berAcquiredUser','berPerfectOverall', ...
    'berAcquiredOverall','errorsPerfect','errorsAcquired','bitsPerfect', ...
    'bitsAcquired','acqSuccessUser','acqSuccessAll','timingRMSEUser', ...
    'stage12Info','SF','Nbits','-v7.3');

% BER plot: use a small display floor only for zero observed errors.
totalCompared = sum(bitsPerfect,1);
berPlotFloor = 0.5./max(totalCompared,1);
f1 = figure('Color','w','Name','Gold Stage 12 End-to-End BER');
semilogy(EbN0dB,max(berPerfectOverall,berPlotFloor),'-o', ...
    'LineWidth',1.7,'MarkerSize',7);
hold on;
semilogy(EbN0dB,max(berAcquiredOverall,berPlotFloor),'-s', ...
    'LineWidth',1.7,'MarkerSize',7);
grid on; set(gca,'YScale','log');
xlabel('E_b/N_0 (dB)');
ylabel('Overall payload BER (log scale)');
title('Gold CDMA: perfect timing versus pilot-acquired timing');
legend('Perfect timing reference','Pilot-acquired timing','Location','southwest');
ylim([min(berPlotFloor)*0.5 1]);
saveas(f1,fullfile(resultsDir,'Gold_Stage12_EndToEnd_BER.png'));

% Acquisition probability plot.
f2 = figure('Color','w','Name','Gold Stage 12 Acquisition Success');
plot(EbN0dB,acqSuccessAll,'-o','LineWidth',1.7,'MarkerSize',7);
hold on;
for k = 1:K
    plot(EbN0dB,acqSuccessUser(k,:),'-s','LineWidth',1.1,'MarkerSize',5);
end
grid on; ylim([0 1.03]); yticks(0:0.1:1);
xlabel('E_b/N_0 (dB)');
ylabel('Timing acquisition success probability');
title('Stage 12 pilot-based timing acquisition performance');
legend([{'All users'},arrayfun(@(k)sprintf('User %d',k),1:K, ...
    'UniformOutput',false)],'Location','southeast');
saveas(f2,fullfile(resultsDir,'Gold_Stage12_Acquisition_Success.png'));

% Timing estimation RMSE.
f3 = figure('Color','w','Name','Gold Stage 12 Timing RMSE');
plot(EbN0dB,timingRMSEUser.','-o','LineWidth',1.5,'MarkerSize',6);
grid on; xlabel('E_b/N_0 (dB)'); ylabel('Timing RMSE (chips)');
title('Stage 12 pilot timing estimation RMSE');
legend('User 1','User 2','User 3','Location','northeast');
saveas(f3,fullfile(resultsDir,'Gold_Stage12_Timing_RMSE.png'));

fprintf('\n====================================================\n');
fprintf('STAGE 12 EXECUTION COMPLETE - REVIEW REQUIRED\n');
fprintf('Noiseless acquisition and payload checks: PASS.\n');
fprintf('Compare perfect-timing and acquired-timing BER above.\n');
fprintf('This is frame-based acquisition; continuous tracking is not implemented.\n');
fprintf('[SAVED] Results/Gold_Stage12_EndToEnd_Output.mat\n');
fprintf('[SAVED] Results/Gold_Stage12_EndToEnd_BER.png\n');
fprintf('[SAVED] Results/Gold_Stage12_Acquisition_Success.png\n');
fprintf('[SAVED] Results/Gold_Stage12_Timing_RMSE.png\n');

%% Local helper: asynchronous sum with zero-based integer-chip delays.
function composite = local_async_sum(userStreams,delays)
[K,L] = size(userStreams);
composite = zeros(1,max(delays)+L);
for u = 1:K
    idx = delays(u)+(1:L);
    composite(idx) = composite(idx)+userStreams(u,:);
end
end

%% Decode each user's payload on its own timing grid.
% Returns decisions and nominal receiver frame-symbol indices.
% The caller intersects these indices across receiver timing hypotheses so
% the BER comparison uses exactly the same transmitted bits.
function [detectedByUser,indexByUser] = local_decode_all_users( ...
    rx,Nbits,C,usedDelays,pilotChips,guardChips)

K = size(C,1);
SF = size(C,2);
detectedByUser = cell(K,1);
indexByUser = cell(K,1);

for k = 1:K
    usedPayloadStart = usedDelays(k)+pilotChips+guardChips;

    starts0 = usedPayloadStart+(0:Nbits-1)*SF;
    validWindow = starts0 >= 0 & (starts0+SF) <= numel(rx);
    assert(all(validWindow),'Incomplete payload capture for timing hypothesis.');
    starts0 = starts0(validWindow);

    if isempty(starts0)
        detectedByUser{k} = false(1,0);
        indexByUser{k} = zeros(1,0);
        continue;
    end

    chipIdx = starts0(:)+(0:SF-1);
    receivedChips = rx(chipIdx+1);
    despreadStats = sum(receivedChips.*C(k,:),2)/SF;
    [~,detectedBits] = detect_bpsk_symbols(despreadStats.');

    % Nominal frame indices are assigned by the receiver, without true timing.
    detectedByUser{k} = logical(detectedBits);
    indexByUser{k} = find(validWindow)-1;
end
end
