clc;
clear;
close all;

phase5Folder = fileparts(mfilename('fullpath'));
resultsFolder = fullfile(phase5Folder, 'Results');
if exist(resultsFolder, 'dir') ~= 7
    mkdir(resultsFolder);
end

setup_phase5_paths();

%% Common simulation settings
K = 3;
Nbits = 100000;
EbN0dB = [-5 0 5 8];
goldLengths = [7 15 31];
walshSF = 4;
seed = 20261209;

nG = numel(goldLengths);
nSNR = numel(EbN0dB);

% System order: 1=Walsh, 2=Gold, 3=Hybrid.
systemNames = {'Walsh','Gold','Hybrid'};
ber = zeros(nG, 3, nSNR);
errors = zeros(nG, 3, nSNR);
sfUsed = zeros(nG, 3);
zeroLagMax = zeros(nG, 3);
maxPeriodicCrossCorr = zeros(nG, 3);
maiOnlyBER = zeros(nG, 3);

% Common information bits for all systems and Gold lengths.
rng(seed, 'twister');
txBits = randi([0 1], K, Nbits);
txSymbols = 2*txBits - 1;

[~, walshCodes] = generate_walsh_codes(walshSF, K);

fprintf('\n====================================================\n');
fprintf(' PHASE 5: WALSH vs GOLD vs HYBRID COMPARISON\n');
fprintf('====================================================\n');
fprintf('Users=%d | Bits/user=%d | Eb/N0=', K, Nbits);
fprintf('%g ', EbN0dB);
fprintf(' dB | Walsh SF=%d\n', walshSF);
fprintf('All systems use unit-amplitude bipolar chips and equal Eb/N0.\n');

for gi = 1:nG
    G = goldLengths(gi);
    m = round(log2(G+1));

    % Generate the same Gold codes used in the Hybrid project.
    [mSeq1, mSeq2, goldInfo] = generate_m_sequences_for_sf(m);
    switch G
        case 7
            shifts = [0 1 3];
        case 15
            shifts = [0 2 6];
        case 31
            shifts = [0 5 12];
    end

    goldCodes = zeros(K,G);
    for u = 1:K
        [~, goldCodes(u,:)] = generate_gold_code(mSeq1,mSeq2,shifts(u));
    end

    [hybridCodes, hybridInfo] = ...
        generate_hybrid_walsh_gold_codes(walshSF,G);

    codeSets = {walshCodes, goldCodes, hybridCodes};
    for sys = 1:3
        C = codeSets{sys};
        SF = size(C,2);
        sfUsed(gi,sys) = SF;

        % Zero-lag normalized Gram matrix.
        R0 = (C*C.')/SF;
        R0off = R0-eye(K);
        zeroLagMax(gi,sys) = max(abs(R0off(:)));

        % Maximum periodic cross-correlation over every cyclic relative
        % shift between distinct users, normalized by spreading length.
        maxCross = 0;
        for u = 1:K
            for v = 1:K
                if u == v
                    continue;
                end
                for tau = 0:SF-1
                    rho = sum(C(u,:) .* circshift(C(v,:),[0 tau]))/SF;
                    maxCross = max(maxCross,abs(rho));
                end
            end
        end
        maxPeriodicCrossCorr(gi,sys) = maxCross;

        % MAI-only BER at synchronous zero relative delay.
        rxNoNoise = txSymbols.' * C;
        zNoNoise = (rxNoNoise*C.')/SF;
        bitsNoNoise = double(zNoNoise >= 0);
        maiOnlyBER(gi,sys) = sum(bitsNoNoise(:) ~= reshape(txBits.', [], 1))/numel(txBits);
        fprintf('\nGold length=%d | System=%s | SF=%d\n',G,systemNames{sys},SF);
        fprintf('  Max zero-lag normalized cross-correlation: %.6f\n',zeroLagMax(gi,sys));
        fprintf('  Max periodic cross-correlation (all cyclic shifts): %.6f\n',maxCross);
        fprintf('  Synchronous MAI-only BER: %.6g\n',maiOnlyBER(gi,sys));

        % AWGN BER. Same payload bits, independent reproducible noise
        % realizations per system/SNR; noise variance set for equal Eb/N0.
        for si = 1:nSNR
            gammaB = 10^(EbN0dB(si)/10);
            noiseVariance = SF/(2*gammaB);

            rng(seed + 10000*gi + 100*sys + si,'twister');
            noise = sqrt(noiseVariance)*randn(Nbits,SF);

            rx = rxNoNoise + noise;
            z = (rx*C.')/SF;
            rxBits = double(z >= 0);

            errMatrix = (rxBits ~= txBits.');
            nErr = sum(errMatrix(:));
            errors(gi,sys,si) = nErr;
            ber(gi,sys,si) = nErr/numel(txBits);
            fprintf('  Eb/N0=%5.1f dB | BER=%.8g\n',EbN0dB(si),ber(gi,sys,si));
        end
    end

    % Gold length 15 is intentionally marked exploratory by the source.
    if G == 15 && ~hybridInfo.goldLength15IsExploratory
        error('Expected Gold length 15 to be marked exploratory.');
    end
    if goldInfo.period ~= G
        error('Gold sequence period metadata mismatch.');
    end
end

%% Tables
rows = [];
for gi = 1:nG
    for sys = 1:3
        rows = [rows; goldLengths(gi), sfUsed(gi,sys), ...
            zeroLagMax(gi,sys), maxPeriodicCrossCorr(gi,sys), ...
            maiOnlyBER(gi,sys)]; %#ok<AGROW>
    end
end
correlationTable = array2table(rows,'VariableNames', ...
    {'GoldLength','SpreadingFactor','MaxZeroLagCrossCorr', ...
     'MaxPeriodicCrossCorr','SynchronousMAIOnlyBER'});
correlationTable.System = repmat(systemNames(:),nG,1);

berRows = [];
for gi = 1:nG
    for sys = 1:3
        for si = 1:nSNR
            berRows = [berRows; goldLengths(gi), sys, sfUsed(gi,sys), ...
                EbN0dB(si), errors(gi,sys,si), ber(gi,sys,si)]; %#ok<AGROW>
        end
    end
end
berTable = array2table(berRows,'VariableNames', ...
    {'GoldLength','SystemIndex','SpreadingFactor','EbN0dB','BitErrors','BER'});
berTable.System = systemNames(berTable.SystemIndex).';

disp(' ');
disp('CORRELATION AND SYNCHRONOUS MAI SUMMARY:');
disp(correlationTable);
disp('BER SUMMARY:');
disp(berTable);

save(fullfile(resultsFolder,'Phase5_Comparison_Results.mat'), ...
    'K','Nbits','EbN0dB','goldLengths','walshSF','systemNames', ...
    'txBits','ber','errors','sfUsed','zeroLagMax', ...
    'maxPeriodicCrossCorr','maiOnlyBER','correlationTable','berTable');

%% Plot BER: one figure per Gold length for clear comparisons.
for gi = 1:nG
    fig = figure('Color','w');
    hold on;
    for sys = 1:3
        y = squeeze(ber(gi,sys,:)).';
        yPlot = max(y,0.5/(K*Nbits)); % display floor only
        semilogy(EbN0dB,yPlot,'-o','LineWidth',1.5, ...
            'DisplayName',systemNames{sys});
    end
    grid on;
    xlabel('E_b/N_0 (dB)');
    ylabel('BER');
    title(sprintf('Walsh vs Gold vs Hybrid (Gold length=%d)',goldLengths(gi)));
    legend('Location','southwest');
    saveas(fig,fullfile(resultsFolder, ...
        sprintf('Phase5_BER_GoldLength_%d.png',goldLengths(gi))));
    close(fig);
end

%% Plot zero-lag and maximum periodic cross-correlation.
fig = figure('Color','w');
bar(zeroLagMax);
grid on;
xticks(1:nG);
xticklabels({'7','15','31'});
xlabel('Gold sequence length');
ylabel('Maximum |normalized cross-correlation|');
title('Zero-lag cross-correlation comparison');
legend(systemNames,'Location','best');
saveas(fig,fullfile(resultsFolder,'Phase5_ZeroLag_Correlation.png'));
close(fig);

fig = figure('Color','w');
bar(maxPeriodicCrossCorr);
grid on;
xticks(1:nG);
xticklabels({'7','15','31'});
xlabel('Gold sequence length');
ylabel('Maximum |periodic cross-correlation|');
title('Maximum cross-correlation over all cyclic relative shifts');
legend(systemNames,'Location','best');
saveas(fig,fullfile(resultsFolder,'Phase5_Periodic_Correlation.png'));
close(fig);

fig = figure('Color','w');
bar(maiOnlyBER);
grid on;
xticks(1:nG);
xticklabels({'7','15','31'});
xlabel('Gold sequence length');
ylabel('Synchronous MAI-only BER');
title('Synchronous MAI-only BER comparison');
legend(systemNames,'Location','best');
saveas(fig,fullfile(resultsFolder,'Phase5_Synchronous_MAI_BER.png'));
close(fig);

fprintf('\n====================================================\n');
fprintf('PHASE 5 SIMULATIONS FINISHED.\n');
fprintf('Compare systems at equal Eb/N0, not equal chip SNR.\n');
fprintf('Gold length 15 is exploratory; do not call it a preferred pair.\n');
fprintf('Periodic correlation is a cyclic-shift diagnostic, not a full\n');
fprintf('continuous-time asynchronous channel simulation.\n');
fprintf('Results saved in: %s\n',resultsFolder);
fprintf('====================================================\n');
