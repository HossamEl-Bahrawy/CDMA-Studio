% PHASE 7.5: END-TO-END PILOT TIMING ACQUISITION AND PAYLOAD RECOVERY
% Hybrid Walsh-Gold CDMA, asynchronous integer-chip user delays, real AWGN.
%
% The estimator receives only the composite received signal and known pilot
% templates. Actual delays are used ONLY for the perfect-timing benchmark
% and for scoring acquisition accuracy.
%
% Frame per user: [known pilot | zero guard | random BPSK payload].
% No fractional-chip timing, multipath, fading, CFO, or timing tracking.

clc; clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here,'Dependencies'));
outDir = fullfile(here,'Results');
if exist(outDir,'dir') ~= 7, mkdir(outDir); end

%% 1) Experiment configuration
K = 3;
walshSF = 4;
G = 31;
SF = walshSF * G;                         % 124 chips per symbol
pilotLengths = [128 256];                 % compare practical candidates
NpayloadBits = 1000;                      % per user, per Monte Carlo trial
guardChips = 24;                          % covers the full acquisition search span
actualDelays = [0 7 15];                  % hidden from timing estimator
searchDelays = 0:24;
EbN0dB = [-10 -5 0 5];
numTrials = 100;
randomSeed = 7505;

%% 2) Generate project spreading codes and known pilot patterns
[C,info] = generate_hybrid_walsh_gold_codes(walshSF,G);
[~,pilotBase] = generate_walsh_codes(walshSF,K);
nP = numel(pilotLengths);
nS = numel(EbN0dB);

% Metrics: dimensions are pilot length x SNR x user (where applicable).
userAcqSuccess = zeros(nP,nS,K);
allUserAcqSuccess = zeros(nP,nS);
perfectBER = zeros(nP,nS,K);
estimatedBER = zeros(nP,nS,K);
estimatedBER_givenSuccess = nan(nP,nS,K);
meanPeakMetric = zeros(nP,nS,K);
noiseVariance = zeros(1,nS);
perfectErrorCount = zeros(nP,nS,K);
estimatedErrorCount = zeros(nP,nS,K);
conditionalErrorCount = zeros(nP,nS,K);
conditionalBitCount = zeros(nP,nS,K);

%% 3) Noiseless acquisition baseline and frame/index validation
baselineEstimates = zeros(nP,K);
baselineErrors = zeros(nP,K);
for p = 1:nP
    Npilot = pilotLengths(p);
    pilotSymbols = repmat(pilotBase,1,ceil(Npilot/size(pilotBase,2)));
    pilotSymbols = pilotSymbols(:,1:Npilot);
    pilotTemplates = make_pilot_templates(pilotSymbols,C,SF);
    pilotChipLength = Npilot*SF;

    % A deterministic payload is included to validate frame construction.
    testBits = repmat([0 1],K,ceil(NpayloadBits/2));
    testBits = testBits(:,1:NpayloadBits);
    testFrames = make_user_frames(pilotTemplates,C,testBits,SF,guardChips);
    frameLength = size(testFrames,2);
    rxLength = frameLength + max(searchDelays);
    rxClean = combine_delayed_frames(testFrames,actualDelays,rxLength);

    [est,~] = estimate_delays(rxClean,pilotTemplates,searchDelays);
    baselineEstimates(p,:) = est;
    baselineErrors(p,:) = est-actualDelays;
    if any(baselineErrors(p,:) ~= 0)
        error('Noiseless acquisition baseline failed for pilot length %d.',Npilot);
    end

    % Verify all perfect-timing payload windows are within the received frame.
    payloadStart = actualDelays + pilotChipLength + guardChips + 1;
    payloadEnd = payloadStart + NpayloadBits*SF - 1;
    if any(payloadStart < 1) || any(payloadEnd > rxLength)
        error('Payload indexing validation failed for pilot length %d.',Npilot);
    end
    fprintf('Noiseless acquisition baseline PASS | pilot=%d | estimates=[%d %d %d]\n', ...
        Npilot,est(1),est(2),est(3));
end

%% 4) Monte Carlo end-to-end evaluation
rng(randomSeed,'twister');
for p = 1:nP
    Npilot = pilotLengths(p);
    pilotSymbols = repmat(pilotBase,1,ceil(Npilot/size(pilotBase,2)));
    pilotSymbols = pilotSymbols(:,1:Npilot);
    pilotTemplates = make_pilot_templates(pilotSymbols,C,SF);
    pilotChipLength = Npilot*SF;
    frameLength = pilotChipLength + guardChips + NpayloadBits*SF;
    rxLength = frameLength + max(searchDelays);

    for s = 1:nS
        gammaB = 10^(EbN0dB(s)/10);
        sigma2 = SF/(2*gammaB);
        noiseVariance(s) = sigma2;
        noiseSigma = sqrt(sigma2);
        acqCount = zeros(1,K);
        allAcqCount = 0;
        perfectErrs = zeros(1,K);
        estimatedErrs = zeros(1,K);
        conditionalErrs = zeros(1,K);
        conditionalBits = zeros(1,K);
        peakAccumulator = zeros(1,K);

        for trial = 1:numTrials
            % Independent random payload for each user.
            txBits = randi([0 1],K,NpayloadBits);
            userFrames = make_user_frames(pilotTemplates,C,txBits,SF,guardChips);
            rxClean = combine_delayed_frames(userFrames,actualDelays,rxLength);
            rx = rxClean + noiseSigma*randn(1,rxLength);

            % Acquisition: actualDelays are NOT passed to this estimator.
            [estimatedDelays,peakValues] = estimate_delays(rx,pilotTemplates,searchDelays);
            timingOK = (estimatedDelays == actualDelays);
            acqCount = acqCount + timingOK;
            allAcqCount = allAcqCount + all(timingOK);
            peakAccumulator = peakAccumulator + peakValues;

            % Perfect timing is a benchmark only; estimated timing is the
            % actual receiver path under test.
            bitsPerfect = recover_payload(rx,actualDelays,pilotChipLength, ...
                guardChips,NpayloadBits,C,SF);
            bitsEstimated = recover_payload(rx,estimatedDelays,pilotChipLength, ...
                guardChips,NpayloadBits,C,SF);

            perfectErrs = perfectErrs + sum(bitsPerfect ~= txBits,2).';
            estimatedErrs = estimatedErrs + sum(bitsEstimated ~= txBits,2).';
            for user = 1:K
                if timingOK(user)
                    conditionalErrs(user) = conditionalErrs(user) + ...
                        sum(bitsEstimated(user,:) ~= txBits(user,:));
                    conditionalBits(user) = conditionalBits(user) + NpayloadBits;
                end
            end
        end

        userAcqSuccess(p,s,:) = reshape(acqCount/numTrials,1,1,K);
        allUserAcqSuccess(p,s) = allAcqCount/numTrials;
        perfectErrorCount(p,s,:) = reshape(perfectErrs,1,1,K);
        estimatedErrorCount(p,s,:) = reshape(estimatedErrs,1,1,K);
        conditionalErrorCount(p,s,:) = reshape(conditionalErrs,1,1,K);
        conditionalBitCount(p,s,:) = reshape(conditionalBits,1,1,K);
        perfectBER(p,s,:) = reshape(perfectErrs/(numTrials*NpayloadBits),1,1,K);
        estimatedBER(p,s,:) = reshape(estimatedErrs/(numTrials*NpayloadBits),1,1,K);
        for user = 1:K
            if conditionalBits(user) > 0
                estimatedBER_givenSuccess(p,s,user) = ...
                    conditionalErrs(user)/conditionalBits(user);
            end
        end
        meanPeakMetric(p,s,:) = reshape(peakAccumulator/numTrials,1,1,K);

        fprintf(['Pilot=%3d | Eb/N0=%5.1f dB | all-acq=%.3f | ', ...
            'perfect BER=%.5g | estimated BER=%.5g\n'], ...
            Npilot,EbN0dB(s),allUserAcqSuccess(p,s), ...
            mean(squeeze(perfectBER(p,s,:))), ...
            mean(squeeze(estimatedBER(p,s,:))));
    end
end

%% 5) Save results and metadata
resultsFile = fullfile(outDir,'Phase7_Stage5_EndToEnd_Results.mat');
save(resultsFile,'K','walshSF','G','SF','pilotLengths','NpayloadBits', ...
    'guardChips','actualDelays','searchDelays','EbN0dB','numTrials', ...
    'randomSeed','noiseVariance','baselineEstimates','baselineErrors', ...
    'userAcqSuccess','allUserAcqSuccess','perfectBER','estimatedBER', ...
    'estimatedBER_givenSuccess','perfectErrorCount','estimatedErrorCount', ...
    'conditionalErrorCount','conditionalBitCount','meanPeakMetric','C','info');

%% 6) Plot acquisition probability
markers = {'o','s'};
f = figure('Color','w'); hold on;
for p = 1:nP
    plot(EbN0dB,allUserAcqSuccess(p,:),['-' markers{p}], ...
        'LineWidth',1.6,'DisplayName',sprintf('Pilot %d',pilotLengths(p)));
end
grid on; ylim([-0.05 1.05]); xlabel('E_b/N_0 (dB)');
ylabel('All-user exact acquisition probability');
title('Phase 7.5: timing acquisition success');
legend('Location','southeast');
saveas(f,fullfile(outDir,'Phase7_Stage5_Acquisition_Probability.png'));

%% 7) Plot mean BER: perfect timing versus estimated timing
% A small plotting floor makes measured zero-BER points visible on log axes;
% saved BER arrays retain their true values (including exact zeros).
plotFloor = 0.5/(numTrials*NpayloadBits);
f = figure('Color','w'); hold on;
for p = 1:nP
    pBER = mean(squeeze(perfectBER(p,:,:)),2).';
    eBER = mean(squeeze(estimatedBER(p,:,:)),2).';
    semilogy(EbN0dB,max(pBER,plotFloor),['-' markers{p}], ...
        'LineWidth',1.6,'DisplayName',sprintf('Perfect timing, pilot %d',pilotLengths(p)));
    semilogy(EbN0dB,max(eBER,plotFloor),['--' markers{p}], ...
        'LineWidth',1.6,'DisplayName',sprintf('Estimated timing, pilot %d',pilotLengths(p)));
end
grid on; xlabel('E_b/N_0 (dB)'); ylabel('Mean user BER');
title('Phase 7.5: payload BER with perfect versus acquired timing');
legend('Location','southwest');
saveas(f,fullfile(outDir,'Phase7_Stage5_Perfect_vs_Estimated_BER.png'));

%% 8) Plot BER conditioned on successful acquisition
f = figure('Color','w'); hold on;
for p = 1:nP
    condBER = mean(squeeze(estimatedBER_givenSuccess(p,:,:)),2,'omitnan').';
    semilogy(EbN0dB,max(condBER,plotFloor),['-' markers{p}], ...
        'LineWidth',1.6,'DisplayName',sprintf('Pilot %d',pilotLengths(p)));
end
grid on; xlabel('E_b/N_0 (dB)'); ylabel('Mean payload BER | correct timing');
title('Payload BER conditioned on successful timing acquisition');
legend('Location','southwest');
saveas(f,fullfile(outDir,'Phase7_Stage5_Conditional_BER.png'));

%% 9) Summary
fprintf('\nPHASE 7.5 SUMMARY\n');
fprintf('Noiseless timing baseline: PASS for pilot lengths [%s].\n',num2str(pilotLengths));
fprintf('K=%d, SF=%d, payload=%d bits/user/trial, trials=%d, guard=%d chips.\n', ...
    K,SF,NpayloadBits,numTrials,guardChips);
fprintf('Delays=[%d %d %d] chips; estimator search=0:%d chips.\n', ...
    actualDelays(1),actualDelays(2),actualDelays(3),max(searchDelays));
fprintf('AWGN model: real, sigma^2=SF/(2*EbN0_linear).\n');
for p = 1:nP
    fprintf('\nPilot=%d symbols/user (%d pilot chips/user)\n', ...
        pilotLengths(p),pilotChipLengthFor(pilotLengths(p),SF));
    for s = 1:nS
        fprintf([' Eb/N0=%5.1f dB | all-acq=%.3f | perfect BER=%.6g | ', ...
            'estimated BER=%.6g | BER|correct timing=%.6g\n'], ...
            EbN0dB(s),allUserAcqSuccess(p,s), ...
            mean(squeeze(perfectBER(p,s,:))), ...
            mean(squeeze(estimatedBER(p,s,:))), ...
            mean(squeeze(estimatedBER_givenSuccess(p,s,:)),'omitnan'));
    end
end
fprintf('\nSaved results: %s\n',resultsFile);
fprintf('Scope exclusions: fractional-chip timing, multipath, fading, CFO, and tracking.\n');

%% Local functions
function templates = make_pilot_templates(pilotSymbols,codes,SFlocal)
    Klocal = size(codes,1);
    Nlocal = size(pilotSymbols,2);
    templates = zeros(Klocal,Nlocal*SFlocal);
    for user = 1:Klocal
        templates(user,:) = kron(pilotSymbols(user,:),codes(user,:));
    end
end

function frames = make_user_frames(pilotTemplates,codes,bits,SFlocal,guardLength)
    Klocal = size(codes,1);
    payloadSymbols = 2*double(bits)-1; % bit 0 -> -1, bit 1 -> +1
    payloadLength = size(bits,2)*SFlocal;
    pilotLength = size(pilotTemplates,2);
    frames = zeros(Klocal,pilotLength+guardLength+payloadLength);
    for user = 1:Klocal
        payloadChips = kron(payloadSymbols(user,:),codes(user,:));
        frames(user,:) = [pilotTemplates(user,:),zeros(1,guardLength),payloadChips];
    end
end

function rx = combine_delayed_frames(frames,delays,rxLength)
    Klocal = size(frames,1);
    rx = zeros(1,rxLength);
    frameLength = size(frames,2);
    for user = 1:Klocal
        idx = delays(user)+(1:frameLength);
        rx(idx) = rx(idx)+frames(user,:);
    end
end

function [estimates,peakValues] = estimate_delays(rx,pilotTemplates,candidateDelays)
    Klocal = size(pilotTemplates,1);
    Llocal = size(pilotTemplates,2);
    sampleIndex = candidateDelays(:)+(1:Llocal);
    segments = rx(sampleIndex);
    estimates = zeros(1,Klocal);
    peakValues = zeros(1,Klocal);
    for user = 1:Klocal
        energy = sum(pilotTemplates(user,:).^2);
        metric = abs(segments*pilotTemplates(user,:).')/energy;
        [peakValues(user),ix] = max(metric);
        estimates(user) = candidateDelays(ix);
    end
end

function bitsOut = recover_payload(rx,delays,pilotChipLength,guardLength,Nbits,codes,SFlocal)
    Klocal = size(codes,1);
    bitsOut = zeros(Klocal,Nbits);
    payloadChipLength = Nbits*SFlocal;
    for user = 1:Klocal
        firstChip = delays(user)+pilotChipLength+guardLength+1;
        lastChip = firstChip+payloadChipLength-1;
        segment = rx(firstChip:lastChip);
        chipMatrix = reshape(segment,SFlocal,Nbits);
        despreadProducts = bsxfun(@times,chipMatrix,codes(user,:).');
        softSymbols = sum(despreadProducts,1)/SFlocal;
        bitsOut(user,:) = (softSymbols >= 0);
    end
end

function n = pilotChipLengthFor(nSymbols,SFlocal)
    n = nSymbols*SFlocal;
end
