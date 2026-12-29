%% RUN_GOLD_STAGE10_PILOT_ACQUISITION
% Stage 10: pilot-based independent integer-chip timing acquisition.
%
% Uses saved Gold CDMA payload/codes and original team functions unchanged.
% Acquisition is performed from known user-specific pilot waveforms.
%
% Actual user delays: [0 7 15] chips; search range: 0:24 chips.
% Pilot length: 128 BPSK symbols/user, spread by the assigned Gold code.
% A short zero guard after each pilot prevents candidate search windows
% from overlapping the payload.
%
% Acquisition statistics: 100 independent noisy pilot trials per Eb/N0.
% Payload BER: 5 noisy end-to-end trials per Eb/N0, using the estimated
% delays from the pilot matched-filter acquisition.
%
% Assumptions: synchronous chip clock, integer-chip offsets, flat unit
% channel gains, real AWGN, no multipath/fading/fractional delay.
% This stage tests acquisition, not tracking.

clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));

resultsDir = fullfile(projectRoot,'Results');
txFile = fullfile(resultsDir,'Gold_Transmitter_Output.mat');
codeFile = fullfile(resultsDir,'Gold_Code_Validation_Output.mat');
if ~exist(txFile,'file')
    error('Missing saved transmitter output: %s. Complete prior TX stage first.',txFile);
end
if ~exist(codeFile,'file')
    error('Missing saved Gold code output: %s. Complete Gold validation first.',codeFile);
end

T = load(txFile,'data','userChipStreams','C');
G = load(codeFile,'C');
data = T.data;
C = T.C;
userChipStreams = T.userChipStreams;
[K,Nbits] = size(data);
SF = size(C,2);

if K ~= 3 || SF ~= 31
    error('Stage 10 currently expects 3 users and SF=31.');
end
if ~isequal(C,G.C)
    error('Gold code matrix mismatch between TX and code validation outputs.');
end
if ~isequal(size(userChipStreams),[K Nbits*SF])
    error('Unexpected saved transmitter chip-stream dimensions.');
end

actualDelays = [0 7 15];
maxDelay = 24;
Npilot = 128;
pilotChipLength = Npilot*SF;
guardChips = maxDelay+SF;
EbN0dB = [-15 -10 -5 0 5];
nSNR = numel(EbN0dB);
NacqTrials = 100;
NberTrials = 5;
Ldata = Nbits*SF;

% Acquisition metrics.
estimatedDelayTrials = zeros(K,NacqTrials,nSNR);
acqSuccessPerUser = zeros(K,nSNR);
acqSuccessAllUsers = zeros(1,nSNR);
delayRMSE = zeros(K,nSNR);
meanBestMetric = zeros(K,nSNR);
meanMetricGap = zeros(K,nSNR);

% Payload BER metrics after acquisition.
BER_afterAcquisition = zeros(K,nSNR);
BER_overall_afterAcquisition = zeros(1,nSNR);
payloadErrors = zeros(K,nSNR);
payloadBitsCompared = zeros(K,nSNR);

rng(101010,'twister');

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 10: PILOT-BASED TIMING ACQUISITION\n');
fprintf('====================================================\n');
fprintf('[PASS] Loaded payload: %d users x %d bits, SF=%d.\n',K,Nbits,SF);
fprintf('Actual integer-chip delays: '); fprintf('%d ',actualDelays); fprintf('\n');
fprintf('Receiver search range: 0:%d chips.\n',maxDelay);
fprintf('Pilot length: %d symbols/user (%d chips/user).\n',Npilot,pilotChipLength);
fprintf('Acquisition trials/SNR: %d; payload BER trials/SNR: %d.\n',NacqTrials,NberTrials);
fprintf('SNR convention: equal Eb/N0; real AWGN variance = SF/(2*10^(EbN0/10)).\n');

% Noiseless acquisition sanity check with deterministic user-specific pilots.
[~,pilotBPSK0] = generate_user_data(K,Npilot,555);
[~,pilotStreams0,~] = spread_gold_symbols(pilotBPSK0,C);
rxPilotClean = build_async_composite(pilotStreams0,actualDelays);
% Pad the record so every candidate delay in 0:maxDelay has a full
% pilot-length observation window, including candidates after the last
% non-zero transmitted chip.
rxPilotClean = [rxPilotClean zeros(1,maxDelay)];
[estClean,~,~,~] = acquire_gold_timing_pilot( ...
    rxPilotClean,pilotStreams0,maxDelay);
fprintf('Noiseless pilot acquisition estimates: '); fprintf('%d ',estClean); fprintf('\n');
assert(isequal(estClean,actualDelays), ...
    'Noiseless pilot acquisition sanity check failed.');

for si = 1:nSNR
    gammaB = 10^(EbN0dB(si)/10);
    sigma2 = SF/(2*gammaB);
    fprintf('\n----------------------------------------------------\n');
    fprintf('Target Eb/N0 = %g dB | noise variance = %.6g\n',EbN0dB(si),sigma2);

    % Monte Carlo pilot-only acquisition trials.
    for tr = 1:NacqTrials
        [~,pilotBPSK] = generate_user_data(K,Npilot,20000+tr);
        [~,pilotStreams,~] = spread_gold_symbols(pilotBPSK,C);
        rxPilotClean = build_async_composite(pilotStreams,actualDelays);
        % Keep the complete search window available for all candidate delays.
        rxPilotClean = [rxPilotClean zeros(1,maxDelay)];
        rxPilot = rxPilotClean + sqrt(sigma2)*randn(size(rxPilotClean));

        [est,best,second] = acquire_gold_timing_pilot( ...
            rxPilot,pilotStreams,maxDelay);
        estimatedDelayTrials(:,tr,si) = est(:);
        meanBestMetric(:,si) = meanBestMetric(:,si)+best(:)/NacqTrials;
        meanMetricGap(:,si) = meanMetricGap(:,si)+(best(:)-second(:))/NacqTrials;
    end

    errDelay = squeeze(estimatedDelayTrials(:,:,si))-actualDelays(:);
    acqSuccessPerUser(:,si) = mean(errDelay==0,2);
    acqSuccessAllUsers(si) = mean(all(errDelay==0,1));
    delayRMSE(:,si) = sqrt(mean(errDelay.^2,2));

    fprintf('Per-user acquisition success: ');
    fprintf('%.3f ',acqSuccessPerUser(:,si)); fprintf('\n');
    fprintf('All-users acquisition success: %.3f\n',acqSuccessAllUsers(si));
    fprintf('Per-user timing RMSE (chips): ');
    fprintf('%.4f ',delayRMSE(:,si)); fprintf('\n');
    fprintf('Mean best matched-filter metric: ');
    fprintf('%.4f ',meanBestMetric(:,si)); fprintf('\n');

    % End-to-end payload BER: pilot acquisition and payload share one
    % noisy composite record. The receiver uses estimated, not true, delays.
    totalErrors = zeros(K,1);
    totalCompared = zeros(K,1);

    for tr = 1:NberTrials
        [~,pilotBPSK] = generate_user_data(K,Npilot,30000+tr);
        [~,pilotStreams,~] = spread_gold_symbols(pilotBPSK,C);

        fullUserStreams = [pilotStreams, zeros(K,guardChips), userChipStreams];
        rxCleanFull = build_async_composite(fullUserStreams,actualDelays);
        rxNoisyFull = rxCleanFull + sqrt(sigma2)*randn(size(rxCleanFull));

        [estDelay,~,~] = acquire_gold_timing_pilot( ...
            rxNoisyFull,pilotStreams,maxDelay);

        actualDataStarts = actualDelays + pilotChipLength + guardChips;

        for k = 1:K
            % Each user must be despread on its OWN acquired symbol grid.
            % A common chip start would artificially shift early asynchronous
            % users away from their own SF-chip symbol boundaries.
            startsEst = estDelay(k)+pilotChipLength+guardChips+(0:Nbits-1)*SF;
            keep = startsEst >= 0 & (startsEst+SF) <= numel(rxNoisyFull);
            startsKeep = startsEst(keep);

            if isempty(startsKeep)
                error('No valid payload symbols remained for user %d.',k);
            end

            % Convert zero-based chip positions into MATLAB matrix indices.
            chipIdx = startsKeep(:)+(0:SF-1);
            Yk = rxNoisyFull(chipIdx+1);
            despread = sum(Yk.*C(k,:),2)/SF;
            [~,bitsHat] = detect_bpsk_symbols(despread.');

            % Compare with the transmitted symbol at each estimated window's
            % center. This also handles nonzero acquisition timing errors.
            refIndex0 = floor((startsKeep+SF/2-actualDataStarts(k))/SF);
            validRef = refIndex0 >= 0 & refIndex0 < Nbits;
            bitsHat = bitsHat(validRef);
            refBits = data(k,refIndex0(validRef)+1);

            totalErrors(k) = totalErrors(k)+sum(bitsHat(:) ~= refBits(:));
            totalCompared(k) = totalCompared(k)+numel(refBits);
        end
    end

    payloadErrors(:,si) = totalErrors;
    payloadBitsCompared(:,si) = totalCompared;
    BER_afterAcquisition(:,si) = totalErrors./totalCompared;
    BER_overall_afterAcquisition(si) = sum(totalErrors)/sum(totalCompared);

    fprintf('Post-acquisition payload BER per user: ');
    fprintf('%g ',BER_afterAcquisition(:,si)); fprintf('\n');
    fprintf('Post-acquisition overall BER: %.9g (%d/%d errors)\n', ...
        BER_overall_afterAcquisition(si),sum(totalErrors),sum(totalCompared));
end

% Save all measured outputs and experiment assumptions.
stage10Info.actualDelaysChips = actualDelays;
stage10Info.maxSearchDelayChips = maxDelay;
stage10Info.pilotSymbols = Npilot;
stage10Info.pilotChips = pilotChipLength;
stage10Info.guardChips = guardChips;
stage10Info.acquisitionTrialsPerSNR = NacqTrials;
stage10Info.payloadTrialsPerSNR = NberTrials;
stage10Info.EbN0dB = EbN0dB;
stage10Info.noiseVarianceFormula = 'sigma^2 = SF/(2*10^(EbN0_dB/10))';
stage10Info.acquisitionMethod = ...
    'Per-user known-pilot signed matched-filter search over integer delays 0:maxDelay';
stage10Info.channel = 'Unit gain, integer-chip delays, real AWGN';
stage10Info.limitations = ...
    'No fractional-chip timing, multipath, fading, carrier offset, or timing tracking.';

save(fullfile(resultsDir,'Gold_Timing_Acquisition_Output.mat'), ...
    'actualDelays','maxDelay','Npilot','pilotChipLength','guardChips', ...
    'EbN0dB','estimatedDelayTrials','acqSuccessPerUser', ...
    'acqSuccessAllUsers','delayRMSE','meanBestMetric','meanMetricGap', ...
    'BER_afterAcquisition','BER_overall_afterAcquisition', ...
    'payloadErrors','payloadBitsCompared','stage10Info','SF','Nbits','-v7.3');

% Plot 1: all-users acquisition probability.
f1 = figure('Color','w','Name','Gold Timing Acquisition Success');
plot(EbN0dB,acqSuccessAllUsers,'-o','LineWidth',1.7,'MarkerSize',7);
hold on;
for k = 1:K
    plot(EbN0dB,acqSuccessPerUser(k,:),'-s','LineWidth',1.2,'MarkerSize',5);
end
grid on;
xlabel('E_b/N_0 (dB)');
ylabel('Acquisition success probability');
title('Pilot-based integer-chip timing acquisition');
legend([{'All users'},arrayfun(@(k)sprintf('User %d',k),1:K, ...
    'UniformOutput',false)],'Location','southeast');
ylim([-0.05 1.05]);
saveas(f1,fullfile(resultsDir,'Gold_Timing_Acquisition_Success.png'));

% Plot 2: timing RMSE.
f2 = figure('Color','w','Name','Gold Timing RMSE');
plot(EbN0dB,delayRMSE.','-o','LineWidth',1.6,'MarkerSize',6);
grid on;
xlabel('E_b/N_0 (dB)');
ylabel('Timing estimation RMSE (chips)');
title('Pilot-based timing estimation error');
legend('User 1','User 2','User 3','Location','northeast');
saveas(f2,fullfile(resultsDir,'Gold_Timing_Acquisition_RMSE.png'));

% Plot 3: BER after acquisition.
berFloor = 0.5/max(sum(payloadBitsCompared,1));
f3 = figure('Color','w','Name','Gold BER After Acquisition');
semilogy(EbN0dB,max(BER_overall_afterAcquisition,berFloor),'-o', ...
    'LineWidth',1.7,'MarkerSize',7);
grid on;
set(gca,'YScale','log');
xlabel('E_b/N_0 (dB)');
ylabel('Overall payload BER (log scale)');
title('Gold CDMA payload BER after pilot-based timing acquisition');
ylim([berFloor 1]);
saveas(f3,fullfile(resultsDir,'Gold_Timing_Acquisition_BER.png'));

% Refresh the corrected Stage 9 graphs using its saved MAT results.
stage9Mat = fullfile(resultsDir,'Gold_Async_Timing_Output.mat');
if exist(stage9Mat,'file')
    update_gold_async_timing_plots(projectRoot);
end

fprintf('\n====================================================\n');
fprintf('STAGE 10 EXECUTION COMPLETE - REVIEW RESULTS BEFORE PASS\n');
fprintf('Noiseless pilot acquisition sanity check: PASS.\n');
fprintf('Acquisition success and post-acquisition BER are measured above.\n');
fprintf('This stage tests acquisition only; tracking is not implemented.\n');
fprintf('[SAVED] Results/Gold_Timing_Acquisition_Output.mat\n');
fprintf('[SAVED] Results/Gold_Timing_Acquisition_Success.png\n');
fprintf('[SAVED] Results/Gold_Timing_Acquisition_RMSE.png\n');
fprintf('[SAVED] Results/Gold_Timing_Acquisition_BER.png\n');

%% Local helper: superpose independently delayed user chip streams.
function composite = build_async_composite(userStreams,delays)
[K,L] = size(userStreams);
composite = zeros(1,max(delays)+L);
for u = 1:K
    idx = delays(u)+(1:L);
    composite(idx) = composite(idx)+userStreams(u,:);
end
end
