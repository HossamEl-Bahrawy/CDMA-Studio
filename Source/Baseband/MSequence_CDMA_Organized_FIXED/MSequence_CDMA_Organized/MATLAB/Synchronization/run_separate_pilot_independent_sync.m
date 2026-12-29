%% C4 - Separate Pilot-Based Independent Synchronization
% Pilot is PREPENDED to the full payload. No payload bits are replaced.
% Run from MSequence_CDMA/MATLAB.
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end


txFile = fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
if ~isfile(txFile), error('Cannot find %s',txFile); end
T = load(txFile);

required = {'C','K','Nbits','SF','data'};
for q=1:numel(required)
    if ~isfield(T,required{q}), error('Transmitter MAT missing %s.',required{q}); end
end
C=double(T.C); K=double(T.K); Nbits=double(T.Nbits);
SF=double(T.SF); data=double(T.data);

if K~=3, error('This experiment is configured for 3 users.'); end
if ~isequal(size(C),[K SF]) || ~isequal(size(data),[K Nbits])
    error('Unexpected dimensions in transmitter MAT file.');
end

%% 1) Configure pilot and independent delays
pilotSymbols = 256;
actualDelays = [0 7 15];      % integer chip delays
maxSearchDelay = 24;
pilotLengthChips = pilotSymbols*SF;

%% 2) Generate user-distinguishable known pilot symbol sequences
% First 3 rows of a 256x256 Hadamard matrix. Values are +/-1.
% Symbol-level orthogonality helps distinguish users' pilot patterns.
H = hadamard(pilotSymbols);
pilotSymbolsMatrix = double(H(1:K,:));

%% 3) Build Pilot + FULL Original Payload waveform for each user
% Pilot waveform: pilot symbol * user's M-sequence spreading code.
% Payload waveform: original data BPSK * user's M-sequence spreading code.
userFrames = zeros(K,(pilotSymbols+Nbits)*SF);

for k=1:K
    pilotSpread = pilotSymbolsMatrix(k,:).' * C(k,:); % pilotSymbols x SF
    payloadBPSK = 2*data(k,:) - 1;                    % 0 -> -1, 1 -> +1
    payloadSpread = payloadBPSK(:) * C(k,:);          % Nbits x SF

    frameMatrix = [pilotSpread; payloadSpread];
    userFrames(k,:) = reshape(frameMatrix.',1,[]);
end

%% 4) Apply independent user delays and sum
frameLength = size(userFrames,2);
rxLength = frameLength + max(actualDelays);
delayedUsers = zeros(K,rxLength);
for k=1:K
    first = actualDelays(k)+1;
    delayedUsers(k,first:first+frameLength-1) = userFrames(k,:);
end
rx = sum(delayedUsers,1);

%% 5) Independent pilot acquisition using full known pilot waveform
candidates = 0:maxSearchDelay;
metrics = zeros(K,numel(candidates));

for k=1:K
    pilotRefMatrix = pilotSymbolsMatrix(k,:).' * C(k,:);
    pilotRef = reshape(pilotRefMatrix.',1,[]);
    refEnergy = sum(pilotRef.^2);

    for q=1:numel(candidates)
        tau=candidates(q);
        first=tau+1;
        last=first+pilotLengthChips-1;
        if last<=numel(rx)
            segment=rx(first:last);
            metrics(k,q)=abs(sum(segment.*pilotRef))/refEnergy;
        end
    end
end

estimatedDelays=zeros(1,K);
for k=1:K
    [~,ix]=max(metrics(k,:));
    estimatedDelays(k)=candidates(ix);
end

%% 6) Recover payload using estimated timing, skipping pilot interval
soft=zeros(K,Nbits);
detected=zeros(K,Nbits);
nerr=zeros(1,K);
ber=zeros(1,K);

for k=1:K
    payloadStart=estimatedDelays(k)+pilotLengthChips+1;
    for b=1:Nbits
        first=payloadStart+(b-1)*SF;
        last=first+SF-1;
        if last>numel(rx)
            error('Insufficient received samples for user %d bit %d.',k,b);
        end
        block=rx(first:last);
        soft(k,b)=sum(block.*C(k,:))/SF;
        detected(k,b)=soft(k,b)>=0;
    end
    nerr(k)=sum(detected(k,:)~=data(k,:));
    ber(k)=nerr(k)/Nbits;
end

%% 7) Report results
timingError=estimatedDelays-actualDelays;
fprintf('\n====================================================\n');
fprintf(' SEPARATE PILOT + FULL PAYLOAD: INDEPENDENT SYNC\n');
fprintf('====================================================\n');
fprintf('Users: %d | SF: %d | Pilot symbols/user: %d\n',K,SF,pilotSymbols);
fprintf('Payload bits/user: %d (all original bits retained)\n',Nbits);
fprintf('Pilot chips/user: %d\n',pilotLengthChips);
fprintf('Actual delays:    '); fprintf('%d ',actualDelays); fprintf('\n');
fprintf('Estimated delays: '); fprintf('%d ',estimatedDelays); fprintf('\n\n');
for k=1:K
    fprintf('User %d: timing error = %+d chips | bit errors = %d | BER = %.8g\n', ...
        k,timingError(k),nerr(k),ber(k));
end
overallErrors=sum(nerr);
overallBER=overallErrors/(K*Nbits);
fprintf('Overall errors = %d/%d | Overall BER = %.8g\n', ...
    overallErrors,K*Nbits);

%% 8) Plots
figure('Name','Separate Pilot Acquisition Metrics','Color','w');
for k=1:K
    subplot(K,1,k);
    plot(candidates,metrics(k,:),'LineWidth',1.3); hold on;
    xline(actualDelays(k),'--r','Actual');
    xline(estimatedDelays(k),':k','Estimated');
    grid on; xlabel('Candidate delay (chips)'); ylabel('Metric');
    title(sprintf('User %d separate-pilot acquisition',k));
end

figure('Name','Separate Pilot Actual vs Estimated Delays','Color','w');
bar([actualDelays(:),estimatedDelays(:)]);
grid on; xlabel('User'); ylabel('Delay (chips)');
legend('Actual','Estimated','Location','best');

figure('Name','Separate Pilot Payload BER','Color','w');
bar(1:K,ber); grid on; xlabel('User'); ylabel('Payload BER');
title('BER after separate-pilot timing acquisition');

%% 9) Save results
outFile=fullfile(resultsDir,'MSequence_Separate_Pilot_Output.mat');
if ~exist(fileparts(outFile),'dir'), outFile='MSequence_Separate_Pilot_Output.mat'; end
save(outFile,'rx','delayedUsers','userFrames','pilotSymbolsMatrix', ...
    'pilotSymbols','pilotLengthChips','actualDelays','estimatedDelays', ...
    'timingError','metrics','candidates','soft','detected','nerr','ber', ...
    'overallErrors','overallBER','C','SF','Nbits','data');
fprintf('\n[SAVED] %s\n',outFile);

if all(estimatedDelays==actualDelays) && overallErrors==0
    fprintf('[PASS] Exact independent timing and zero payload BER.\n');
elseif all(estimatedDelays==actualDelays)
    fprintf('[PASS] Timing acquisition exact; payload has residual errors.\n');
else
    fprintf('[WARNING] Timing acquisition error detected; inspect metrics.\n');
end

fprintf('\nEngineering note: the pilot is a separate prefix. The full original\n');
fprintf('payload follows it unchanged. Receiver detects timing from pilot,\n');
fprintf('then skips pilot chips and despreads the payload.\n');