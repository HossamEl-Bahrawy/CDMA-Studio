clc;
clear;
close all;

phase4Folder = fileparts(mfilename('fullpath'));
resultsFolder = fullfile(phase4Folder, 'Results');
if exist(resultsFolder, 'dir') ~= 7
    mkdir(resultsFolder);
end

addpath(phase4Folder);
setup_hybrid_phase4_paths();

%% Simulation parameters
Kmax = 3;
Nbits = 100000;
EbN0dB = [-5 0 5 8];
loadEbN0dB = 5;
walshValues = [4 8];
goldValues = [7 15 31];
randomSeed = 20261209;

numConfigs = numel(walshValues) * numel(goldValues);
numSNR = numel(EbN0dB);

awgnBER = zeros(numConfigs, numSNR, Kmax);
awgnErrors = zeros(numConfigs, numSNR, Kmax);
measuredEbN0dB = zeros(numConfigs, numSNR);
theoryBER = 0.5 * erfc(sqrt(10.^(EbN0dB/10)));

loadBER = zeros(numConfigs, Kmax);
loadErrors = zeros(numConfigs, Kmax);
maiOnlyBER = zeros(numConfigs, Kmax);
maiOnlyMaxInterference = zeros(numConfigs, Kmax);

configTable = zeros(numConfigs, 3);

fprintf('\n====================================================\n');
fprintf(' PHASE 4: HYBRID AWGN AND MAI PERFORMANCE ANALYSIS\n');
fprintf('====================================================\n');
fprintf('Users = %d | Bits/user = %d | Eb/N0 = ', Kmax, Nbits);
fprintf('%g ', EbN0dB);
fprintf(' dB\n');
fprintf('AWGN variance per real chip: sigma^2 = SF_H/(2*EbN0_linear)\n');

configIndex = 0;

for wi = 1:numel(walshValues)
    for gi = 1:numel(goldValues)
        configIndex = configIndex + 1;

        walshSF = walshValues(wi);
        goldLength = goldValues(gi);
        [codes, codeInfo] = generate_hybrid_walsh_gold_codes(walshSF, goldLength);
        SF = size(codes, 2);

        configTable(configIndex,:) = [walshSF, goldLength, SF];

        fprintf('\n----------------------------------------------------\n');
        fprintf('Configuration H%d: Walsh SF=%d, Gold=%d, Hybrid SF=%d\n', ...
            configIndex, walshSF, goldLength, SF);

        %% Deterministic data shared by all SNR points for this configuration.
        rng(randomSeed, 'twister');
        txBits = randi([0 1], Kmax, Nbits);
        txSymbols = 2*txBits - 1;

        % Composite synchronous signal: Nbits x SF.
        txComposite = txSymbols.' * codes;

        %% Experiment A: AWGN BER for all 3 active users.
        for si = 1:numSNR
            gammaB = 10^(EbN0dB(si)/10);

            % Unit-amplitude BPSK chips: Eb = SF, N0/2 = sigma^2.
            noiseVariance = SF / (2*gammaB);
            noise = sqrt(noiseVariance) * randn(Nbits, SF);
            rx = txComposite + noise;

            % Matched-filter/despread outputs normalized by SF.
            z = (rx * codes.') / SF;
            rxBits = double(z >= 0);

            errors = sum(rxBits ~= txBits.', 1);
            awgnErrors(configIndex,si,:) = reshape(errors,1,1,Kmax);
            awgnBER(configIndex,si,:) = reshape(errors/Nbits,1,1,Kmax);

            % Estimate Eb/N0 from measured chip-noise variance.
            measuredNoiseVariance = mean(noise(:).^2);
            measuredEbN0dB(configIndex,si) = ...
                10*log10(SF/(2*measuredNoiseVariance));

            fprintf('  AWGN Eb/N0=%5.1f dB | BER users: ', EbN0dB(si));
            fprintf('%.6g ', errors/Nbits);
            fprintf('\n');
        end

        %% Experiment B: Active-user load at fixed Eb/N0, with AWGN.
        % First Kactive users transmit; same code family and normalization.
        gammaLoad = 10^(loadEbN0dB/10);
        noiseVarianceLoad = SF/(2*gammaLoad);

        for Kactive = 1:Kmax
            rng(randomSeed + 100*Kactive + configIndex, 'twister');
            bitsLoad = randi([0 1], Kactive, Nbits);
            symbolsLoad = 2*bitsLoad - 1;
            compositeLoad = symbolsLoad.' * codes(1:Kactive,:);

            noiseLoad = sqrt(noiseVarianceLoad) * randn(Nbits, SF);
            receivedLoad = compositeLoad + noiseLoad;

            zLoad = (receivedLoad * codes(1:Kactive,:).') / SF;
            detectedLoad = double(zLoad >= 0);

            errorsLoad = sum(detectedLoad ~= bitsLoad.', 1);
            loadErrors(configIndex,Kactive) = sum(errorsLoad);
            loadBER(configIndex,Kactive) = ...
                sum(errorsLoad)/(Kactive*Nbits);
        end

        fprintf('  AWGN user-load BER at %g dB: ', loadEbN0dB);
        fprintf('K=1: %.6g | K=2: %.6g | K=3: %.6g\n', ...
            loadBER(configIndex,1), loadBER(configIndex,2), ...
            loadBER(configIndex,3));

        %% Experiment C: MAI-only, no AWGN, for K=1,2,3.
        for Kactive = 1:Kmax
            bitsMAI = txBits(1:Kactive,:);
            symbolsMAI = 2*bitsMAI - 1;
            compositeMAI = symbolsMAI.' * codes(1:Kactive,:);

            zMAI = (compositeMAI * codes(1:Kactive,:).') / SF;
            detectedMAI = double(zMAI >= 0);

            maiErrors = sum(detectedMAI ~= bitsMAI.', 1);
            maiOnlyBER(configIndex,Kactive) = ...
                sum(maiErrors)/(Kactive*Nbits);

            % Off-diagonal normalized correlation at zero lag.
            Ractive = (codes(1:Kactive,:) * codes(1:Kactive,:).')/SF;
            offDiag = Ractive - eye(Kactive);
            maiOnlyMaxInterference(configIndex,Kactive) = ...
                max(abs(offDiag(:)));

            assert(maiOnlyBER(configIndex,Kactive) == 0, ...
                'MAI-only BER is non-zero in synchronous setup.');
            assert(maiOnlyMaxInterference(configIndex,Kactive) < 1e-12, ...
                'Zero-lag code orthogonality check failed.');
        end

        fprintf('  MAI-only BER K=1,2,3: ');
        fprintf('%.6g ', maiOnlyBER(configIndex,:));
        fprintf('\n');
        fprintf('  Max zero-lag MAI K=1,2,3: ');
        fprintf('%.6g ', maiOnlyMaxInterference(configIndex,:));
        fprintf('\n');

        %% Save per-configuration raw data/results.
        save(fullfile(resultsFolder, sprintf('Hybrid_Performance_H%d.mat', configIndex)), ...
            'walshSF','goldLength','SF','codes','codeInfo', ...
            'txBits','EbN0dB','Nbits','awgnBER','awgnErrors', ...
            'measuredEbN0dB','theoryBER','loadEbN0dB','loadBER', ...
            'loadErrors','maiOnlyBER','maiOnlyMaxInterference');
    end
end

%% Summary tables
awgnOverallBER = squeeze(mean(awgnBER, 3));

summaryAWGN = [];
for c = 1:numConfigs
    for s = 1:numSNR
        summaryAWGN = [summaryAWGN; configTable(c,:), EbN0dB(s), ...
            awgnOverallBER(c,s), measuredEbN0dB(c,s)]; %#ok<AGROW>
    end
end
summaryAWGNTable = array2table(summaryAWGN, 'VariableNames', ...
    {'WalshSF','GoldLength','HybridSF','EbN0dB', ...
     'MeanUserBER','MeasuredEbN0dB'});

summaryLoad = [configTable, loadBER, maiOnlyBER];
summaryLoadTable = array2table(summaryLoad, 'VariableNames', ...
    {'WalshSF','GoldLength','HybridSF', ...
     'AWGN_K1_BER','AWGN_K2_BER','AWGN_K3_BER', ...
     'MAI_K1_BER','MAI_K2_BER','MAI_K3_BER'});

disp(' ');
disp('AWGN BER SUMMARY (mean of 3 users):');
disp(summaryAWGNTable);
disp('ACTIVE-USER LOAD AND MAI-ONLY SUMMARY:');
disp(summaryLoadTable);

save(fullfile(resultsFolder, 'Hybrid_Phase4_Complete_Results.mat'), ...
    'configTable','EbN0dB','Nbits','awgnBER','awgnErrors', ...
    'measuredEbN0dB','theoryBER','awgnOverallBER', ...
    'loadEbN0dB','loadBER','loadErrors','maiOnlyBER', ...
    'maiOnlyMaxInterference','summaryAWGNTable','summaryLoadTable');

%% Plot 1: AWGN BER curves for six configurations.
fig1 = figure('Color','w');
for c = 1:numConfigs
    ber = awgnOverallBER(c,:);
    plotBER = max(ber, 0.5/Nbits); % plotting floor only for zero-count points
    semilogy(EbN0dB, plotBER, '-o', 'LineWidth', 1.1, ...
        'DisplayName', sprintf('W=%d, G=%d', configTable(c,1), configTable(c,2)));
    hold on;
end
semilogy(EbN0dB, theoryBER, 'k--', 'LineWidth', 1.8, ...
    'DisplayName', 'Coherent BPSK theory');
grid on;
xlabel('E_b/N_0 (dB)');
ylabel('BER');
title('Hybrid Walsh-Gold: AWGN BER (3 active users)');
legend('Location','southwest');
saveas(fig1, fullfile(resultsFolder, 'Hybrid_AWGN_BER.png'));

%% Plot 2: user-load effect at fixed Eb/N0.
% Use a fixed logarithmic range so tiny Monte Carlo fluctuations are not
% visually exaggerated. The numerical BER values remain unchanged.
fig2 = figure('Color','w');
for c = 1:numConfigs
    semilogy(1:Kmax, max(loadBER(c,:),0.5/(Kmax*Nbits)), '-o', ...
        'LineWidth', 1.2, ...
        'DisplayName', sprintf('W=%d, G=%d', configTable(c,1), configTable(c,2)));
    hold on;
end
grid on;
xlim([0.8 3.2]);
ylim([1e-3 1e-2]);
xticks(1:Kmax);
xlabel('Number of active users');
ylabel('BER');
title(sprintf('Hybrid AWGN BER vs Active Users at E_b/N_0=%g dB', loadEbN0dB));
legend('Location','best');
saveas(fig2, fullfile(resultsFolder, 'Hybrid_Active_User_Load_BER.png'));

%% Plot 3: MAI-only BER.
% All measured values are zero, so a normal bar chart appears blank.
% Use an explicit result figure to communicate the measured zero BER.
fig3 = figure('Color','w', 'Position', [100 100 900 480]);
axis off;
text(0.5, 0.82, 'Synchronous MAI-only test (no AWGN)', ...
    'Units','normalized', 'HorizontalAlignment','center', ...
    'FontSize',16, 'FontWeight','bold');
text(0.5, 0.62, ...
    'Measured BER = 0 for every configuration and active-user load', ...
    'Units','normalized', 'HorizontalAlignment','center', 'FontSize',13);
text(0.5, 0.47, sprintf('Configurations: %d | Active-user loads: K = 1, 2, 3', ...
    numConfigs), ...
    'Units','normalized', 'HorizontalAlignment','center', 'FontSize',12);
text(0.5, 0.32, sprintf('Maximum zero-lag normalized cross-correlation = %.3g', ...
    max(maiOnlyMaxInterference(:))), ...
    'Units','normalized', 'HorizontalAlignment','center', 'FontSize',12);
text(0.5, 0.14, ...
    'This zero-MAI result applies to synchronous, zero-relative-delay users only.', ...
    'Units','normalized', 'HorizontalAlignment','center', ...
    'FontSize',11, 'FontAngle','italic');
saveas(fig3, fullfile(resultsFolder, 'Hybrid_MAI_Only_BER.png'));

fprintf('\n====================================================\n');
fprintf('PHASE 4 AWGN AND SYNCHRONOUS MAI SIMULATIONS FINISHED.\n');
fprintf('Check BER trends against coherent BPSK theory.\n');
fprintf('Zero observed errors mean BER below the finite-test resolution, not mathematical zero.\n');
fprintf('MAI-only zero BER applies to synchronous zero-lag orthogonal codes only.\n');
fprintf('Results saved in: %s\n', resultsFolder);
fprintf('====================================================\n');
