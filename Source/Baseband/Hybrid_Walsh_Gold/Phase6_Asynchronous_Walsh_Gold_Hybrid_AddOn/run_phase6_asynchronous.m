% PHASE 6: ASYNCHRONOUS WALSH vs GOLD vs HYBRID
% Known integer-chip user delays; no timing acquisition/tracking.
clc; clear; close all;
phaseFolder = fileparts(mfilename('fullpath'));
resultsFolder = fullfile(phaseFolder,'Results');
if exist(resultsFolder,'dir') ~= 7, mkdir(resultsFolder); end
addpath(fullfile(phaseFolder,'Dependencies'));
addpath(phaseFolder);

K = 3;
Nbits = 30000;                 % 30k/user: useful Monte-Carlo size without excessive runtime
EbN0dB = 5;
walshSF = 4;
goldLengths = [7 15 31];
delayFractions = [0 0.10 0.25]; % relative to each system's SF
rng(20261209,'twister');
txBits = randi([0 1],K,Nbits); % same payload across every system
txSymbols = 2*txBits - 1;

systemNames = {'Walsh','Gold','Hybrid'};
numRows = numel(goldLengths)*numel(systemNames);
summary = cell(numRows,1);
row = 0;
resultRows = zeros(numRows,8);
gammaB = 10^(EbN0dB/10);

fprintf('\n====================================================\n');
fprintf(' PHASE 6: ASYNCHRONOUS WALSH / GOLD / HYBRID\n');
fprintf('====================================================\n');
fprintf('Users=%d | Bits/user=%d | Eb/N0=%g dB\n',K,Nbits,EbN0dB);
fprintf('Known integer-chip delays; perfect timing knowledge at RX.\n');
fprintf('No timing acquisition or tracking is included.\n');

for gi = 1:numel(goldLengths)
    G = goldLengths(gi);
    [~, goldInfo] = generate_hybrid_walsh_gold_codes(walshSF,G);
    goldCodes = goldInfo.goldCodes;
    walshCodes = goldInfo.walshCodes;
    [hybridCodes,~] = generate_hybrid_walsh_gold_codes(walshSF,G);

    codeSets = {walshCodes(1:K,:), goldCodes(1:K,:), hybridCodes(1:K,:)};

    for si = 1:3
        C = codeSets{si};
        SF = size(C,2);
        delays = round(delayFractions*SF);
        % Ensure distinct delays if rounding creates duplicates.
        for k=2:K
            if delays(k) <= delays(k-1), delays(k)=delays(k-1)+1; end
        end
        maxDelay = max(delays);
        txLength = Nbits*SF;
        rxLength = txLength + maxDelay;
        rxClean = zeros(1,rxLength);

        % Independently time-shift each user's chip stream.
        for k=1:K
            spread = kron(txSymbols(k,:),C(k,:));
            idx = delays(k)+(1:txLength);
            rxClean(idx) = rxClean(idx) + spread;
        end

        % Perfectly synchronized-to-own-user matched filtering.
        rxBitsClean = zeros(K,Nbits);
        for k=1:K
            idx = delays(k)+(1:txLength);
            userFrame = reshape(rxClean(idx),SF,Nbits).';
            z = (userFrame*C(k,:).')/SF;
            rxBitsClean(k,:) = (z >= 0).';
        end
        errorsClean = sum(rxBitsClean ~= txBits,2);
        berClean = errorsClean/Nbits;

        % AWGN over the complete asynchronous capture.
        noiseVariance = SF/(2*gammaB);
        rng(20261209 + 100*G + 10*si,'twister');
        rxNoisy = rxClean + sqrt(noiseVariance)*randn(size(rxClean));
        rxBitsNoisy = zeros(K,Nbits);
        for k=1:K
            idx = delays(k)+(1:txLength);
            userFrame = reshape(rxNoisy(idx),SF,Nbits).';
            z = (userFrame*C(k,:).')/SF;
            rxBitsNoisy(k,:) = (z >= 0).';
        end
        errorsNoisy = sum(rxBitsNoisy ~= txBits,2);
        berNoisy = errorsNoisy/Nbits;

        row=row+1;
        resultRows(row,:) = [G,SF,delays,mean(berClean),mean(berNoisy),sum(errorsNoisy)];
        fprintf('\nG=%d | %s | SF=%d | delays=[%d %d %d]\n', ...
            G,systemNames{si},SF,delays(1),delays(2),delays(3));
        fprintf('  Noiseless async BER/user: '); fprintf('%.6g ',berClean); fprintf('\n');
        fprintf('  AWGN BER/user at %g dB:   ',EbN0dB); fprintf('%.6g ',berNoisy); fprintf('\n');

        save(fullfile(resultsFolder,sprintf('Phase6_G%d_%s.mat',G,systemNames{si})), ...
            'G','SF','C','delays','txBits','rxClean','rxNoisy', ...
            'errorsClean','berClean','errorsNoisy','berNoisy', ...
            'EbN0dB','noiseVariance','Nbits','delayFractions');
    end
end

resultTable = array2table(resultRows,'VariableNames', ...
    {'GoldLength','SF','DelayUser1','DelayUser2','DelayUser3', ...
     'MeanNoiselessBER','MeanAWGNBER','TotalAWGNErrors'});
disp(' ');
disp('PHASE 6 SUMMARY:');
disp(resultTable);
save(fullfile(resultsFolder,'Phase6_Asynchronous_Summary.mat'), ...
    'resultTable','resultRows','EbN0dB','Nbits','txBits','delayFractions');

% Plot: asynchronous BER with AWGN.
fig=figure('Color','w');
for gi=1:numel(goldLengths)
    ix=(gi-1)*3+(1:3);
    semilogy(1:3,max(resultRows(ix,7),0.5/(K*Nbits)),'-o','LineWidth',1.4, ...
        'DisplayName',sprintf('G=%d',goldLengths(gi)));
    hold on;
end
grid on; xlim([0.8 3.2]); xticks(1:3);
set(gca,'XTickLabel',systemNames);
ylabel('Mean BER across users'); xlabel('System');
title(sprintf('Asynchronous BER at E_b/N_0=%g dB',EbN0dB));
legend('Location','best');
saveas(fig,fullfile(resultsFolder,'Phase6_Asynchronous_AWGN_BER.png'));

% Plot: noiseless asynchronous MAI impact.
fig=figure('Color','w');
bar(resultRows(:,6));
grid on; xticks(1:numRows);
labels=cell(numRows,1);
for gi=1:numel(goldLengths)
    for si=1:3
        labels{(gi-1)*3+si}=sprintf('G%d-%s',goldLengths(gi),systemNames{si});
    end
end
set(gca,'XTickLabel',labels);
xtickangle(35);
ylabel('Mean noiseless BER');
title('Asynchronous MAI-only BER (known user delays)');
saveas(fig,fullfile(resultsFolder,'Phase6_Asynchronous_MAI_BER.png'));

fprintf('\n====================================================\n');
fprintf('PHASE 6 SIMULATION FINISHED.\n');
fprintf('Interpretation: receiver knows the integer-chip delay of each user.\n');
fprintf('This tests asynchronous MAI, not acquisition/tracking.\n');
fprintf('Results saved in: %s\n',resultsFolder);
fprintf('====================================================\n');
