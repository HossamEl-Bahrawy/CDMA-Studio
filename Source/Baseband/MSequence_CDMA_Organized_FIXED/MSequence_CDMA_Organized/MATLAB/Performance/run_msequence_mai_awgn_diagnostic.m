%% C9 - Separate MAI and AWGN diagnosis
% Run from MSequence_CDMA/MATLAB.
% Four controlled cases:
% 1) One user, no AWGN
% 2) Three users, no AWGN (MAI only)
% 3) One user, AWGN only
% 4) Three users, AWGN + MAI
%
% Independent integer-chip delays are used for the 3-user cases.
% Each receiver knows its own timing exactly in this diagnostic so that
% timing-acquisition errors do not contaminate the MAI/AWGN comparison.
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end

rng(20261204,'twister');

txFile = fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
if ~isfile(txFile), error('Missing transmitter MAT file: %s',txFile); end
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

if K ~= 3 || ~isequal(size(C),[K SF]) || ~isequal(size(data),[K Nbits])
    error('Unexpected transmitter dimensions or user count.');
end

%% Configuration
testSNRdB = 0;                   % same nominal chip-level SNR in AWGN cases
snrLinear = 10^(testSNRdB/10);
actualDelays = [0 7 15];         % independent user delays, in chips
numCases = 4;
caseNames = { ...
    '1 user, no AWGN', ...
    '3 users, MAI only', ...
    '1 user, AWGN only', ...
    '3 users, MAI + AWGN'};

% Build each user's complete spread waveform.
userWaveforms = zeros(K,Nbits*SF);
for k=1:K
    bpsk = 2*data(k,:)-1;
    spreadMatrix = bpsk(:)*C(k,:);
    userWaveforms(k,:) = reshape(spreadMatrix.',1,[]);
end

maxDelay = max(actualDelays);
rxLength = Nbits*SF + maxDelay;
delayedUsers = zeros(K,rxLength);
for k=1:K
    first = actualDelays(k)+1;
    delayedUsers(k,first:first+Nbits*SF-1) = userWaveforms(k,:);
end
composite3 = sum(delayedUsers,1);

% Results arrays
errors = zeros(numCases,K);
ber = zeros(numCases,K);
validUsers = zeros(numCases,K);
signalPowers = zeros(numCases,1);
noiseVariances = zeros(numCases,1);

fprintf('\n============================================================\n');
fprintf(' C9 - MAI AND AWGN DIAGNOSTIC\n');
fprintf('============================================================\n');
fprintf('Users: %d | Bits/user: %d | SF: %d\n',K,Nbits,SF);
fprintf('Independent delays: '); fprintf('%d ',actualDelays); fprintf('chips\n');
fprintf('AWGN cases use nominal composite chip SNR = %.1f dB.\n',testSNRdB);
fprintf('Receiver uses known exact timing in this diagnostic.\n\n');

%% Case 1: User 1 alone, noiseless
rx = userWaveforms(1,:);
signalPowers(1) = mean(rx.^2);
for k=1:1
    [errors(1,k),ber(1,k)] = decode_user(rx,0,k, ...
        userWaveforms,C,Nbits,SF,data);
    validUsers(1,k)=1;
end

%% Case 2: Three asynchronous users, no noise (MAI only)
rx = composite3;
signalPowers(2) = mean(rx.^2);
for k=1:K
    [errors(2,k),ber(2,k)] = decode_user(rx,actualDelays(k),k, ...
        userWaveforms,C,Nbits,SF,data);
    validUsers(2,k)=1;
end

%% Case 3: User 1 alone with AWGN
clean = userWaveforms(1,:);
signalPowers(3) = mean(clean.^2);
noiseVariances(3) = signalPowers(3)/snrLinear;
rx = clean + sqrt(noiseVariances(3))*randn(size(clean));
[errors(3,1),ber(3,1)] = decode_user(rx,0,1, ...
    userWaveforms,C,Nbits,SF,data);
validUsers(3,1)=1;

%% Case 4: Three asynchronous users with AWGN
clean = composite3;
signalPowers(4) = mean(clean.^2);
noiseVariances(4) = signalPowers(4)/snrLinear;
rx = clean + sqrt(noiseVariances(4))*randn(size(clean));
for k=1:K
    [errors(4,k),ber(4,k)] = decode_user(rx,actualDelays(k),k, ...
        userWaveforms,C,Nbits,SF,data);
    validUsers(4,k)=1;
end

%% Print results
fprintf('Case                         User 1 BER    User 2 BER    User 3 BER\n');
fprintf('-------------------------------------------------------------------\n');
for c=1:numCases
    vals = nan(1,K);
    for k=1:K
        if validUsers(c,k), vals(k)=ber(c,k); end
    end
    fprintf('%-28s %11.8g %13.8g %13.8g\n', ...
        caseNames{c},vals(1),vals(2),vals(3));
end

fprintf('\nDetailed bit errors:\n');
for c=1:numCases
    fprintf('%s\n',caseNames{c});
    for k=1:K
        if validUsers(c,k)
            fprintf('  User %d: %d/%d errors, BER = %.8g\n', ...
                k,errors(c,k),Nbits,ber(c,k));
        end
    end
end

fprintf('\nNoise variance:\n');
fprintf('  Case 3 (single-user AWGN): %.8g\n',noiseVariances(3));
fprintf('  Case 4 (3-user AWGN):      %.8g\n',noiseVariances(4));

%% Plot BER by case
figure('Name','MAI vs AWGN Diagnostic','Color','w');
bar(ber.','grouped');
set(gca,'YScale','log');
grid on;
xlabel('User');
ylabel('BER (log scale)');
title(sprintf('MAI and AWGN diagnosis at %.1f dB chip SNR',testSNRdB));
legend(caseNames,'Location','best');
xticklabels({'User 1','User 2','User 3'});

%% Save
outFile = fullfile(resultsDir,'MSequence_MAI_AWGN_Diagnostic.mat');
if ~exist(fileparts(outFile),'dir')
    outFile = 'MSequence_MAI_AWGN_Diagnostic.mat';
end
save(outFile,'caseNames','testSNRdB','actualDelays','errors','ber', ...
    'validUsers','signalPowers','noiseVariances','C','SF','K','Nbits');
fprintf('\n[SAVED] %s\n',outFile);
fprintf('Diagnostic completed.\n');

%% Local function
function [nErr,thisBER] = decode_user(rx,delay,k,userWaveforms,C,Nbits,SF,data)
    first = delay + 1;
    last = first + Nbits*SF - 1;
    if last > numel(rx)
        error('Not enough received chips to decode User %d.',k);
    end
    desiredWindow = rx(first:last);
    chipMatrix = reshape(desiredWindow,SF,[]).';
    soft = (chipMatrix*C(k,:).')/SF;
    detected = (soft >= 0).';
    nErr = sum(detected ~= data(k,:));
    thisBER = nErr/Nbits;
end