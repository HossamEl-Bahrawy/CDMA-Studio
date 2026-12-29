% PHASE 7.3: HYBRID WALSH-GOLD PILOT TIMING ACQUISITION UNDER AWGN
% Scope: integer-chip timing acquisition; no payload BER or timing tracking.
% The estimator does not use actualDelays. They are used only to build the
% simulated channel offsets and to score the estimated delays afterward.

clc; clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'Dependencies'));
outDir = fullfile(here,'Results');
if exist(outDir,'dir') ~= 7, mkdir(outDir); end

%% 1) Fixed system configuration (same Hybrid configuration as Stage 7.1-7.2)
K = 3;
walshSF = 4;
G = 31;
SF = walshSF * G;                 % 124 chips/symbol
Npilot = 128;                     % pilot symbols per user
actualDelays = [0 7 15];           % channel truth; not passed to estimator
searchDelays = 0:24;               % receiver search window
EbN0dB = [-10 -5 0 5 10];
numTrials = 100;                   % independent AWGN realizations per Eb/N0
randomSeed = 7303;

%% 2) Generate the same spreading codes and pilot structure as Stage 7.1-7.2
[C,info] = generate_hybrid_walsh_gold_codes(walshSF,G);
[~,Hp] = generate_walsh_codes(walshSF,K);
% Repeat the known Walsh pilot pattern to obtain 128 pilot symbols.
pilotSymbols = repmat(Hp,1,ceil(Npilot/size(Hp,2)));
pilotSymbols = pilotSymbols(:,1:Npilot);

pilotTemplates = zeros(K,Npilot*SF);
for u = 1:K
    pilotTemplates(u,:) = kron(pilotSymbols(u,:),C(u,:));
end
pilotEnergy = sum(pilotTemplates.^2,2).';

% Build noiseless asynchronous composite capture. The capture includes the
% full search window so every candidate delay has a complete template.
L = Npilot*SF;
rxLength = L + max(searchDelays);
rxClean = zeros(1,rxLength);
for u = 1:K
    idx = actualDelays(u) + (1:L);
    rxClean(idx) = rxClean(idx) + pilotTemplates(u,:);
end

%% 3) Baseline check: estimator must recover all offsets without noise
[baselineEstimates,baselinePeaks] = estimate_delays( ...
    rxClean,pilotTemplates,pilotEnergy,searchDelays);
baselineErrors = baselineEstimates - actualDelays;
if any(baselineErrors ~= 0)
    error(['Noiseless baseline failed. Do not interpret AWGN results. ', ...
           'Check pilot construction, capture length, and estimator.']);
end

%% 4) AWGN Monte Carlo experiment
% Each user's pilot-symbol energy is SF for unit-amplitude BPSK chips.
% Therefore sigma^2 = N0/2 = SF/(2*10^(Eb/N0/10)).
rng(randomSeed,'twister');
numSNR = numel(EbN0dB);
userSuccess = zeros(numSNR,K);
userRMSE = zeros(numSNR,K);
allUserSuccess = zeros(numSNR,1);
allUserCI = zeros(numSNR,2);
userSuccessCI = zeros(numSNR,K,2);
meanPeak = zeros(numSNR,K);
noiseVarianceBySNR = zeros(1,numSNR);

for s = 1:numSNR
    gammaB = 10^(EbN0dB(s)/10);
    noiseVariance = SF/(2*gammaB);
    noiseVarianceBySNR(s) = noiseVariance;
    noiseSigma = sqrt(noiseVariance);
    successCount = zeros(1,K);
    squaredErrorSum = zeros(1,K);
    peakSum = zeros(1,K);
    allCount = 0;

    for trial = 1:numTrials
        noise = noiseSigma * randn(1,rxLength);
        rxNoisy = rxClean + noise;
        [estimates,peaks] = estimate_delays( ...
            rxNoisy,pilotTemplates,pilotEnergy,searchDelays);
        errors = estimates - actualDelays;

        successCount = successCount + (errors == 0);
        squaredErrorSum = squaredErrorSum + errors.^2;
        peakSum = peakSum + peaks;
        allCount = allCount + all(errors == 0);
    end

    userSuccess(s,:) = successCount/numTrials;
    userRMSE(s,:) = sqrt(squaredErrorSum/numTrials);
    meanPeak(s,:) = peakSum/numTrials;
    allUserSuccess(s) = allCount/numTrials;

    for u = 1:K
        userSuccessCI(s,u,:) = wilson_interval(successCount(u),numTrials);
    end
    allUserCI(s,:) = wilson_interval(allCount,numTrials);

    fprintf('Eb/N0=%5.1f dB | user success=[%.3f %.3f %.3f] | all-user=%.3f\n', ...
        EbN0dB(s),userSuccess(s,1),userSuccess(s,2), ...
        userSuccess(s,3),allUserSuccess(s));
end

%% 5) Save numeric results and metadata
resultsFile = fullfile(outDir,'Phase7_Stage3_AWGN_Results.mat');
save(resultsFile,'K','walshSF','G','SF','Npilot','actualDelays', ...
    'searchDelays','EbN0dB','numTrials','randomSeed','noiseVarianceBySNR', ...
    'baselineEstimates','baselineErrors','baselinePeaks','userSuccess', ...
    'userRMSE','allUserSuccess','userSuccessCI','allUserCI','meanPeak', ...
    'pilotSymbols','pilotTemplates','C','info');

%% 6) Plot acquisition success probability
f = figure('Color','w');
plot(EbN0dB,userSuccess(:,1),'-o','LineWidth',1.4,'DisplayName','User 1'); hold on;
plot(EbN0dB,userSuccess(:,2),'-s','LineWidth',1.4,'DisplayName','User 2');
plot(EbN0dB,userSuccess(:,3),'-^','LineWidth',1.4,'DisplayName','User 3');
plot(EbN0dB,allUserSuccess,'k--d','LineWidth',1.6,'DisplayName','All users');
grid on; ylim([-0.05 1.05]); xlabel('E_b/N_0 (dB)');
ylabel('Exact acquisition probability');
title(sprintf('Hybrid Walsh-Gold timing acquisition (SF=%d, pilot=%d)',SF,Npilot));
legend('Location','southeast');
saveas(f,fullfile(outDir,'Phase7_Stage3_Acquisition_Probability.png'));

%% 7) Plot timing RMSE
f = figure('Color','w');
plot(EbN0dB,userRMSE(:,1),'-o','LineWidth',1.4,'DisplayName','User 1'); hold on;
plot(EbN0dB,userRMSE(:,2),'-s','LineWidth',1.4,'DisplayName','User 2');
plot(EbN0dB,userRMSE(:,3),'-^','LineWidth',1.4,'DisplayName','User 3');
grid on; xlabel('E_b/N_0 (dB)'); ylabel('Timing RMSE (chips)');
title('Timing estimation RMSE under AWGN');
legend('Location','northeast');
saveas(f,fullfile(outDir,'Phase7_Stage3_Timing_RMSE.png'));

%% 8) Human-readable summary
fprintf('\nPHASE 7.3 SUMMARY\n');
fprintf('Noiseless baseline: PASS (estimated delays [%d %d %d])\n', ...
    baselineEstimates(1),baselineEstimates(2),baselineEstimates(3));
fprintf('Trials per Eb/N0 = %d; seed = %d\n',numTrials,randomSeed);
fprintf('Noise model: real AWGN, sigma^2 = SF/(2*EbN0_linear)\n');
for s = 1:numSNR
    fprintf('Eb/N0=%5.1f dB | all-user success=%.3f | 95%% Wilson CI=[%.3f, %.3f]\n', ...
        EbN0dB(s),allUserSuccess(s),allUserCI(s,1),allUserCI(s,2));
end
fprintf('Saved results: %s\n',resultsFile);
fprintf('Not included: payload BER, fractional-chip timing, multipath, fading, or tracking.\n');

%% Local functions
function [estimates,peakValues] = estimate_delays(rx,templates,energies,candidateDelays)
    Klocal = size(templates,1);
    estimates = zeros(1,Klocal);
    peakValues = zeros(1,Klocal);
    templateLength = size(templates,2);
    for user = 1:Klocal
        metric = zeros(1,numel(candidateDelays));
        for q = 1:numel(candidateDelays)
            d = candidateDelays(q);
            segment = rx(d+(1:templateLength));
            metric(q) = abs(sum(segment.*templates(user,:)))/energies(user);
        end
        [peakValues(user),ix] = max(metric);
        estimates(user) = candidateDelays(ix);
    end
end

function ci = wilson_interval(successes,n)
    z = 1.95996398454005;
    p = successes/n;
    denom = 1 + z^2/n;
    center = (p + z^2/(2*n))/denom;
    half = z*sqrt(p*(1-p)/n + z^2/(4*n^2))/denom;
    ci = [max(0,center-half),min(1,center+half)];
end
