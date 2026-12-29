%% C8 - End-to-End validation of 32-symbol separate pilot
% Run from MSequence_CDMA/MATLAB.
% Random independent integer-chip delays, AWGN, pilot acquisition,
% timing alignment, pilot removal, payload despreading and BER.
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end

rng(20261203,'twister');

txFile = fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
if ~isfile(txFile), error('Missing transmitter MAT file: %s',txFile); end
T = load(txFile);
required = {'C','K','Nbits','SF','data'};
for q=1:numel(required)
    if ~isfield(T,required{q}), error('Transmitter MAT missing %s.',required{q}); end
end

C=double(T.C); K=double(T.K); Nbits=double(T.Nbits);
SF=double(T.SF); data=double(T.data);
if K~=3 || ~isequal(size(C),[K SF]) || ~isequal(size(data),[K Nbits])
    error('Unexpected transmitter dimensions or user count.');
end

%% Test configuration
pilotSymbols=32;
pilotChips=pilotSymbols*SF;
SNRdB=[-10 -7 -5 -3 0];
numTrials=20;                  % full 100,000-bit payload in every trial
maxSearchDelay=24;
candidateDelays=0:maxSearchDelay;

% Distinct user pilot patterns: first K rows of Hadamard(32).
H=hadamard(pilotSymbols);
pilotMatrix=double(H(1:K,:));

% Construct fixed [pilot | full payload] frame for each user.
userFrames=zeros(K,(pilotSymbols+Nbits)*SF);
pilotRefs=cell(1,K);
pilotEnergy=zeros(1,K);
for k=1:K
    pilotSpread=pilotMatrix(k,:).' * C(k,:);
    pilotRefs{k}=reshape(pilotSpread.',1,[]);
    pilotEnergy(k)=sum(pilotRefs{k}.^2);

    payloadBPSK=2*data(k,:)-1;
    payloadSpread=payloadBPSK(:)*C(k,:);
    frameMatrix=[pilotSpread; payloadSpread];
    userFrames(k,:)=reshape(frameMatrix.',1,[]);
end

frameLength=size(userFrames,2);
rxLength=frameLength+maxSearchDelay;

acqSuccess=zeros(size(SNRdB));
perUserSuccess=zeros(numel(SNRdB),K);
timingRMSE=zeros(size(SNRdB));
meanAbsTimingError=zeros(size(SNRdB));
totalBitErrors=zeros(size(SNRdB));
totalBits=zeros(size(SNRdB));
payloadBER=zeros(size(SNRdB));
meanSignalPower=zeros(size(SNRdB));

fprintf('\n============================================================\n');
fprintf(' C8 - PILOT 32 END-TO-END AWGN VALIDATION\n');
fprintf('============================================================\n');
fprintf('Pilot: %d symbols (%d chips) | Payload: %d bits/user\n', ...
    pilotSymbols,pilotChips,Nbits);
fprintf('Users: %d | SF: %d | Trials/SNR: %d\n',K,SF,numTrials);
fprintf('Random independent delays: 0:%d chips\n',maxSearchDelay);
fprintf('SNR is composite chip-level SNR over the complete received frame.\n\n');
fprintf('SNR(dB)  All-user P_acq  Timing RMSE  Payload BER  Bit errors/total\n');
fprintf('------------------------------------------------------------------\n');

for si=1:numel(SNRdB)
    snrLinear=10^(SNRdB(si)/10);
    allUserSuccess=0;
    userSuccess=zeros(1,K);
    timingSq=0;
    timingAbs=0;
    bitErrors=0;
    bitCount=0;
    powerSum=0;

    for trial=1:numTrials
        % Independently draw each user's integer-chip delay.
        actualDelays=randi([0 maxSearchDelay],1,K);

        delayedUsers=zeros(K,rxLength);
        for k=1:K
            first=actualDelays(k)+1;
            delayedUsers(k,first:first+frameLength-1)=userFrames(k,:);
        end
        rxClean=sum(delayedUsers,1);

        signalPower=mean(rxClean.^2);
        noiseVariance=signalPower/snrLinear;
        rx=rxClean+sqrt(noiseVariance)*randn(size(rxClean));
        powerSum=powerSum+signalPower;

        %% Pilot acquisition for each user
        estimatedDelays=zeros(1,K);
        for k=1:K
            ref=pilotRefs{k};
            idx=candidateDelays(:)+(1:pilotChips);
            windows=rx(idx);
            metric=abs(windows*ref.')/pilotEnergy(k);
            [~,ix]=max(metric);
            estimatedDelays(k)=candidateDelays(ix);
        end

        timingError=estimatedDelays-actualDelays;
        userSuccess=userSuccess+(timingError==0);
        timingSq=timingSq+sum(timingError.^2);
        timingAbs=timingAbs+sum(abs(timingError));
        if all(timingError==0), allUserSuccess=allUserSuccess+1; end

        %% Payload recovery using ESTIMATED timing, not actual timing
        for k=1:K
            payloadStart=estimatedDelays(k)+pilotChips+1;
            first=payloadStart;
            last=first+Nbits*SF-1;
            if last>numel(rx)
                error('Insufficient samples for user %d payload extraction.',k);
            end

            payloadChips=rx(first:last);
            chipMatrix=reshape(payloadChips,SF,[]).';
            soft=(chipMatrix*C(k,:).')/SF;
            detected=(soft>=0).';
            bitErrors=bitErrors+sum(detected~=data(k,:));
            bitCount=bitCount+Nbits;
        end
    end

    acqSuccess(si)=allUserSuccess/numTrials;
    perUserSuccess(si,:)=userSuccess/numTrials;
    timingRMSE(si)=sqrt(timingSq/(numTrials*K));
    meanAbsTimingError(si)=timingAbs/(numTrials*K);
    totalBitErrors(si)=bitErrors;
    totalBits(si)=bitCount;
    payloadBER(si)=bitErrors/bitCount;
    meanSignalPower(si)=powerSum/numTrials;

    fprintf('%6.1f      %8.4f       %8.4f     %.8g   %d/%d\n', ...
        SNRdB(si),acqSuccess(si),timingRMSE(si),payloadBER(si),bitErrors,bitCount);
end

%% Figures
figure('Name','Pilot32 End-to-End Acquisition Probability','Color','w');
plot(SNRdB,acqSuccess,'o-','LineWidth',1.4);
grid on; ylim([-0.05 1.05]);
xlabel('Composite frame chip SNR (dB)');
ylabel('Exact all-user acquisition probability');
title('32-symbol pilot: end-to-end acquisition probability');

figure('Name','Pilot32 End-to-End Timing RMSE','Color','w');
plot(SNRdB,timingRMSE,'o-','LineWidth',1.4);
grid on;
xlabel('Composite frame chip SNR (dB)');
ylabel('Timing RMSE (chips)');
title('32-symbol pilot: timing estimation RMSE');

figure('Name','Pilot32 End-to-End Payload BER','Color','w');
semilogy(SNRdB,max(payloadBER,1./totalBits),'o-','LineWidth',1.4);
grid on;
xlabel('Composite frame chip SNR (dB)');
ylabel('Payload BER');
title('32-symbol pilot: payload BER after estimated timing');

figure('Name','Per-user Acquisition Probability','Color','w');
hold on;
for k=1:K
    plot(SNRdB,perUserSuccess(:,k),'o-','LineWidth',1.2, ...
        'DisplayName',sprintf('User %d',k));
end
grid on; ylim([-0.05 1.05]);
xlabel('Composite frame chip SNR (dB)');
ylabel('Exact timing acquisition probability');
title('32-symbol pilot: per-user acquisition');
legend('Location','best');

%% Save results
outFile=fullfile(resultsDir,'MSequence_Pilot32_EndToEnd_Output.mat');
if ~exist(fileparts(outFile),'dir'), outFile='MSequence_Pilot32_EndToEnd_Output.mat'; end
save(outFile,'pilotSymbols','pilotChips','SNRdB','numTrials', ...
    'maxSearchDelay','acqSuccess','perUserSuccess','timingRMSE', ...
    'meanAbsTimingError','totalBitErrors','totalBits','payloadBER', ...
    'meanSignalPower','C','SF','K','Nbits');
fprintf('\n[SAVED] %s\n',outFile);
fprintf('End-to-end 32-symbol pilot validation completed.\n');
fprintf(['All payload BER values use all %d bits/user over %d trials ', ...
         '(%d bits per SNR point).\n'],Nbits,numTrials,K*Nbits*numTrials);