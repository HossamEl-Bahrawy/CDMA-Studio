%% RUN_GOLD_ASYNC_TIMING_OFFSETS
% Stage 9: independent integer-chip timing offsets between users.
%
% Reuses the saved SF=31 payload, Gold codes and original team receiver
% functions. Does not regenerate data or modify member-owned functions.
%
% Two scenarios:
%   1) Synchronous reference: delays = [0 0 0] chips
%   2) Asynchronous users: delays = [0 7 15] chips
%
% Each user's receiver is aligned to THAT user's known timing offset.
% This is an oracle-timing experiment to isolate asynchronous MAI/ISI.
% It does NOT perform timing acquisition or tracking.
%
% Only integer-chip delays are modeled. Fractional-chip delay, pulse
% shaping, multipath, fading and carrier/timing recovery are excluded.
%
% AWGN uses the Stage 8 equal-Eb/N0 convention:
% unit BPSK chip amplitude, Ec=1, Eb=SF, real noise variance N0/2:
% sigma^2 = SF/(2*10^(EbN0_dB/10)).

clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));

resultsDir = fullfile(projectRoot,'Results');
txFile = fullfile(resultsDir,'Gold_Transmitter_Output.mat');
codeFile = fullfile(resultsDir,'Gold_Code_Validation_Output.mat');

if ~exist(txFile,'file')
    error('Missing saved transmitter output: %s',txFile);
end
if ~exist(codeFile,'file')
    error('Missing saved Gold code validation output: %s',codeFile);
end

T = load(txFile,'data','userChipStreams','C','bpskSymbols');
G = load(codeFile,'C','userShifts');

data = T.data;
[K,Nbits] = size(data);
SF = size(T.C,2);
if K ~= 3 || SF ~= 31
    error('Stage 9 expects the established 3-user, SF=31 Gold system.');
end

% Verify saved transmitter and code-validation outputs agree.
if ~isequal(size(T.C),size(G.C)) || any(T.C(:) ~= G.C(:))
    error('Gold code matrix in TX output does not match code-validation output.');
end
C = T.C;
userChipStreams = T.userChipStreams;
L = Nbits*SF;

if ~isequal(size(userChipStreams),[K L])
    error('Saved per-user chip streams have unexpected dimensions.');
end

% Verify saved streams against original data and assigned codes.
bpsk = 2*double(data)-1;
for k = 1:K
    expected = reshape((bpsk(k,:).'*C(k,:)).',1,[]);
    if ~isequal(expected,userChipStreams(k,:))
        error('Saved chip stream mismatch for user %d.',k);
    end
end

scenarioNames = {'Synchronous','Asynchronous'};
delayChips = [0 0 0; 0 7 15];
EbN0dB = [-5 0 5 10];
nScenarios = size(delayChips,1);
nSNR = numel(EbN0dB);

BER_noiseless = zeros(K,nScenarios);
BER_awgn = zeros(K,nScenarios,nSNR);
BER_overall = zeros(nScenarios,nSNR);
bitErrors = zeros(K,nScenarios,nSNR);
validBitsPerUser = zeros(K,nScenarios);
decisionMarginNoiseless = zeros(K,nScenarios);
noiseVariance = zeros(nScenarios,nSNR);
measuredEbN0dB = zeros(nScenarios,nSNR);
timingInfo = cell(1,nScenarios);
correlationMatrix = (C*C.')/SF;

rng(9209,'twister');

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 9: INDEPENDENT USER TIMING OFFSETS\n');
fprintf('====================================================\n');
fprintf('[PASS] Loaded saved payload: %d users x %d bits, SF=%d.\n',K,Nbits,SF);
fprintf('[PASS] Verified TX chip streams and Gold code matrix.\n');
fprintf('Gold normalized synchronous code correlation matrix:\n');
disp(correlationMatrix);
fprintf('SNR convention: equal Eb/N0, real AWGN, sigma^2=SF/(2*10^(EbN0/10)).\n');

for sc = 1:nScenarios
    delays = delayChips(sc,:);
    timelineLength = max(delays)+L;
    rxClean = zeros(1,timelineLength);

    % Add each user's stream at its own integer-chip delay.
    for k = 1:K
        first = delays(k)+1;
        last = delays(k)+L;
        rxClean(first:last) = rxClean(first:last)+userChipStreams(k,:);
    end

    % Common active interval excludes burst start/end transients, so every
    % retained decision window lies inside all users' transmitted bursts.
    commonStart0 = max(delays);          % zero-based chip index
    commonEnd0 = min(delays+L);          % exclusive end index

    % Each user's receiver uses its own known symbol/chip timing.
    validSymbolIndices = cell(1,K);
    Yclean = cell(1,K);
    for k = 1:K
        nAll = 0:Nbits-1;
        starts0 = delays(k)+nAll*SF;
        keep = starts0 >= commonStart0 & (starts0+SF) <= commonEnd0;
        nValid = nAll(keep);
        validSymbolIndices{k} = nValid+1;  % MATLAB data indexing
        Yk = zeros(numel(nValid),SF);
        for ii = 1:numel(nValid)
            first = starts0(keep);
            chipStart = first(ii)+1;
            Yk(ii,:) = rxClean(chipStart:chipStart+SF-1);
        end
        Yclean{k} = Yk;
        validBitsPerUser(k,sc) = numel(nValid);
    end

    fprintf('\n----------------------------------------------------\n');
    fprintf('%s scenario: delays [',scenarioNames{sc});
    fprintf('%d ',delays); fprintf('] chips\n');
    fprintf('Common active chip interval: [%d, %d) (zero-based)\n', ...
        commonStart0,commonEnd0);
    fprintf('Valid bits per user: '); fprintf('%d ',validBitsPerUser(:,sc)); fprintf('\n');

    % Noiseless, known-timing receiver test.
    totalErrors = 0;
    totalBits = 0;
    for k = 1:K
        Zk = despread_cdma_signal_new(Yclean{k},C(k,:));
        [~,bitsHat] = detect_bpsk_symbols(Zk);
        refBits = data(k,validSymbolIndices{k});
        [berK,~,errK] = calculate_cdma_ber(bitsHat,refBits);
        BER_noiseless(k,sc) = berK;
        signedStat = (2*double(refBits)-1).*(2*double(bitsHat)-1).*abs(Zk);
        % Equivalent signed decision value: desired BPSK sign times despreader output.
        decisionMarginNoiseless(k,sc) = min((2*double(refBits)-1).*Zk);
        totalErrors = totalErrors+errK;
        totalBits = totalBits+numel(refBits);
        fprintf(' User %d noiseless: errors=%d/%d, BER=%.12g, min signed statistic=%.6f\n', ...
            k,errK,numel(refBits),berK,decisionMarginNoiseless(k,sc));
    end
    fprintf(' Overall noiseless BER = %.12g (%d/%d errors)\n', ...
        totalErrors/totalBits,totalErrors,totalBits);

    % AWGN tests. Add one noise realization to the received composite
    % timeline, then each receiver extracts windows at its own known timing.
    for si = 1:nSNR
        gammaB = 10^(EbN0dB(si)/10);
        noiseVariance(sc,si) = SF/(2*gammaB);
        noise = sqrt(noiseVariance(sc,si))*randn(size(rxClean));
        rxNoisy = rxClean+noise;

        measuredNoiseVariance = mean(noise.^2);
        measuredEbN0dB(sc,si) = ...
            10*log10(SF/(2*measuredNoiseVariance));

        errorsThisPoint = 0;
        bitsThisPoint = 0;
        for k = 1:K
            nValid = validSymbolIndices{k};
            Yk = zeros(numel(nValid),SF);
            for ii = 1:numel(nValid)
                start0 = delays(k)+(nValid(ii)-1)*SF;
                chipStart = start0+1;
                Yk(ii,:) = rxNoisy(chipStart:chipStart+SF-1);
            end

            Zk = despread_cdma_signal_new(Yk,C(k,:));
            [~,bitsHat] = detect_bpsk_symbols(Zk);
            refBits = data(k,nValid);
            [berK,~,errK] = calculate_cdma_ber(bitsHat,refBits);

            BER_awgn(k,sc,si) = berK;
            bitErrors(k,sc,si) = errK;
            errorsThisPoint = errorsThisPoint+errK;
            bitsThisPoint = bitsThisPoint+numel(refBits);
        end
        BER_overall(sc,si) = errorsThisPoint/bitsThisPoint;
    end

    fprintf('Measured Eb/N0 (dB): '); fprintf('%.2f ',measuredEbN0dB(sc,:)); fprintf('\n');
    fprintf('Overall AWGN BER: '); fprintf('%g ',BER_overall(sc,:)); fprintf('\n');

    timingInfo{sc}.name = scenarioNames{sc};
    timingInfo{sc}.delaysChips = delays;
    timingInfo{sc}.validSymbolIndices = validSymbolIndices;
    timingInfo{sc}.validBitsPerUser = validBitsPerUser(:,sc);
    timingInfo{sc}.commonActiveIntervalZeroBased = [commonStart0 commonEnd0];
end

% Validation gates:
% - synchronous noiseless reference must be error-free.
% - asynchronous noiseless result is measured, not assumed; any errors
%   are meaningful evidence of asynchronous MAI/ISI.
assert(all(BER_noiseless(:,1)==0), ...
    'Synchronous noiseless reference unexpectedly produced bit errors.');

fprintf('\n====================================================\n');
fprintf('STAGE 9 EXECUTION COMPLETE\n');
fprintf('Synchronous noiseless reference: PASS.\n');
fprintf('Asynchronous noiseless BER is reported as measured; do not assume zero.\n');
fprintf('Receiver uses known per-user delays: this is NOT acquisition/tracking.\n');
fprintf('Only integer-chip offsets [0 7 15] were tested.\n');

outFile = fullfile(resultsDir,'Gold_Async_Timing_Output.mat');
save(outFile,'scenarioNames','delayChips','EbN0dB','BER_noiseless', ...
    'BER_awgn','BER_overall','bitErrors','validBitsPerUser', ...
    'decisionMarginNoiseless','noiseVariance','measuredEbN0dB', ...
    'correlationMatrix','timingInfo','SF','Nbits','-v7.3');

% Regenerate the corrected Stage 9 figures from the saved results.
update_gold_async_timing_plots(projectRoot);
fprintf('[SAVED] Results/Gold_Async_Timing_Output.mat\n');
