%% C11 - Effect of number of active users on M-sequence CDMA BER
% Run from MSequence_CDMA/MATLAB.
% Exact timing is supplied to isolate multi-user interference (MAI).
% Per-user chip SNR is held constant as K changes.
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end

rng(20261206,'twister');

txFile=fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
if ~isfile(txFile), error('Missing transmitter file: %s',txFile); end
T=load(txFile);
req={'C','K','Nbits','SF','data'};
for q=1:numel(req)
    if ~isfield(T,req{q}), error('Transmitter MAT missing variable %s.',req{q}); end
end
C=double(T.C); Kmax=double(T.K); Nbits=double(T.Nbits);
SF=double(T.SF); data=double(T.data);
if Kmax<3 || size(C,1)<3 || size(data,1)<3
    error('This study expects the existing 3-user transmitter dataset.');
end

activeUsers=[1 2 3];
SNRdB=[-5 0 5 10];
numTrials=20;
userDelays=[0 7 15];
Kcases=numel(activeUsers);
ber=zeros(Kcases,numel(SNRdB));
errors=zeros(Kcases,numel(SNRdB));
totalBits=zeros(Kcases,numel(SNRdB));
perUserBER=nan(Kcases,numel(SNRdB),3);
perUserErrors=zeros(Kcases,numel(SNRdB),3);

payloadChips=Nbits*SF;
fprintf('\n============================================================\n');
fprintf(' C11 - EFFECT OF ACTIVE USER COUNT ON BER\n');
fprintf('============================================================\n');
fprintf('Active user cases: 1, 2, 3 | SF: %d | Bits/user/trial: %d\n',SF,Nbits);
fprintf('SNR points: '); fprintf('%g ',SNRdB); fprintf(' dB\n');
fprintf('Trials/SNR: %d | Delays for users 1..3: ',numTrials);
fprintf('%d ',userDelays); fprintf(' chips\n');
fprintf('SNR convention: per-user chip SNR; noise variance = 1/10^(SNR/10).\n');
fprintf('Receiver uses exact per-user timing.\n\n');

for ki=1:Kcases
    K=activeUsers(ki);
    delays=userDelays(1:K);
    rxLength=payloadChips+max(delays);

    for si=1:numel(SNRdB)
        noiseVar=1/(10^(SNRdB(si)/10));
        errByUser=zeros(1,K);

        for trial=1:numTrials
            delayed=zeros(K,rxLength);

            for u=1:K
                bpsk=2*data(u,:)-1;
                spread=reshape((bpsk(:)*C(u,:)).',1,[]);
                idx=delays(u)+(1:payloadChips);
                delayed(u,idx)=spread;
            end

            composite=sum(delayed,1);
            rx=composite+sqrt(noiseVar)*randn(size(composite));

            for u=1:K
                idx=delays(u)+(1:payloadChips);
                userWindow=rx(idx);
                chipMatrix=reshape(userWindow,SF,[]).';
                soft=(chipMatrix*C(u,:).')/SF;
                detected=(soft>=0).';
                errByUser(u)=errByUser(u)+sum(detected~=data(u,:));
            end
        end

        errors(ki,si)=sum(errByUser);
        totalBits(ki,si)=K*numTrials*Nbits;
        ber(ki,si)=errors(ki,si)/totalBits(ki,si);
        perUserErrors(ki,si,1:K)=errByUser;
        perUserBER(ki,si,1:K)=errByUser/(numTrials*Nbits);

        fprintf('K=%d | SNR=%5.1f dB | Errors=%d/%d | BER=%.8g\n', ...
            K,SNRdB(si),errors(ki,si),totalBits(ki,si),ber(ki,si));
    end
    fprintf('\n');
end

%% BER vs SNR, one curve per active-user count
figure('Name','BER vs Active User Count','Color','w');
hold on;
floorBER=0.5./totalBits;
for ki=1:Kcases
    semilogy(SNRdB,max(ber(ki,:),floorBER(ki,:)),'o-', ...
        'LineWidth',1.4,'DisplayName',sprintf('%d active user(s)',activeUsers(ki)));
end
grid on;
xlabel('Per-user chip SNR (dB)');
ylabel('Aggregate BER');
title('M-sequence CDMA: effect of number of active users');
legend('Location','southwest');

%% Per-user BER for the 3-user case
figure('Name','Three-user individual BER','Color','w');
hold on;
for u=1:3
    y=squeeze(perUserBER(3,:,u));
    semilogy(SNRdB,max(y,0.5/(numTrials*Nbits)),'o-', ...
        'LineWidth',1.3,'DisplayName',sprintf('User %d',u));
end
grid on;
xlabel('Per-user chip SNR (dB)');
ylabel('BER');
title('Three-user M-sequence CDMA: individual user BER');
legend('Location','southwest');

outFile=fullfile(resultsDir,'MSequence_User_Count_Study.mat');
if ~exist(fileparts(outFile),'dir'), outFile='MSequence_User_Count_Study.mat'; end
save(outFile,'activeUsers','SNRdB','numTrials','userDelays','ber','errors', ...
    'totalBits','perUserBER','perUserErrors','noiseVar','SF','Nbits','C');
fprintf('[SAVED] %s\n',outFile);
fprintf('User-count study completed.\n');
fprintf(['Note: exact timing is assumed. This isolates MAI + AWGN; ', ...
    'it is not a timing-acquisition test. Zero-error values remain zero in saved data.\n']);