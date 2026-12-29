%% RUN_GOLD_STAGE11_1_STATISTICAL_VALIDATION
% Stage 11.1: higher-confidence Monte-Carlo validation of pilot length.
% Uses the existing Stage 11 system and acquisition function.
% This script does NOT modify the original Stage 11 script or team functions.

clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));

resultsDir = fullfile(projectRoot,'Results');
txFile = fullfile(resultsDir,'Gold_Transmitter_Output.mat');
codeFile = fullfile(resultsDir,'Gold_Code_Validation_Output.mat');
if ~exist(txFile,'file') || ~exist(codeFile,'file')
    error('Required Gold transmitter/code validation MAT files are missing. Run the earlier Gold stages first.');
end

T = load(txFile,'data','C');
G = load(codeFile,'C');
data = T.data; C = T.C;
[K,Nbits] = size(data);
SF = size(C,2);
if K ~= 3 || SF ~= 31 || ~isequal(C,G.C)
    error('Expected the established 3-user SF=31 Gold configuration.');
end

pilotLengths = [32 64 128 256];
EbN0dB = [-15 -10 -5 0 5];
actualDelays = [0 7 15];
maxDelay = 24;
Ntrials = 500;                 % statistical validation trial count
nL = numel(pilotLengths); nS = numel(EbN0dB);

successUser = zeros(K,nL,nS);
successAll = zeros(nL,nS);
rmseUser = zeros(K,nL,nS);
rmseMean = zeros(nL,nS);
ciAll = zeros(nL,nS,2);        % Wilson 95% confidence interval
pilotOverhead = 100*pilotLengths./(pilotLengths+Nbits);

rng(111101,'twister');

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 11.1: STATISTICAL VALIDATION\n');
fprintf('====================================================\n');
fprintf('Payload: %d users x %d bits, SF=%d\n',K,Nbits,SF);
fprintf('Pilot lengths: '); fprintf('%d ',pilotLengths); fprintf('symbols/user\n');
fprintf('Eb/N0: '); fprintf('%g ',EbN0dB); fprintf('dB\n');
fprintf('Trials per pilot length/SNR: %d\n',Ntrials);
fprintf('Actual delays: '); fprintf('%d ',actualDelays); fprintf('chips; search 0:%d\n',maxDelay);
fprintf('Noise variance: SF/(2*10^(Eb/N0_dB/10)); real AWGN.\n');
fprintf('Wilson 95%% confidence intervals are reported for all-users success.\n');

% Noiseless guard check before the Monte-Carlo loop.
[~,pilotBPSK] = generate_user_data(K,max(pilotLengths),7654321);
[~,pilotStreamsMax,~] = spread_gold_symbols(pilotBPSK,C);
for li = 1:nL
    L = pilotLengths(li)*SF;
    templates = pilotStreamsMax(:,1:L);
    clean = local_async_sum(templates,actualDelays);
    clean = [clean zeros(1,maxDelay)];
    est = acquire_gold_timing_pilot(clean,templates,maxDelay);
    assert(isequal(est,actualDelays), ...
        'Noiseless timing acquisition failed for pilot length %d.',pilotLengths(li));
end
fprintf('[PASS] Noiseless acquisition for all four pilot lengths.\n');

for li = 1:nL
    Lpilot = pilotLengths(li);
    L = Lpilot*SF;
    fprintf('\n--- Pilot length %d symbols (%d chips), overhead %.6f%% ---\n', ...
        Lpilot,L,pilotOverhead(li));

    for si = 1:nS
        sigma = sqrt(SF/(2*10^(EbN0dB(si)/10)));
        delayErr = zeros(K,Ntrials);
        nAllSuccess = 0;

        % Generate a fresh known pilot per trial. All four pilot lengths use
        % nested prefixes from the same max-length pilot for fair comparison.
        for tr = 1:Ntrials
            [~,pBPSK] = generate_user_data(K,max(pilotLengths), ...
                5000000 + tr);
            [~,pStreamsMax,~] = spread_gold_symbols(pBPSK,C);
            templates = pStreamsMax(:,1:L);

            clean = local_async_sum(templates,actualDelays);
            clean = [clean zeros(1,maxDelay)];
            noisy = clean + sigma*randn(size(clean));

            est = acquire_gold_timing_pilot(noisy,templates,maxDelay);
            delayErr(:,tr) = est(:)-actualDelays(:);
            nAllSuccess = nAllSuccess + all(delayErr(:,tr)==0);
        end

        successUser(:,li,si) = mean(delayErr==0,2);
        successAll(li,si) = nAllSuccess/Ntrials;
        rmseUser(:,li,si) = sqrt(mean(delayErr.^2,2));
        rmseMean(li,si) = mean(rmseUser(:,li,si));

        % Wilson score interval for binomial all-users acquisition success.
        z = 1.96; n = Ntrials; phat = successAll(li,si);
        denom = 1 + z^2/n;
        center = (phat + z^2/(2*n))/denom;
        half = z*sqrt(phat*(1-phat)/n + z^2/(4*n^2))/denom;
        ciAll(li,si,:) = [max(0,center-half), min(1,center+half)];

        fprintf('Eb/N0=%6.1f dB | all-users=%.3f [95%% CI %.3f, %.3f] | RMSE=%.4f chips | per-user=', ...
            EbN0dB(si),phat,ciAll(li,si,1),ciAll(li,si,2),rmseMean(li,si));
        fprintf(' %.3f',successUser(:,li,si)); fprintf('\n');
    end
end

% Summary: minimum pilot length reaching at least 95% all-user success
% at each SNR, based on the measured point estimate.
minPilot95 = nan(1,nS);
for si = 1:nS
    idx = find(successAll(:,si) >= 0.95,1,'first');
    if ~isempty(idx), minPilot95(si) = pilotLengths(idx); end
end

stage11_1Info.trials = Ntrials;
stage11_1Info.confidenceLevel = 0.95;
stage11_1Info.interval = 'Wilson score interval, binomial all-users success';
stage11_1Info.pilotLengthsSymbols = pilotLengths;
stage11_1Info.EbN0dB = EbN0dB;
stage11_1Info.actualDelaysChips = actualDelays;
stage11_1Info.maxSearchDelayChips = maxDelay;
stage11_1Info.noiseVariance = 'sigma^2 = SF/(2*10^(Eb/N0_dB/10))';
stage11_1Info.channel = 'Unit gain, integer-chip delays, real AWGN';
stage11_1Info.limitation = 'Acquisition only; no tracking, fractional delay, multipath, fading, or payload BER.';
stage11_1Info.minPilotFor95PercentPointEstimate = minPilot95;

save(fullfile(resultsDir,'Gold_Pilot_Length_Statistical_Validation.mat'), ...
    'pilotLengths','EbN0dB','actualDelays','maxDelay','Ntrials', ...
    'successUser','successAll','rmseUser','rmseMean','ciAll', ...
    'pilotOverhead','minPilot95','stage11_1Info','SF','Nbits','-v7.3');

% Plot Wilson confidence intervals as asymmetric error-bar lengths.
% Explicit reshape avoids dimension/orientation ambiguity from squeeze().
f1 = figure('Color','w','Name','Gold Pilot Statistical Success');
hold on;
for li = 1:nL
    y = reshape(successAll(li,:),1,[]);
    lowerCI = reshape(ciAll(li,:,1),1,[]);
    upperCI = reshape(ciAll(li,:,2),1,[]);

    % errorbar expects distances from the measured point, not CI endpoints.
    errLower = max(0,y-lowerCI);
    errUpper = max(0,upperCI-y);

    % Guard against numerical round-off and malformed intervals.
    errLower = min(errLower,y);
    errUpper = min(errUpper,1-y);
    assert(all(lowerCI <= y+1e-12) && all(upperCI >= y-1e-12), ...
        'Wilson CI does not contain the measured success probability.');
    assert(all(errLower >= 0) && all(errUpper >= 0), ...
        'Error-bar lengths must be nonnegative.');

    errorbar(EbN0dB,y,errLower,errUpper,'-o', ...
        'LineWidth',1.5,'MarkerSize',6,'CapSize',8);
end
grid on;
xlim([min(EbN0dB)-1 max(EbN0dB)+1]);
ylim([0 1.03]);
yticks(0:0.1:1);
xlabel('E_b/N_0 (dB)');
ylabel('All-users acquisition success probability');
title(sprintf('Gold CDMA pilot-length validation (%d trials/point)',Ntrials));
legend(arrayfun(@(x)sprintf('%d pilot symbols',x),pilotLengths,'UniformOutput',false), ...
    'Location','southeast');
saveas(f1,fullfile(resultsDir,'Gold_Pilot_Statistical_Success.png'));

f2 = figure('Color','w','Name','Gold Pilot Statistical RMSE');
plot(EbN0dB,rmseMean.','-o','LineWidth',1.5,'MarkerSize',6);
grid on; xlabel('E_b/N_0 (dB)'); ylabel('Mean timing RMSE (chips)');
title(sprintf('Timing RMSE with %d Monte-Carlo trials',Ntrials));
legend(arrayfun(@(x)sprintf('%d pilot symbols',x),pilotLengths,'UniformOutput',false), ...
    'Location','northeast');
saveas(f2,fullfile(resultsDir,'Gold_Pilot_Statistical_RMSE.png'));

fprintf('\nMinimum tested pilot length with >=95%% measured all-user success:\n');
for si = 1:nS
    if isnan(minPilot95(si))
        fprintf('  Eb/N0=%g dB: none of the tested lengths\n',EbN0dB(si));
    else
        fprintf('  Eb/N0=%g dB: %d symbols/user\n',EbN0dB(si),minPilot95(si));
    end
end
fprintf('\nSTAGE 11.1 EXECUTION COMPLETE - REVIEW OUTPUT AND CONFIDENCE INTERVALS.\n');
fprintf('[SAVED] Results/Gold_Pilot_Length_Statistical_Validation.mat\n');
fprintf('[SAVED] Results/Gold_Pilot_Statistical_Success.png\n');
fprintf('[SAVED] Results/Gold_Pilot_Statistical_RMSE.png\n');

function composite = local_async_sum(streams,delays)
[K,L] = size(streams);
composite = zeros(1,max(delays)+L);
for u = 1:K
    ix = delays(u)+(1:L);
    composite(ix) = composite(ix)+streams(u,:);
end
end
