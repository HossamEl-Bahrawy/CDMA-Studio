%% C5 - AWGN Impact on Separate-Pilot Independent Synchronization
% Run from MSequence_CDMA/MATLAB.
% Requires output of run_separate_pilot_independent_sync.m
% Real-valued chip-rate AWGN; SNR is defined using average composite
% received-signal power per chip: SNR = mean(rxClean.^2)/noiseVariance.
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end


inFile = fullfile(resultsDir,'MSequence_Separate_Pilot_Output.mat');
if ~isfile(inFile)
    error('Cannot find %s. Run the separate-pilot noiseless experiment first.',inFile);
end
D = load(inFile);

required = {'userFrames','pilotSymbolsMatrix','actualDelays','C','SF', ...
            'Nbits','data','pilotSymbols'};
for q=1:numel(required)
    if ~isfield(D,required{q})
        error('Separate-pilot MAT file is missing variable %s.',required{q});
    end
end

userFrames = D.userFrames;
pilotMatrix = D.pilotSymbolsMatrix;
actualDelays = D.actualDelays(:).';
C = D.C;
SF = D.SF;
Nbits = D.Nbits;
data = D.data;
pilotSymbols = D.pilotSymbols;
K = size(C,1);

frameLength = size(userFrames,2);
rxLength = frameLength + max(actualDelays);
delayedUsers = zeros(K,rxLength);
for k=1:K
    first=actualDelays(k)+1;
    delayedUsers(k,first:first+frameLength-1)=userFrames(k,:);
end
rxClean=sum(delayedUsers,1);

%% Simulation controls
SNRdB = -5:5:20;
numTrials = 20;              % Increase to 50-100 for smoother statistics
maxSearchDelay = 24;
pilotLengthChips = pilotSymbols*SF;
candidates = 0:maxSearchDelay;

signalPower = mean(rxClean.^2);
if signalPower<=0, error('Composite signal power must be positive.'); end

successCount = zeros(size(SNRdB));
timingSquaredError = zeros(size(SNRdB));
totalBitErrors = zeros(size(SNRdB));
totalBits = zeros(size(SNRdB));
meanBER = zeros(size(SNRdB));
meanTimingRMSE = zeros(size(SNRdB));

fprintf('\n============================================================\n');
fprintf(' AWGN PERFORMANCE: SEPARATE-PILOT INDEPENDENT SYNCHRONIZATION\n');
fprintf('============================================================\n');
fprintf('SNR definition: average composite chip power / noise variance\n');
fprintf('Signal power = %.6g | Trials/SNR = %d\n',signalPower,numTrials);
fprintf('SNR(dB)  Acquisition Success  Timing RMSE(chips)  Payload BER\n');
fprintf('------------------------------------------------------------\n');

for si=1:numel(SNRdB)
    snrLinear=10^(SNRdB(si)/10);
    noiseVariance=signalPower/snrLinear;

    snrErrors=0;
    snrBitErrors=0;
    snrBitTotal=0;
    snrTimingSq=0;

    for trial=1:numTrials
        noise=sqrt(noiseVariance)*randn(size(rxClean));
        rx=rxClean+noise;

        metrics=zeros(K,numel(candidates));
        for k=1:K
            pilotRefMatrix=pilotMatrix(k,:).' * C(k,:);
            pilotRef=reshape(pilotRefMatrix.',1,[]);
            refEnergy=sum(pilotRef.^2);

            for q=1:numel(candidates)
                tau=candidates(q);
                first=tau+1;
                last=first+pilotLengthChips-1;
                segment=rx(first:last);
                metrics(k,q)=abs(sum(segment.*pilotRef))/refEnergy;
            end
        end

        estimatedDelays=zeros(1,K);
        for k=1:K
            [~,ix]=max(metrics(k,:));
            estimatedDelays(k)=candidates(ix);
        end

        err=estimatedDelays-actualDelays;
        snrTimingSq=snrTimingSq+sum(err.^2);
        if all(err==0)
            snrErrors=snrErrors+1;
        end

        % Payload detection is attempted using the estimated timing.
        for k=1:K
            payloadStart=estimatedDelays(k)+pilotLengthChips+1;
            for b=1:Nbits
                first=payloadStart+(b-1)*SF;
                last=first+SF-1;
                block=rx(first:last);
                soft=sum(block.*C(k,:))/SF;
                detectedBit=(soft>=0);
                snrBitErrors=snrBitErrors+(detectedBit~=data(k,b));
                snrBitTotal=snrBitTotal+1;
            end
        end
    end

    successCount(si)=snrErrors;
    timingSquaredError(si)=snrTimingSq;
    totalBitErrors(si)=snrBitErrors;
    totalBits(si)=snrBitTotal;
    meanBER(si)=snrBitErrors/snrBitTotal;
    meanTimingRMSE(si)=sqrt(snrTimingSq/(numTrials*K));

    fprintf('%6.1f       %2d/%2d              %10.4f        %.6g\n', ...
        SNRdB(si),snrErrors,numTrials,meanTimingRMSE(si),meanBER(si));
end

acquisitionProbability=successCount/numTrials;

%% Plots
figure('Name','Acquisition Probability vs SNR','Color','w');
plot(SNRdB,acquisitionProbability,'o-','LineWidth',1.4);
grid on; ylim([-0.05 1.05]);
xlabel('Composite chip SNR (dB)');
ylabel('Exact all-user acquisition probability');
title('Independent pilot acquisition probability vs SNR');

figure('Name','Timing RMSE vs SNR','Color','w');
semilogy(SNRdB,max(meanTimingRMSE,eps),'o-','LineWidth',1.4);
grid on;
xlabel('Composite chip SNR (dB)');
ylabel('Timing RMSE (chips)');
title('Independent timing estimation RMSE vs SNR');

figure('Name','Payload BER vs SNR','Color','w');
semilogy(SNRdB,max(meanBER,1/(max(totalBits))), 'o-','LineWidth',1.4);
grid on;
xlabel('Composite chip SNR (dB)');
ylabel('Payload BER');
title('Payload BER after pilot-based timing acquisition');

%% Save data
outFile=fullfile(resultsDir,'MSequence_AWGN_Pilot_Performance.mat');
if ~exist(fileparts(outFile),'dir'), outFile='MSequence_AWGN_Pilot_Performance.mat'; end
save(outFile,'SNRdB','numTrials','signalPower','successCount', ...
    'acquisitionProbability','meanTimingRMSE','totalBitErrors', ...
    'totalBits','meanBER','actualDelays','pilotSymbols','SF','Nbits');
fprintf('\n[SAVED] %s\n',outFile);
fprintf('AWGN performance simulation completed.\n');