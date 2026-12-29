%% C10 - Single-user vs multi-user BER performance
% Run from MSequence_CDMA/MATLAB.
% Fair SNR convention: per-user chip SNR = (single user's chip power)/noise variance.
% The same noise variance is used in single-user and multi-user cases at
% each SNR. Multi-user BER is averaged over all users and all trials.
%
% Exact user timing is supplied to the receiver to isolate the impact of
% MAI + AWGN from synchronization errors.
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end

rng(20261205,'twister');

txFile=fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
if ~isfile(txFile), error('Missing transmitter MAT file: %s',txFile); end
T=load(txFile);
required={'C','K','Nbits','SF','data'};
for q=1:numel(required)
    if ~isfield(T,required{q}), error('Transmitter MAT missing %s.',required{q}); end
end

C=double(T.C); K=double(T.K); Nbits=double(T.Nbits);
SF=double(T.SF); data=double(T.data);
if K~=3 || ~isequal(size(C),[K SF]) || ~isequal(size(data),[K Nbits])
    error('Unexpected transmitter dimensions or user count.');
end

%% Experiment settings
SNRdB=[-5 0 5 10];
numTrials=20;
delays=[0 7 15];
if any(delays<0) || numel(delays)~=K
    error('Delay vector must contain one nonnegative delay per user.');
end
maxDelay=max(delays);
payloadChips=Nbits*SF;
rxLength=payloadChips+maxDelay;

singleErrors=zeros(size(SNRdB));
singleBits=zeros(size(SNRdB));
multiErrors=zeros(size(SNRdB));
multiBits=zeros(size(SNRdB));
multiUserErrors=zeros(numel(SNRdB),K);
singleBER=zeros(size(SNRdB));
multiBER=zeros(size(SNRdB));
multiUserBER=zeros(numel(SNRdB),K);
noiseVariance=zeros(size(SNRdB));

fprintf('\n============================================================\n');
fprintf(' C10 - SINGLE-USER VS MULTI-USER BER PERFORMANCE\n');
fprintf('============================================================\n');
fprintf('Users: %d | Bits/user/trial: %d | SF: %d | Trials: %d\n',K,Nbits,SF,numTrials);
fprintf('Independent chip delays: '); fprintf('%d ',delays); fprintf('\n');
fprintf('SNR convention: per-user chip SNR = 1/noise variance.\n');
fprintf('Same noise variance is used in single-user and multi-user cases.\n');
fprintf('Receiver is given exact timing to isolate MAI + AWGN.\n\n');
fprintf('SNR(dB)  Noise Var    Single-user BER    Multi-user avg BER\n');
fprintf('----------------------------------------------------------\n');

for si=1:numel(SNRdB)
    snrLin=10^(SNRdB(si)/10);
    % Each user's BPSK chip waveform has average chip power 1.
    noiseVariance(si)=1/snrLin;

    for trial=1:numTrials
        % Build each user's independently modulated M-sequence waveform.
        userWaveforms=zeros(K,payloadChips);
        for k=1:K
            bpsk=2*data(k,:)-1;
            spreadMatrix=bpsk(:)*C(k,:);
            userWaveforms(k,:)=reshape(spreadMatrix.',1,[]);
        end

        % Single-user baseline: User 1 only, no MAI.
        singleClean=userWaveforms(1,:);
        singleRx=singleClean+sqrt(noiseVariance(si))*randn(size(singleClean));
        singleChips=reshape(singleRx,SF,[]).';
        singleSoft=(singleChips*C(1,:).')/SF;
        singleDetected=(singleSoft>=0).';
        singleErrors(si)=singleErrors(si)+sum(singleDetected~=data(1,:));
        singleBits(si)=singleBits(si)+Nbits;

        % Multi-user composite with independent integer-chip delays.
        delayedUsers=zeros(K,rxLength);
        for k=1:K
            first=delays(k)+1;
            delayedUsers(k,first:first+payloadChips-1)=userWaveforms(k,:);
        end
        multiClean=sum(delayedUsers,1);
        multiRx=multiClean+sqrt(noiseVariance(si))*randn(size(multiClean));

        % Despread each user using its known exact timing.
        for k=1:K
            first=delays(k)+1;
            last=first+payloadChips-1;
            userWindow=multiRx(first:last);
            chipMatrix=reshape(userWindow,SF,[]).';
            soft=(chipMatrix*C(k,:).')/SF;
            detected=(soft>=0).';
            e=sum(detected~=data(k,:));
            multiUserErrors(si,k)=multiUserErrors(si,k)+e;
            multiErrors(si)=multiErrors(si)+e;
            multiBits(si)=multiBits(si)+Nbits;
        end
    end

    singleBER(si)=singleErrors(si)/singleBits(si);
    multiBER(si)=multiErrors(si)/multiBits(si);
    multiUserBER(si,:)=multiUserErrors(si,:)/(numTrials*Nbits);

    fprintf('%6.1f   %9.5g       %12.8g       %12.8g\n', ...
        SNRdB(si),noiseVariance(si),singleBER(si),multiBER(si));
end

fprintf('\nPer-user multi-user BER:\n');
fprintf('SNR(dB)      User 1          User 2          User 3\n');
for si=1:numel(SNRdB)
    fprintf('%6.1f   %12.8g   %12.8g   %12.8g\n', ...
        SNRdB(si),multiUserBER(si,1),multiUserBER(si,2),multiUserBER(si,3));
end

%% Plot comparison (use BER floor only for display if zero errors)
figure('Name','Single vs Multi-user BER','Color','w');
semilogy(SNRdB,max(singleBER,0.5./singleBits),'o-','LineWidth',1.4, ...
    'DisplayName','Single user (no MAI)');
hold on;
semilogy(SNRdB,max(multiBER,0.5./multiBits),'s-','LineWidth',1.4, ...
    'DisplayName','3 users (MAI + AWGN)');
grid on;
xlabel('Per-user chip SNR (dB)');
ylabel('BER');
title('M-sequence CDMA: single-user vs multi-user performance');
legend('Location','southwest');

figure('Name','Multi-user Per-user BER','Color','w');
hold on;
for k=1:K
    semilogy(SNRdB,max(multiUserBER(:,k),0.5./(numTrials*Nbits)), ...
        'o-','LineWidth',1.2,'DisplayName',sprintf('User %d',k));
end
grid on;
xlabel('Per-user chip SNR (dB)');
ylabel('BER');
title('M-sequence CDMA: BER for each user');
legend('Location','southwest');

%% Save results
outFile=fullfile(resultsDir,'MSequence_Single_vs_Multiuser_BER.mat');
if ~exist(fileparts(outFile),'dir'), outFile='MSequence_Single_vs_Multiuser_BER.mat'; end
save(outFile,'SNRdB','numTrials','delays','singleErrors','singleBits', ...
    'multiErrors','multiBits','multiUserErrors','singleBER','multiBER', ...
    'multiUserBER','noiseVariance','C','SF','K','Nbits');
fprintf('\n[SAVED] %s\n',outFile);
fprintf('BER comparison completed.\n');
fprintf(['Note: zero-error points are plotted at a display floor only; ', ...
         'the saved BER values remain exactly zero.\n']);