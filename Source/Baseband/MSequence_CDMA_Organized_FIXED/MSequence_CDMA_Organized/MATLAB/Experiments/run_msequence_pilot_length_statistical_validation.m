%% C7 - Statistical Validation of Short Pilot Lengths
% Run from MSequence_CDMA/MATLAB.
% Acquisition-only experiment: the receiver observes the composite pilot
% region, with random independent integer-chip user delays and AWGN.
% Payload is deliberately excluded because this study measures acquisition.
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end

rng(20261202,'twister');  % reproducible Monte Carlo results

txFile = fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
if ~isfile(txFile), error('Missing transmitter MAT file: %s',txFile); end
T = load(txFile);
required = {'C','K','SF'};
for q=1:numel(required)
    if ~isfield(T,required{q}), error('Transmitter MAT missing %s.',required{q}); end
end
C = double(T.C);
K = double(T.K);
SF = double(T.SF);
if K ~= 3, error('This study is configured for 3 users.'); end

%% Study configuration
pilotLengths = [8 16 32 64];
SNRdB = [-10 -7 -5 -3 0];
numTrials = 1000;
maxSearchDelay = 24;
candidateDelays = 0:maxSearchDelay;
delayPool = candidateDelays;
numL = numel(pilotLengths);
numS = numel(SNRdB);

acqProbability = zeros(numL,numS);
timingRMSE = zeros(numL,numS);
userAcqProbability = zeros(numL,numS,K);
meanAbsoluteError = zeros(numL,numS);

fprintf('\n============================================================\n');
fprintf(' PILOT LENGTH STATISTICAL VALIDATION\n');
fprintf('============================================================\n');
fprintf('Pilot lengths: '); fprintf('%d ',pilotLengths); fprintf('symbols\n');
fprintf('SNR (composite pilot-region chip SNR): ');
fprintf('%g ',SNRdB); fprintf(' dB\n');
fprintf('Trials per point: %d\n',numTrials);
fprintf('Each user delay is independently drawn from 0:%d chips.\n',maxSearchDelay);
fprintf('Users: %d | SF: %d\n\n',K,SF);
fprintf('Pilot  SNR(dB)  All-user P_acq  User-average P_acq  Timing RMSE\n');
fprintf('----------------------------------------------------------------\n');

for li = 1:numL
    Lp = pilotLengths(li);
    pilotChips = Lp*SF;

    % User-distinguishable symbol pilots: first K rows of Hadamard(Lp).
    H = hadamard(Lp);
    pilotSymbolsMatrix = double(H(1:K,:));

    % Generate each user's known spread pilot waveform.
    pilotRefs = cell(1,K);
    pilotEnergy = zeros(1,K);
    for k = 1:K
        pilotMatrix = pilotSymbolsMatrix(k,:).' * C(k,:);
        pilotRefs{k} = reshape(pilotMatrix.',1,[]);
        pilotEnergy(k) = sum(pilotRefs{k}.^2);
    end

    observationLength = pilotChips + maxSearchDelay;

    for si = 1:numS
        snrLinear = 10^(SNRdB(si)/10);
        exactAll = 0;
        userCorrect = zeros(1,K);
        squaredError = 0;
        absoluteError = 0;

        for trial = 1:numTrials
            % Independent random chip delays; collisions are allowed.
            actualDelays = randi([0 maxSearchDelay],1,K);

            delayedPilotUsers = zeros(K,observationLength);
            for k = 1:K
                first = actualDelays(k)+1;
                delayedPilotUsers(k,first:first+pilotChips-1) = pilotRefs{k};
            end
            rxClean = sum(delayedPilotUsers,1);

            % Define SNR from the average power of this trial's composite
            % pilot observation before adding noise.
            signalPower = mean(rxClean.^2);
            if signalPower <= 0
                error('Unexpected zero pilot-region signal power.');
            end
            noiseVariance = signalPower/snrLinear;
            rx = rxClean + sqrt(noiseVariance)*randn(size(rxClean));

            estimatedDelays = zeros(1,K);
            for k = 1:K
                % Candidate window matrix: (number of candidates) x pilotChips.
                indices = candidateDelays(:) + (1:pilotChips);
                windows = rx(indices);
                metric = abs(windows * pilotRefs{k}.')/pilotEnergy(k);
                [~,ix] = max(metric);
                estimatedDelays(k) = candidateDelays(ix);
            end

            err = estimatedDelays-actualDelays;
            userCorrect = userCorrect + (err==0);
            squaredError = squaredError + sum(err.^2);
            absoluteError = absoluteError + sum(abs(err));
            if all(err==0)
                exactAll = exactAll+1;
            end
        end

        acqProbability(li,si) = exactAll/numTrials;
        userAcqProbability(li,si,:) = userCorrect/numTrials;
        timingRMSE(li,si) = sqrt(squaredError/(numTrials*K));
        meanAbsoluteError(li,si) = absoluteError/(numTrials*K);

        fprintf('%5d  %7.1f      %8.4f          %8.4f          %8.4f chips\n', ...
            Lp,SNRdB(si),acqProbability(li,si), ...
            mean(userAcqProbability(li,si,:)),timingRMSE(li,si));
    end
end

%% Figures
figure('Name','All-user Acquisition Probability','Color','w');
hold on;
for si = 1:numS
    plot(pilotLengths,acqProbability(:,si),'o-','LineWidth',1.3, ...
        'DisplayName',sprintf('SNR = %g dB',SNRdB(si)));
end
grid on; ylim([-0.05 1.05]);
xlabel('Pilot length (symbols)');
ylabel('All-user exact acquisition probability');
title('Statistical acquisition probability vs pilot length');
legend('Location','best');

figure('Name','Timing RMSE vs Pilot Length','Color','w');
hold on;
for si = 1:numS
    plot(pilotLengths,timingRMSE(:,si),'o-','LineWidth',1.3, ...
        'DisplayName',sprintf('SNR = %g dB',SNRdB(si)));
end
grid on;
xlabel('Pilot length (symbols)');
ylabel('Timing RMSE (chips)');
title('Statistical timing RMSE vs pilot length');
legend('Location','best');

figure('Name','Per-user Acquisition Probability','Color','w');
for k = 1:K
    subplot(K,1,k);
    hold on;
    for si = 1:numS
        plot(pilotLengths,squeeze(userAcqProbability(:,si,k)),'o-', ...
            'LineWidth',1.1,'DisplayName',sprintf('%g dB',SNRdB(si)));
    end
    grid on; ylim([-0.05 1.05]);
    ylabel(sprintf('User %d',k));
    if k==1, title('Per-user exact acquisition probability'); end
    if k==K, xlabel('Pilot length (symbols)'); end
    if k==1, legend('Location','best'); end
end

%% Save all Monte Carlo results
outFile = fullfile(resultsDir,'MSequence_Pilot_Length_Statistical_Validation.mat');
if ~exist(fileparts(outFile),'dir')
    outFile = 'MSequence_Pilot_Length_Statistical_Validation.mat';
end
save(outFile,'pilotLengths','SNRdB','numTrials','maxSearchDelay', ...
    'acqProbability','userAcqProbability','timingRMSE','meanAbsoluteError', ...
    'C','SF','K');
fprintf('\n[SAVED] %s\n',outFile);
fprintf('Statistical pilot-length validation completed.\n');
fprintf(['Note: this is an acquisition-only Monte Carlo study. ', ...
    'It does not calculate payload BER.\n']);