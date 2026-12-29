%% RUN_GOLD_STAGE11_PILOT_LENGTH_COMPARISON
% Stage 11: compare pilot lengths for independent Gold-CDMA timing acquisition.
%
% Compares 32, 64, 128 and 256 pilot symbols/user using the same:
%   - three SF=31 Gold users and code assignments,
%   - actual integer-chip delays [0 7 15],
%   - search range 0:24 chips,
%   - real AWGN variance for equal Eb/N0,
%   - Monte-Carlo trial count and acquisition method.
%
% This stage measures acquisition probability, timing RMSE and pilot overhead.
% It does not implement timing tracking or payload BER.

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
    error('Stage 11 expects the established 3-user, SF=31 Gold system.');
end
if ~isequal(C,G.C)
    error('Gold code matrix mismatch between transmitter and code validation files.');
end

pilotLengths = [32 64 128 256];  % symbols per user
EbN0dB = [-15 -10 -5 0 5];
actualDelays = [0 7 15];
maxDelay = 24;
Ntrials = 50;  % independent noisy pilot trials per length and Eb/N0
nL = numel(pilotLengths);
nS = numel(EbN0dB);

successPerUser = zeros(K,nL,nS);
successAllUsers = zeros(nL,nS);
rmsePerUser = zeros(K,nL,nS);
rmseMeanUsers = zeros(nL,nS);
meanBestMetric = zeros(K,nL,nS);
pilotOverhead = 100*pilotLengths./(pilotLengths+Nbits);
pilotToPayloadRatio = pilotLengths/Nbits;

rng(110011,'twister');

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 11: PILOT LENGTH COMPARISON\n');
fprintf('====================================================\n');
fprintf('[PASS] Loaded saved payload: %d users x %d bits, SF=%d.\n',K,Nbits,SF);
fprintf('Pilot lengths (symbols/user): '); fprintf('%d ',pilotLengths); fprintf('\n');
fprintf('Actual delays: '); fprintf('%d ',actualDelays); fprintf(' chips\n');
fprintf('Search range: 0:%d chips\n',maxDelay);
fprintf('Trials per pilot length/SNR: %d\n',Ntrials);
fprintf('SNR convention: equal Eb/N0; real AWGN variance = SF/(2*10^(Eb/N0/10)).\n');
fprintf('Pilot overhead = Npilot/(Npilot + Npayload) for one pilot prefix per payload frame.\n');

% Noiseless correctness test for every candidate pilot length.
[~,pilotBPSKMax] = generate_user_data(K,max(pilotLengths),7654321);
[~,pilotStreamsMax,~] = spread_gold_symbols(pilotBPSKMax,C);

fprintf('\nNoiseless acquisition checks:\n');
for li = 1:nL
    Lpilot = pilotLengths(li);
    Lchips = Lpilot*SF;
    pilotStreams = pilotStreamsMax(:,1:Lchips);
    rxClean = build_async_composite(pilotStreams,actualDelays);
    rxClean = [rxClean zeros(1,maxDelay)];
    est = acquire_gold_timing_pilot(rxClean,pilotStreams,maxDelay);
    fprintf('  Pilot %3d symbols: estimates = ',Lpilot);
    fprintf('%d ',est); fprintf('\n');
    assert(isequal(est,actualDelays), ...
        'Noiseless acquisition failed for pilot length %d.',Lpilot);
end
fprintf('[PASS] All noiseless pilot-length checks recovered [0 7 15].\n');

for li = 1:nL
    Lpilot = pilotLengths(li);
    Lchips = Lpilot*SF;

    fprintf('\n----------------------------------------------------\n');
    fprintf('Pilot length = %d symbols/user (%d chips/user)\n',Lpilot,Lchips);
    fprintf('Pilot overhead = %.6f %% of pilot-plus-payload symbols\n',pilotOverhead(li));

    for si = 1:nS
        sigma2 = SF/(2*10^(EbN0dB(si)/10));
        delayErrors = zeros(K,Ntrials);
        bestSum = zeros(K,1);

        for tr = 1:Ntrials
            % Nested prefixes make pilot waveforms comparable across lengths.
            [~,pilotBPSK] = generate_user_data(K,max(pilotLengths), ...
                900000 + tr);
            [~,pilotStreamsMax,~] = spread_gold_symbols(pilotBPSK,C);
            pilotStreams = pilotStreamsMax(:,1:Lchips);

            rxClean = build_async_composite(pilotStreams,actualDelays);
            rxClean = [rxClean zeros(1,maxDelay)];
            rxNoisy = rxClean + sqrt(sigma2)*randn(size(rxClean));

            [est,bestScores] = acquire_gold_timing_pilot( ...
                rxNoisy,pilotStreams,maxDelay);

            delayErrors(:,tr) = est(:)-actualDelays(:);
            bestSum = bestSum + bestScores(:)/Ntrials;
        end

        successPerUser(:,li,si) = mean(delayErrors==0,2);
        successAllUsers(li,si) = mean(all(delayErrors==0,1));
        rmsePerUser(:,li,si) = sqrt(mean(delayErrors.^2,2));
        rmseMeanUsers(li,si) = mean(rmsePerUser(:,li,si));
        meanBestMetric(:,li,si) = bestSum;

        fprintf('Eb/N0=%6.1f dB | all-users success=%.3f | mean-user RMSE=%.4f chips | per-user success=', ...
            EbN0dB(si),successAllUsers(li,si),rmseMeanUsers(li,si));
        fprintf(' %.3f',successPerUser(:,li,si)); fprintf('\n');
    end
end

% Save measurements and definitions.
stage11Info.pilotLengthsSymbols = pilotLengths;
stage11Info.pilotLengthsChips = pilotLengths*SF;
stage11Info.actualDelaysChips = actualDelays;
stage11Info.maxSearchDelayChips = maxDelay;
stage11Info.trialsPerLengthPerSNR = Ntrials;
stage11Info.EbN0dB = EbN0dB;
stage11Info.noiseVarianceFormula = 'sigma^2 = SF/(2*10^(EbN0_dB/10))';
stage11Info.pilotOverheadPercent = pilotOverhead;
stage11Info.pilotToPayloadRatio = pilotToPayloadRatio;
stage11Info.overheadDefinition = '100*Npilot/(Npilot+Npayload), one pilot prefix per payload frame';
stage11Info.channel = 'Unit gain, integer-chip user delays, real AWGN';
stage11Info.limitations = 'No fractional-chip timing, multipath, fading, carrier offset, payload BER, or timing tracking.';

save(fullfile(resultsDir,'Gold_Pilot_Length_Comparison_Output.mat'), ...
    'pilotLengths','EbN0dB','actualDelays','maxDelay','Ntrials', ...
    'successPerUser','successAllUsers','rmsePerUser','rmseMeanUsers', ...
    'meanBestMetric','pilotOverhead','pilotToPayloadRatio', ...
    'stage11Info','SF','Nbits','-v7.3');

% Plot 1: probability all users are acquired correctly.
f1 = figure('Color','w','Name','Gold Pilot Length Acquisition Success');
plot(EbN0dB,successAllUsers.','-o','LineWidth',1.6,'MarkerSize',6);
grid on; ylim([-0.05 1.05]);
xlabel('E_b/N_0 (dB)');
ylabel('All-users acquisition success probability');
title('Gold CDMA acquisition success versus pilot length');
legend(arrayfun(@(L)sprintf('%d pilot symbols',L),pilotLengths, ...
    'UniformOutput',false),'Location','southeast');
saveas(f1,fullfile(resultsDir,'Gold_Pilot_Length_Acquisition_Success.png'));

% Plot 2: mean timing RMSE across users.
f2 = figure('Color','w','Name','Gold Pilot Length Timing RMSE');
plot(EbN0dB,rmseMeanUsers.','-o','LineWidth',1.6,'MarkerSize',6);
grid on;
xlabel('E_b/N_0 (dB)');
ylabel('Mean timing RMSE across users (chips)');
title('Gold CDMA timing estimation error versus pilot length');
legend(arrayfun(@(L)sprintf('%d pilot symbols',L),pilotLengths, ...
    'UniformOutput',false),'Location','northeast');
saveas(f2,fullfile(resultsDir,'Gold_Pilot_Length_RMSE.png'));

% Plot 3: pilot overhead for the established 100,000-bit payload.
f3 = figure('Color','w','Name','Gold Pilot Overhead');
bar(pilotLengths,pilotOverhead);
grid on;
xlabel('Pilot length (symbols/user)');
ylabel('Pilot overhead (%)');
title('Pilot overhead for one pilot prefix per 100,000-bit payload');
saveas(f3,fullfile(resultsDir,'Gold_Pilot_Length_Overhead.png'));

fprintf('\n====================================================\n');
fprintf('STAGE 11 EXECUTION COMPLETE - REVIEW RESULTS BEFORE PASS\n');
fprintf('Noiseless acquisition passed for all tested pilot lengths.\n');
fprintf('Compare acquisition success, RMSE and overhead before selecting a pilot length.\n');
fprintf('No payload BER or timing tracking is tested in this stage.\n');
fprintf('[SAVED] Results/Gold_Pilot_Length_Comparison_Output.mat\n');
fprintf('[SAVED] Results/Gold_Pilot_Length_Acquisition_Success.png\n');
fprintf('[SAVED] Results/Gold_Pilot_Length_RMSE.png\n');
fprintf('[SAVED] Results/Gold_Pilot_Length_Overhead.png\n');

%% Local helper: superpose independently delayed user chip streams.
function composite = build_async_composite(userStreams,delays)
[K,L] = size(userStreams);
composite = zeros(1,max(delays)+L);
for u = 1:K
    idx = delays(u)+(1:L);
    composite(idx) = composite(idx)+userStreams(u,:);
end
end
