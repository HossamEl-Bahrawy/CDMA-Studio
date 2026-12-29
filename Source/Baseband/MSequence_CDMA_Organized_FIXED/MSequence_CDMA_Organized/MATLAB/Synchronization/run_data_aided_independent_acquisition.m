%% C3 - Independent Data-Aided Timing Acquisition (NO PILOT)
% Run from MSequence_CDMA/MATLAB.
% This is an ideal simulation benchmark: the receiver is given the original
% transmitted data to construct a reference waveform. A practical receiver
% does not know payload bits before decoding them.
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end


txFile = fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
if ~isfile(txFile)
    error('Cannot find transmitter MAT file: %s',txFile);
end
T = load(txFile);

% Variable names verified from the project's transmitter MAT file.
required = {'C','K','Nbits','SF','data'};
for q = 1:numel(required)
    if ~isfield(T,required{q})
        error('Transmitter MAT file is missing variable "%s".',required{q});
    end
end

C = double(T.C);
K = double(T.K);
Nbits = double(T.Nbits);
SF = double(T.SF);
data = double(T.data);

if ~isequal(size(C),[K SF])
    error('C must have dimensions K x SF.');
end
if ~isequal(size(data),[K Nbits])
    error('data must have dimensions K x Nbits.');
end
if any(~ismember(data(:),[0 1]))
    error('data must contain binary values 0 and 1.');
end

%% 1) Construct each user's original data-spread waveform (NO PILOT)
% Project BPSK mapping: 0 -> -1, 1 -> +1.
userWaveforms = zeros(K,Nbits*SF);
for k = 1:K
    bpsk = 2*data(k,:) - 1;              % 1 x Nbits
    spreadMatrix = bpsk(:) * C(k,:);     % Nbits x SF
    userWaveforms(k,:) = reshape(spreadMatrix.',1,[]);
end

%% 2) Apply independent integer-chip delays and form composite signal
actualDelays = [0 7 15];  % test values, chips
if K ~= numel(actualDelays)
    error('This experiment is configured for 3 users; found K=%d.',K);
end

L = Nbits*SF;
rxLength = L + max(actualDelays);
delayedUsers = zeros(K,rxLength);

for k = 1:K
    first = actualDelays(k) + 1;
    delayedUsers(k,first:first+L-1) = userWaveforms(k,:);
end
rx = sum(delayedUsers,1);

%% 3) Data-aided matched-filter search for each user's delay
% For user k, correlate the composite signal against the full known
% transmitted waveform of user k over every candidate integer delay.
% Other users remain present and contribute cross-correlation/MAI.
maxSearchDelay = 24;
candidates = 0:maxSearchDelay;
metrics = zeros(K,numel(candidates));

for k = 1:K
    reference = userWaveforms(k,:);
    referenceEnergy = sum(reference.^2);

    for q = 1:numel(candidates)
        tau = candidates(q);
        first = tau + 1;
        last = first + L - 1;

        if last <= numel(rx)
            receivedWindow = rx(first:last);
            % Absolute normalized matched-filter output.
            metrics(k,q) = abs(sum(receivedWindow .* reference)) / referenceEnergy;
        end
    end
end

estimatedDelays = zeros(1,K);
for k = 1:K
    [~,idx] = max(metrics(k,:));
    estimatedDelays(k) = candidates(idx);
end

%% 4) Print results
timingError = estimatedDelays - actualDelays;
fprintf('\n====================================================\n');
fprintf(' INDEPENDENT DATA-AIDED ACQUISITION - NO PILOT\n');
fprintf('====================================================\n');
fprintf('Users: %d | Bits/user: %d | SF: %d\n',K,Nbits,SF);
fprintf('Reference: original data-spread waveform\n');
fprintf('Pilot symbols: NONE\n');
fprintf('Search range: 0 to %d chips\n\n',maxSearchDelay);
fprintf('User    Actual    Estimated    Error\n');
fprintf('--------------------------------------\n');
for k = 1:K
    fprintf('%-8d%-10d%-13d%+d chips\n', ...
        k,actualDelays(k),estimatedDelays(k),timingError(k));
end

%% 5) Plot acquisition metrics
figure('Name','Data-Aided Independent Acquisition Metrics','Color','w');
for k = 1:K
    subplot(K,1,k);
    plot(candidates,metrics(k,:),'LineWidth',1.3);
    hold on;
    xline(actualDelays(k),'--r','Actual');
    xline(estimatedDelays(k),':k','Estimated');
    grid on;
    xlabel('Candidate delay (chips)');
    ylabel('Normalized metric');
    title(sprintf('User %d: data-aided acquisition metric',k));
end

figure('Name','Data-Aided Actual vs Estimated Delays','Color','w');
bar([actualDelays(:),estimatedDelays(:)]);
grid on;
xlabel('User'); ylabel('Timing delay (chips)');
legend('Actual','Estimated','Location','best');
title('Independent data-aided timing estimates (no pilot)');

%% 6) Save with names compatible with the recovery stage
outFile = fullfile(resultsDir,'MSequence_DataAided_Independent_Acquisition.mat');
if ~exist(fileparts(outFile),'dir')
    outFile = 'MSequence_DataAided_Independent_Acquisition.mat';
end
save(outFile,'rx','delayedUsers','userWaveforms','actualDelays', ...
    'estimatedDelays','timingError','metrics','candidates','C','SF','Nbits','data');
fprintf('\n[SAVED] %s\n',outFile);

if all(estimatedDelays == actualDelays)
    fprintf('[PASS] All independent delays acquired exactly without a pilot.\n');
else
    fprintf('[WARNING] One or more delay estimates are incorrect.\n');
    fprintf('Inspect metric peaks; MAI/cross-correlation may cause ambiguity.\n');
end

fprintf('\nIMPORTANT: This is an ideal data-aided benchmark because the receiver\n');
fprintf('is given the original payload bits. It is not a blind/practical\n');
fprintf('synchronizer. No payload bits were replaced or removed.\n');