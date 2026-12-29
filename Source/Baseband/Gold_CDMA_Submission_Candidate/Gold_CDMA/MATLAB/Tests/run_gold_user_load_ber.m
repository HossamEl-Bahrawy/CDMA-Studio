%% RUN_GOLD_USER_LOAD_BER
% Stage 5: compare BER as the number of active synchronous users increases.
% Uses the saved Stage 2 transmitter output and the original team receiver.
% Does NOT regenerate codes, data, or transmitter results.
%
% Fair-comparison definition:
% Each user's BPSK chip amplitude is +/-1, so single-user chip power is 1.
% AWGN variance is fixed by per-user chip SNR:
%   SNR_user_chip_dB = 10*log10(1/noiseVariance)
% The same noise variance is used for K=1,2,3 at each SNR point.
% Thus increasing K changes multi-user interference, not the AWGN variance.
%
% Users 1..K are active. Their saved per-user chip streams are summed.

clc; close all;

scriptDir = fileparts(mfilename('fullpath'));
matlabRoot = fileparts(scriptDir);
projectRoot = fileparts(matlabRoot);
addpath(genpath(matlabRoot));

resultsDir = fullfile(projectRoot,'Results');
txFile = fullfile(resultsDir,'Gold_Transmitter_Output.mat');
if ~exist(txFile,'file')
    error(['Missing saved transmitter result: %s. Restore the supplied Results ' ...
           'folder; do not rerun earlier stages unless the file is genuinely absent.'],txFile);
end

fprintf('\n====================================================\n');
fprintf(' GOLD CDMA STAGE 5: ACTIVE-USER LOAD VS BER\n');
fprintf('====================================================\n');

T = load(txFile,'data','C','userChipStreams','userShifts');
data = T.data;
C = T.C;
userChipStreams = T.userChipStreams;

[Kmax,Nbits] = size(data);
[codeUsers,SF] = size(C);
assert(Kmax == 3 && codeUsers == Kmax, ...
    'This experiment expects the three-user project configuration.');
assert(isequal(size(userChipStreams),[Kmax Nbits*SF]), ...
    'Saved per-user chip stream dimensions are inconsistent.');

activeUsers = [1 2 3];
SNRuserChipdB = [-15 -10 -5 0 5];
nSNR = numel(SNRuserChipdB);
nLoads = numel(activeUsers);

BER_per_user = nan(Kmax,nLoads,nSNR);
BER_overall = zeros(nLoads,nSNR);
bitErrors = zeros(Kmax,nLoads,nSNR);
noiseVariance = zeros(1,nSNR);
measuredNoiseSNRdB = zeros(1,nSNR);
codeCorrelation = (C*C.')/SF;

rng(5205,'twister');  % repeatable experiment

fprintf('[PASS] Loaded saved TX data: %d users, %d bits/user, SF=%d.\n', ...
    Kmax,Nbits,SF);
fprintf('SNR definition: per-user chip SNR = 10*log10(1/noiseVariance).\n');
fprintf('AWGN variance is held fixed across active-user counts at each SNR.\n');
fprintf('Normalized Gold-code correlation matrix:\n');
disp(codeCorrelation);

for ii = 1:nSNR
    % Each individual user's chip has amplitude +/-1 and power 1.
    noiseVariance(ii) = 1 / 10^(SNRuserChipdB(ii)/10);

    for jj = 1:nLoads
        Kactive = activeUsers(jj);

        % Rebuild the composite stream using only the first Kactive users.
        x = sum(userChipStreams(1:Kactive,:),1);
        noise = sqrt(noiseVariance(ii))*randn(size(x));
        y = x + noise;

        % This measurement is the per-user chip SNR based on unit chip power.
        measuredNoiseSNRdB(ii) = ...
            10*log10(1/mean(noise.^2));

        % Preserve symbol-major serialization used by the transmitter.
        Y = reshape(y,SF,Nbits).';

        % Existing Member 5 receiver functions, unchanged.
        despreadSymbols = despread_cdma_signal_new(Y,C(1:Kactive,:));
        [~,detectedBits] = detect_bpsk_symbols(despreadSymbols);
        [berUsers,berAll,errorsUsers] = ...
            calculate_cdma_ber(detectedBits,data(1:Kactive,:));

        BER_per_user(1:Kactive,jj,ii) = berUsers;
        BER_overall(jj,ii) = berAll;
        bitErrors(1:Kactive,jj,ii) = errorsUsers;

        fprintf(['SNR=%6.1f dB | active users=%d | ' ...
            'BER per active user: '],SNRuserChipdB(ii),Kactive);
        fprintf('%g ',berUsers);
        fprintf('| overall=%g\n',berAll);
    end
end

%% Plot overall BER for each active-user load
berFloor = 1/(Kmax*Nbits);
fig = figure('Color','w','Name','Gold CDMA Active User Load BER');
hold on; set(gca,'YScale','log');
for jj = 1:nLoads
    semilogy(SNRuserChipdB,max(BER_overall(jj,:),berFloor),'-o', ...
        'LineWidth',1.5,'MarkerSize',6);
end
grid on;
xlabel('Per-user chip SNR (dB)');
ylabel('Overall BER');
title('Gold CDMA: BER versus number of active users');
legend('1 active user','2 active users','3 active users', ...
    'Location','southwest');
ylim([berFloor 1]);
saveas(fig,fullfile(resultsDir,'Gold_Active_User_Load_BER.png'));

%% Save raw data and definitions
loadInfo.experiment = 'BER versus number of active synchronous users';
loadInfo.activeUserCases = activeUsers;
loadInfo.SNRuserChipdB = SNRuserChipdB;
loadInfo.SNRdefinition = ...
    '10*log10(1/noiseVariance); unit-power individual BPSK chips';
loadInfo.noiseVariance = noiseVariance;
loadInfo.noiseVarianceHeldConstantAcrossLoads = true;
loadInfo.usersActivated = 'Users 1 through K are active in each K-user case';
loadInfo.spreadingFactor = SF;
loadInfo.bitsPerActiveUser = Nbits;
loadInfo.normalizedCodeCorrelation = codeCorrelation;
loadInfo.receiver = ...
    'Existing team despreader, BPSK detector and BER utility, unchanged';
loadInfo.synchronization = 'Perfect synchronous chip alignment';
loadInfo.limitations = ...
    'No timing offsets, acquisition/tracking, fading or pulse shaping.';

outputFile = fullfile(resultsDir,'Gold_Active_User_Load_BER_Output.mat');
save(outputFile,'activeUsers','SNRuserChipdB','BER_per_user','BER_overall', ...
    'bitErrors','noiseVariance','measuredNoiseSNRdB','codeCorrelation', ...
    'loadInfo','-v7.3');

fprintf('\n[SAVED] Results/Gold_Active_User_Load_BER_Output.mat\n');
fprintf('[SAVED] Results/Gold_Active_User_Load_BER.png\n');
fprintf('\nGOLD CDMA STAGE 5 EXPERIMENT EXECUTION COMPLETE.\n');
fprintf('Inspect the BER trend and error counts before declaring Stage 5 PASS.\n');
fprintf('A zero observed BER is limited by the finite number of tested bits.\n');
