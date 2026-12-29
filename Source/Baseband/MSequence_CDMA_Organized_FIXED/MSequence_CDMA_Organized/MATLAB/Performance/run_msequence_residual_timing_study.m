%% C12 - BER versus residual chip-timing error
% Run from MSequence_CDMA/MATLAB.
% All users have known actual delays, but the receiver has a residual
% timing-estimation error. This study quantifies sensitivity to that error.
clear; clc; close all;

% Resolve project folders independently of MATLAB's current directory.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
resultsDir = fullfile(projectRoot,'Results');
addpath(genpath(fullfile(projectRoot,'MATLAB')));
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end

rng(20261207,'twister');

txFile = fullfile(resultsDir,'MSequence_Transmitter_Output.mat');
if ~isfile(txFile)
    error('Missing transmitter output: %s', txFile);
end
T = load(txFile);
required = {'C','K','Nbits','SF','data'};
for q = 1:numel(required)
    if ~isfield(T,required{q})
        error('Transmitter MAT missing variable "%s".', required{q});
    end
end

C = double(T.C);
K = double(T.K);
Nbits = double(T.Nbits);
SF = double(T.SF);
data = double(T.data);

if K ~= 3 || size(C,1) < K || size(data,1) < K
    error('This C12 script expects the established 3-user M-sequence dataset.');
end

actualDelays = [0 7 15];          % chips
residualErrors = -3:3;            % estimated delay - actual delay
SNRdB = [-5 0 5];                 % per-user chip SNR
numTrials = 10;                   % full payload in every trial

payloadChips = Nbits * SF;
pad = max(abs(residualErrors)) + 2;
frameLength = pad + max(actualDelays) + payloadChips + pad;

ber = zeros(numel(SNRdB), numel(residualErrors));
bitErrors = zeros(size(ber));
totalBits = K * Nbits * numTrials;
perUserBER = zeros(numel(SNRdB), numel(residualErrors), K);

fprintf('\n============================================================\n');
fprintf(' C12 - BER VS RESIDUAL TIMING ERROR\n');
fprintf('============================================================\n');
fprintf('Users: %d | SF: %d | Bits/user/trial: %d | Trials: %d\n', ...
    K, SF, Nbits, numTrials);
fprintf('Actual delays: '); fprintf('%d ', actualDelays); fprintf('chips\n');
fprintf('Residual error = estimated delay - actual delay\n');
fprintf('Residual errors: '); fprintf('%d ', residualErrors); fprintf('chips\n');
fprintf('SNR points (per-user chip SNR): '); fprintf('%g ', SNRdB); fprintf('dB\n');
fprintf('All users are assigned the same residual timing error in each test.\n');
fprintf('Receiver knows the codes and uses estimated timing, not actual timing.\n\n');

for si = 1:numel(SNRdB)
    noiseVar = 1 / (10^(SNRdB(si)/10));

    for ei = 1:numel(residualErrors)
        delta = residualErrors(ei);
        userErrors = zeros(1,K);

        for trial = 1:numTrials
            txComposite = zeros(1, frameLength);

            % Build independently delayed user waveforms.
            for u = 1:K
                bpsk = 2*data(u,:) - 1;
                spread = reshape((bpsk(:) * C(u,:)).', 1, []);
                firstChip = pad + actualDelays(u) + 1;
                txComposite(firstChip:firstChip+payloadChips-1) = ...
                    txComposite(firstChip:firstChip+payloadChips-1) + spread;
            end

            rx = txComposite + sqrt(noiseVar)*randn(size(txComposite));

            % Receiver uses estimated delay = actual delay + delta.
            for u = 1:K
                estimatedDelay = actualDelays(u) + delta;
                firstChip = pad + estimatedDelay + 1;
                window = rx(firstChip:firstChip+payloadChips-1);

                chipMatrix = reshape(window, SF, []).';
                soft = (chipMatrix * C(u,:).') / SF;
                detectedBits = (soft >= 0).';

                userErrors(u) = userErrors(u) + ...
                    sum(detectedBits ~= data(u,:));
            end
        end

        bitErrors(si,ei) = sum(userErrors);
        ber(si,ei) = bitErrors(si,ei) / totalBits;
        perUserBER(si,ei,:) = userErrors / (numTrials*Nbits);

        fprintf('SNR=%5.1f dB | residual=%+d chips | BER=%.8g | errors=%d/%d\n', ...
            SNRdB(si), delta, ber(si,ei), bitErrors(si,ei), totalBits);
    end
    fprintf('\n');
end

%% Plot aggregate BER
figure('Name','BER vs Residual Timing Error','Color','w');
hold on;
plotFloor = 0.5/totalBits;
for si = 1:numel(SNRdB)
    semilogy(residualErrors, max(ber(si,:),plotFloor), 'o-', ...
        'LineWidth',1.4, ...
        'DisplayName',sprintf('SNR = %g dB',SNRdB(si)));
end
grid on;
xlabel('Residual timing error (chips)');
ylabel('Aggregate BER');
title('M-sequence CDMA: BER sensitivity to residual timing error');
legend('Location','best');

%% Plot individual users at the middle SNR point
midIndex = find(SNRdB==0,1);
if isempty(midIndex), midIndex = ceil(numel(SNRdB)/2); end
figure('Name','Per-user BER vs Residual Timing Error','Color','w');
hold on;
for u = 1:K
    y = squeeze(perUserBER(midIndex,:,u));
    semilogy(residualErrors,max(y,plotFloor),'o-', ...
        'LineWidth',1.3,'DisplayName',sprintf('User %d',u));
end
grid on;
xlabel('Residual timing error (chips)');
ylabel('BER');
title(sprintf('Per-user BER vs residual timing error at %g dB',SNRdB(midIndex)));
legend('Location','best');

outFile = fullfile(resultsDir,'MSequence_Residual_Timing_Study.mat');
if ~exist(fileparts(outFile),'dir')
    outFile = 'MSequence_Residual_Timing_Study.mat';
end
save(outFile,'actualDelays','residualErrors','SNRdB','numTrials', ...
    'ber','bitErrors','totalBits','perUserBER','SF','Nbits','C');
fprintf('[SAVED] %s\n',outFile);
fprintf('C12 residual-timing study completed.\n');
fprintf(['Interpretation: residual timing error is deliberately imposed ', ...
    'at the receiver. This is a chip-synchronous discrete-time model; ', ...
    'fractional-chip timing and timing tracking are not included.\n']);