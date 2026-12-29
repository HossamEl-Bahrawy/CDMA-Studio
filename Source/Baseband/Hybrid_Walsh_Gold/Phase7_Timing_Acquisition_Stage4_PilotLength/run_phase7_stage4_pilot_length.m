% PHASE 7.4: PILOT-LENGTH COMPARISON UNDER AWGN
% Hybrid Walsh-Gold integer-chip timing acquisition.
% Keeps the Stage 7.3 channel, code family, search window, and Eb/N0 model.
% No payload BER, fractional-chip timing, multipath, fading, or tracking.

clc; clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'Dependencies'));
outDir = fullfile(here,'Results');
if exist(outDir,'dir') ~= 7, mkdir(outDir); end

%% 1) Fixed system and experiment settings
K = 3;
walshSF = 4;
G = 31;
SF = walshSF * G;                 % 124 chips/symbol
pilotLengths = [32 64 128 256];   % symbols per user
actualDelays = [0 7 15];          % channel truth; estimator does not receive it
searchDelays = 0:24;
EbN0dB = [-10 -5 0 5];            % same comparison range as Stage 7.3 subset
numTrials = 100;                  % retain Stage 7.3 trial count for comparability
randomSeed = 7404;

%% 2) Generate spreading codes and deterministic known pilot patterns
[C,info] = generate_hybrid_walsh_gold_codes(walshSF,G);
[~,Hp] = generate_walsh_codes(walshSF,K);

nP = numel(pilotLengths);
nS = numel(EbN0dB);
userSuccess = zeros(nP,nS,K);
userRMSE = zeros(nP,nS,K);
allUserSuccess = zeros(nP,nS);
allUserCI = zeros(nP,nS,2);
userSuccessCI = zeros(nP,nS,K,2);
meanPeak = zeros(nP,nS,K);
noiseVarianceBySNR = zeros(1,nS);
baselineEstimates = zeros(nP,K);
baselineErrors = zeros(nP,K);
pilotOverheadChips = pilotLengths * SF;
pilotDurationSymbols = pilotLengths;

%% 3) Verify noiseless acquisition separately for every pilot length
for p = 1:nP
    Npilot = pilotLengths(p);
    pilotSymbols = repmat(Hp,1,ceil(Npilot/size(Hp,2)));
    pilotSymbols = pilotSymbols(:,1:Npilot);
    templates = make_templates(pilotSymbols,C,SF);
    energies = sum(templates.^2,2).';
    L = Npilot*SF;
    rxLength = L + max(searchDelays);
    rxClean = zeros(1,rxLength);
    for u = 1:K
        idx = actualDelays(u) + (1:L);
        rxClean(idx) = rxClean(idx) + templates(u,:);
    end
    [est,~] = estimate_delays(rxClean,templates,energies,searchDelays);
    baselineEstimates(p,:) = est;
    baselineErrors(p,:) = est - actualDelays;
    if any(baselineErrors(p,:) ~= 0)
        error(['Noiseless baseline failed for pilot length %d. ', ...
            'AWGN results are stopped to avoid an invalid comparison.'],Npilot);
    end
    fprintf('Noiseless baseline PASS | pilot=%d | estimates=[%d %d %d]\n', ...
        Npilot,est(1),est(2),est(3));
end

%% 4) Monte Carlo: vary pilot length and Eb/N0
rng(randomSeed,'twister');
for p = 1:nP
    Npilot = pilotLengths(p);
    pilotSymbols = repmat(Hp,1,ceil(Npilot/size(Hp,2)));
    pilotSymbols = pilotSymbols(:,1:Npilot);
    templates = make_templates(pilotSymbols,C,SF);
    energies = sum(templates.^2,2).';
    L = Npilot*SF;
    rxLength = L + max(searchDelays);
    rxClean = zeros(1,rxLength);
    for u = 1:K
        idx = actualDelays(u) + (1:L);
        rxClean(idx) = rxClean(idx) + templates(u,:);
    end

    for s = 1:nS
        gammaB = 10^(EbN0dB(s)/10);
        noiseVariance = SF/(2*gammaB);
        noiseVarianceBySNR(s) = noiseVariance;
        noiseSigma = sqrt(noiseVariance);
        successCount = zeros(1,K);
        squaredErrorSum = zeros(1,K);
        peakSum = zeros(1,K);
        allCount = 0;

        for trial = 1:numTrials
            rxNoisy = rxClean + noiseSigma*randn(1,rxLength);
            [est,peaks] = estimate_delays(rxNoisy,templates,energies,searchDelays);
            err = est - actualDelays;
            successCount = successCount + (err == 0);
            squaredErrorSum = squaredErrorSum + err.^2;
            peakSum = peakSum + peaks;
            allCount = allCount + all(err == 0);
        end

        userSuccess(p,s,:) = reshape(successCount/numTrials,1,1,K);
        userRMSE(p,s,:) = reshape(sqrt(squaredErrorSum/numTrials),1,1,K);
        meanPeak(p,s,:) = reshape(peakSum/numTrials,1,1,K);
        allUserSuccess(p,s) = allCount/numTrials;
        allUserCI(p,s,:) = wilson_interval(allCount,numTrials);
        for u = 1:K
            userSuccessCI(p,s,u,:) = reshape(wilson_interval(successCount(u),numTrials),1,1,1,2);
        end

        fprintf('Pilot=%3d | Eb/N0=%5.1f dB | users=[%.3f %.3f %.3f] | all=%.3f\n', ...
            Npilot,EbN0dB(s),userSuccess(p,s,1),userSuccess(p,s,2), ...
            userSuccess(p,s,3),allUserSuccess(p,s));
    end
end

%% 5) Save complete results and experiment metadata
resultsFile = fullfile(outDir,'Phase7_Stage4_PilotLength_Results.mat');
save(resultsFile,'K','walshSF','G','SF','pilotLengths','pilotOverheadChips', ...
    'pilotDurationSymbols','actualDelays','searchDelays','EbN0dB','numTrials', ...
    'randomSeed','noiseVarianceBySNR','baselineEstimates','baselineErrors', ...
    'userSuccess','userRMSE','allUserSuccess','userSuccessCI','allUserCI', ...
    'meanPeak','C','info');

%% 6) Plot all-user acquisition probability versus Eb/N0
f = figure('Color','w'); hold on;
mk = {'o','s','^','d'};
for p = 1:nP
    plot(EbN0dB,allUserSuccess(p,:),['-' mk{p}], ...
        'LineWidth',1.5,'DisplayName',sprintf('Pilot %d',pilotLengths(p)));
end
grid on; ylim([-0.05 1.05]); xlabel('E_b/N_0 (dB)');
ylabel('All-user exact acquisition probability');
title('Pilot-length comparison: Hybrid Walsh-Gold timing acquisition');
legend('Location','southeast');
saveas(f,fullfile(outDir,'Phase7_Stage4_AllUser_Acquisition.png'));

%% 7) Plot mean user RMSE versus Eb/N0 for each pilot length
f = figure('Color','w'); hold on;
for p = 1:nP
    meanRMSE = mean(squeeze(userRMSE(p,:,:)),2).';
    plot(EbN0dB,meanRMSE,['-' mk{p}], ...
        'LineWidth',1.5,'DisplayName',sprintf('Pilot %d',pilotLengths(p)));
end
grid on; xlabel('E_b/N_0 (dB)'); ylabel('Mean user timing RMSE (chips)');
title('Timing RMSE versus pilot length under AWGN');
legend('Location','northeast');
saveas(f,fullfile(outDir,'Phase7_Stage4_Mean_Timing_RMSE.png'));

%% 8) Plot all-user success versus pilot overhead at each Eb/N0
f = figure('Color','w'); hold on;
for s = 1:nS
    plot(pilotOverheadChips,allUserSuccess(:,s),['-' mk{s}], ...
        'LineWidth',1.5,'DisplayName',sprintf('%g dB',EbN0dB(s)));
end
grid on; ylim([-0.05 1.05]); xlabel('Pilot overhead per user (chips)');
ylabel('All-user exact acquisition probability');
title('Acquisition reliability versus pilot overhead');
legend('Location','southeast');
saveas(f,fullfile(outDir,'Phase7_Stage4_Acquisition_vs_Overhead.png'));

%% 9) Summary
fprintf('\nPHASE 7.4 SUMMARY\n');
fprintf('Noiseless baseline: PASS for all pilot lengths.\n');
fprintf('Trials per point=%d; seed=%d; SF=%d; delays=[%d %d %d]; search=0:%d\n', ...
    numTrials,randomSeed,SF,actualDelays(1),actualDelays(2),actualDelays(3),max(searchDelays));
fprintf('AWGN model: real, sigma^2=SF/(2*EbN0_linear).\n');
for p = 1:nP
    fprintf('\nPilot=%d symbols/user (%d chips/user)\n', ...
        pilotLengths(p),pilotOverheadChips(p));
    for s = 1:nS
        ci = squeeze(allUserCI(p,s,:));
        fprintf(' Eb/N0=%5.1f dB | all-user=%.3f | 95%% Wilson CI=[%.3f, %.3f] | mean RMSE=%.4f chips\n', ...
            EbN0dB(s),allUserSuccess(p,s),ci(1),ci(2), ...
            mean(squeeze(userRMSE(p,s,:))));
    end
end
fprintf('\nSaved results: %s\n',resultsFile);
fprintf('Not included: payload BER, fractional-chip timing, multipath, fading, or tracking.\n');

%% Local functions
function templates = make_templates(pilotSymbols,codes,SFlocal)
    Klocal = size(codes,1);
    Nlocal = size(pilotSymbols,2);
    templates = zeros(Klocal,Nlocal*SFlocal);
    for user = 1:Klocal
        templates(user,:) = kron(pilotSymbols(user,:),codes(user,:));
    end
end

function [estimates,peakValues] = estimate_delays(rx,templates,energies,candidateDelays)
    Klocal = size(templates,1);
    estimates = zeros(1,Klocal);
    peakValues = zeros(1,Klocal);
    Llocal = size(templates,2);
    % Each row is the received window for one candidate delay.
    sampleIndex = candidateDelays(:) + (1:Llocal);
    segments = rx(sampleIndex);
    for user = 1:Klocal
        metric = abs(segments*templates(user,:).')/energies(user);
        [peakValues(user),ix] = max(metric);
        estimates(user) = candidateDelays(ix);
    end
end

function ci = wilson_interval(successes,n)
    z = 1.95996398454005;
    p = successes/n;
    den = 1 + z^2/n;
    center = (p + z^2/(2*n))/den;
    half = z*sqrt(p*(1-p)/n + z^2/(4*n^2))/den;
    ci = [max(0,center-half),min(1,center+half)];
end
