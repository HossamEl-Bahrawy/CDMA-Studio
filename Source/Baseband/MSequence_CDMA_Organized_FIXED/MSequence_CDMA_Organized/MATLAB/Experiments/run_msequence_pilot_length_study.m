%% C6 - Pilot Length vs Independent Acquisition Performance
% Run from MSequence_CDMA/MATLAB.
% Compares pilot lengths while keeping payload, codes, delays and SNR
% definition unchanged. Uses independent integer-chip delays.
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end


txFile = fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
if ~isfile(txFile)
    error('Missing transmitter MAT file: %s',txFile);
end
T = load(txFile);
required = {'C','K','Nbits','SF','data'};
for q=1:numel(required)
    if ~isfield(T,required{q}), error('Transmitter MAT missing %s.',required{q}); end
end

C = double(T.C);
K = double(T.K);
Nbits = double(T.Nbits);
SF = double(T.SF);
data = double(T.data);

if K ~= 3
    error('This experiment expects 3 users.');
end

%% Experimental settings
pilotLengths = [16 32 64 128 256];  % Hadamard-compatible lengths
SNRdB = [-5 0 5 10];                % Composite chip-level SNR
numTrials = 100;                    % Monte Carlo trials per point
actualDelays = [0 7 15];            % Independent integer-chip delays
maxSearchDelay = 24;
candidates = 0:maxSearchDelay;
numBerBits = Nbits;                 % Evaluate full payload BER on first trial

numLengths = numel(pilotLengths);
numSNR = numel(SNRdB);

acqSuccess = zeros(numLengths,numSNR);
timingRMSE = zeros(numLengths,numSNR);
berFirstTrial = nan(numLengths,numSNR);
signalPowerByLength = zeros(1,numLengths);

fprintf('\n============================================================\n');
fprintf(' PILOT LENGTH VS INDEPENDENT SYNCHRONIZATION PERFORMANCE\n');
fprintf('============================================================\n');
fprintf('Pilot lengths: '); fprintf('%d ',pilotLengths); fprintf('symbols\n');
fprintf('SNR points (composite chip-level): '); fprintf('%g ',SNRdB); fprintf('dB\n');
fprintf('Monte Carlo trials per point: %d\n',numTrials);
fprintf('Delays: '); fprintf('%d ',actualDelays); fprintf('chips\n\n');

for li = 1:numLengths
    Lp = pilotLengths(li);

    % Distinct known pilot symbol patterns: first K rows of Hadamard matrix.
    H = hadamard(Lp);
    pilotMatrix = double(H(1:K,:));

    % Construct each user's [pilot prefix | complete original payload].
    userFrames = zeros(K,(Lp+Nbits)*SF);
    for k = 1:K
        pilotSpread = pilotMatrix(k,:).' * C(k,:);
        payloadBPSK = 2*data(k,:) - 1;
        payloadSpread = payloadBPSK(:) * C(k,:);
        frameMatrix = [pilotSpread; payloadSpread];
        userFrames(k,:) = reshape(frameMatrix.',1,[]);
    end

    frameLength = size(userFrames,2);
    rxLength = frameLength + max(actualDelays);
    delayedUsers = zeros(K,rxLength);
    for k = 1:K
        first = actualDelays(k)+1;
        delayedUsers(k,first:first+frameLength-1) = userFrames(k,:);
    end
    rxClean = sum(delayedUsers,1);
    signalPower = mean(rxClean.^2);
    signalPowerByLength(li) = signalPower;
    pilotChips = Lp*SF;

    % Prepare per-user pilot references and energies.
    pilotRefs = cell(1,K);
    pilotEnergy = zeros(1,K);
    for k = 1:K
        pm = pilotMatrix(k,:).' * C(k,:);
        pilotRefs{k} = reshape(pm.',1,[]);
        pilotEnergy(k) = sum(pilotRefs{k}.^2);
    end

    for si = 1:numSNR
        noiseVariance = signalPower / 10^(SNRdB(si)/10);
        timingSqSum = 0;
        exactAllUsers = 0;

        for trial = 1:numTrials
            rx = rxClean + sqrt(noiseVariance)*randn(size(rxClean));

            metrics = zeros(K,numel(candidates));
            for k = 1:K
                ref = pilotRefs{k};
                for qi = 1:numel(candidates)
                    tau = candidates(qi);
                    first = tau+1;
                    last = first+pilotChips-1;
                    metrics(k,qi) = abs(sum(rx(first:last).*ref))/pilotEnergy(k);
                end
            end

            estimated = zeros(1,K);
            for k = 1:K
                [~,ix] = max(metrics(k,:));
                estimated(k) = candidates(ix);
            end

            e = estimated-actualDelays;
            timingSqSum = timingSqSum + sum(e.^2);
            if all(e==0)
                exactAllUsers = exactAllUsers+1;
            end

            % Full-payload BER is evaluated on the first Monte Carlo trial
            % for each length/SNR point to keep runtime practical.
            if trial == 1
                bitErrors = 0;
                totalBits = K*numBerBits;
                for k = 1:K
                    payloadStart = estimated(k)+pilotChips+1;
                    % Extract all payload chips, reshape into one row per bit.
                    idx = payloadStart:(payloadStart+numBerBits*SF-1);
                    chipMatrix = reshape(rx(idx),SF,[]).';
                    soft = (chipMatrix*C(k,:).')/SF;
                    detected = (soft>=0).';
                    bitErrors = bitErrors + sum(detected ~= data(k,:));
                end
                berFirstTrial(li,si) = bitErrors/totalBits;
            end
        end

        acqSuccess(li,si) = exactAllUsers/numTrials;
        timingRMSE(li,si) = sqrt(timingSqSum/(numTrials*K));

        fprintf('Pilot=%3d | SNR=%5.1f dB | P_acq=%.3f | RMSE=%.4f chips | BER(first trial)=%.6g\n', ...
            Lp,SNRdB(si),acqSuccess(li,si),timingRMSE(li,si),berFirstTrial(li,si));
    end
end

%% Plots
figure('Name','Acquisition Probability vs Pilot Length','Color','w');
hold on;
for si=1:numSNR
    plot(pilotLengths,acqSuccess(:,si),'o-','LineWidth',1.3, ...
        'DisplayName',sprintf('SNR = %g dB',SNRdB(si)));
end
grid on; ylim([-0.05 1.05]);
xlabel('Pilot length (symbols)');
ylabel('Exact all-user acquisition probability');
title('Pilot length impact on acquisition probability');
legend('Location','best');

figure('Name','Timing RMSE vs Pilot Length','Color','w');
hold on;
for si=1:numSNR
    plot(pilotLengths,max(timingRMSE(:,si),eps),'o-','LineWidth',1.3, ...
        'DisplayName',sprintf('SNR = %g dB',SNRdB(si)));
end
grid on;
xlabel('Pilot length (symbols)');
ylabel('Timing RMSE (chips)');
title('Pilot length impact on timing accuracy');
legend('Location','best');

figure('Name','Payload BER vs Pilot Length','Color','w');
hold on;
for si=1:numSNR
    semilogy(pilotLengths,max(berFirstTrial(:,si),1/(K*Nbits)),'o-', ...
        'LineWidth',1.3,'DisplayName',sprintf('SNR = %g dB',SNRdB(si)));
end
grid on;
xlabel('Pilot length (symbols)');
ylabel('Payload BER (first trial)');
title('Payload BER after pilot-based acquisition');
legend('Location','best');

%% Save
outFile = fullfile(resultsDir,'MSequence_Pilot_Length_Study.mat');
if ~exist(fileparts(outFile),'dir'), outFile='MSequence_Pilot_Length_Study.mat'; end
save(outFile,'pilotLengths','SNRdB','numTrials','actualDelays', ...
    'acqSuccess','timingRMSE','berFirstTrial','signalPowerByLength', ...
    'SF','Nbits','maxSearchDelay');
fprintf('\n[SAVED] %s\n',outFile);
fprintf('Pilot-length study completed.\n');
fprintf(['Note: acquisition probability and timing RMSE use %d trials per point; ', ...
         'BER uses the first trial only at each point.\n'],numTrials);