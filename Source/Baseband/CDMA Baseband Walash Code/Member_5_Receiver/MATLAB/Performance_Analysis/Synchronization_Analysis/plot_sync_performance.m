function plot_sync_performance(results, resultsDir)
%PLOT_SYNC_PERFORMANCE Generate figures for code and timing sensitivity.

if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

K = results.K;
userNames = arrayfun(@(k) sprintf('User %d', k), ...
    1:K, 'UniformOutput', false);

% Figure 1: correct-code baseline versus deliberate code mismatch.
figure('Name', 'CDMA Code Mismatch BER', 'Color', 'w');
bar([results.codeMismatch.correctCode.berPerUser, ...
     results.codeMismatch.wrongCode.berPerUser]);
grid on;
xlabel('User');
ylabel('BER');
title('BER with Correct and Mismatched Spreading Codes');
set(gca, 'XTick', 1:K);
legend({'Correct code', 'Wrong code'}, 'Location', 'best');
saveas(gcf, fullfile(resultsDir, 'Code_Mismatch_BER.png'));

% Figure 2: overall BER versus receiver chip offset.
figure('Name', 'CDMA Chip Timing Offset BER', 'Color', 'w');
semilogy(results.chipTiming.offsets, ...
    max(results.chipTiming.overallBER, ...
        1/(K*results.Nbits)), '-o', 'LineWidth', 1.5);
grid on;
xlabel('Receiver chip-timing offset (chips)');
ylabel('Overall BER');
title('Overall BER versus Chip-Timing Offset');
xticks(results.chipTiming.offsets);
saveas(gcf, fullfile(resultsDir, 'Chip_Offset_Overall_BER.png'));

% Figure 3: per-user BER versus receiver chip offset.
figure('Name', 'Per-User Chip Timing Offset BER', 'Color', 'w');
semilogy(results.chipTiming.offsets, ...
    max(results.chipTiming.berPerUser, ...
        1/results.Nbits), '-o', 'LineWidth', 1.5);
grid on;
xlabel('Receiver chip-timing offset (chips)');
ylabel('Per-user BER');
title('Per-User BER versus Chip-Timing Offset');
legend(userNames, 'Location', 'best');
xticks(results.chipTiming.offsets);
saveas(gcf, fullfile(resultsDir, 'Chip_Offset_Per_User_BER.png'));

end
