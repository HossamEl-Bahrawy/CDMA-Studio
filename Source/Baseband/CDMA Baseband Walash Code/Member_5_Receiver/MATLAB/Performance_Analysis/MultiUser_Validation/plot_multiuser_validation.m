function plot_multiuser_validation(results, resultsDir)
%PLOT_MULTIUSER_VALIDATION Plot simulated and theoretical BER results.

if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

K_values = results.K_values;
SNR_values = results.SNR_values;
numK = numel(K_values);

% Overall simulated BER versus composite chip-level SNR.
figure('Name', 'Overall BER versus SNR for Different K', 'Color', 'w');
hold on;
legendEntries = cell(1, 2*numK);
for i = 1:numK
    floorValue = 1 / (K_values(i) * results.Nbits);
    y = results.overallBER(i, :);
    yPlot = max(y, floorValue);
    semilogy(SNR_values, yPlot, '-o', 'LineWidth', 1.5);
    legendEntries{i} = sprintf('Simulated K=%d', K_values(i));
end
for i = 1:numK
    semilogy(SNR_values, results.theoreticalBER(i, :), '--', ...
        'LineWidth', 1.3);
    legendEntries{numK+i} = sprintf('Theory K=%d', K_values(i));
end
grid on;
xlabel('Composite chip-level SNR (dB)');
ylabel('Overall BER');
title('Overall BER versus SNR for Different Active User Counts');
legend(legendEntries, 'Location', 'southwest');
hold off;
saveas(gcf, fullfile(resultsDir, 'Overall_BER_vs_SNR_Different_K.png'));

% Overall BER versus number of active users at each SNR.
figure('Name', 'BER versus Active Users', 'Color', 'w');
hold on;
for i = 1:numel(SNR_values)
    y = results.overallBER(:, i);
    floorValues = 1 ./ (K_values(:) * results.Nbits);
    semilogy(K_values, max(y, floorValues), '-o', ...
        'LineWidth', 1.4, ...
        'DisplayName', sprintf('SNR = %g dB', SNR_values(i)));
end
grid on;
xlabel('Number of active users (K)');
ylabel('Overall BER');
title('Overall BER versus Number of Active Users');
legend('Location', 'best');
hold off;
saveas(gcf, fullfile(resultsDir, 'Overall_BER_vs_Number_of_Users.png'));

% Per-user BER versus SNR, grouped by active user count.
for ki = 1:numK
    K = K_values(ki);
    figure('Name', sprintf('Per-user BER K=%d', K), 'Color', 'w');
    hold on;
    for user = 1:K
        y = squeeze(results.berPerUser(user, ki, :)).';
        semilogy(SNR_values, max(y, 1/results.Nbits), '-o', ...
            'LineWidth', 1.3, ...
            'DisplayName', sprintf('User %d', user));
    end
    grid on;
    xlabel('Composite chip-level SNR (dB)');
    ylabel('Per-user BER');
    title(sprintf('Per-user BER versus SNR (K=%d)', K));
    legend('Location', 'best');
    hold off;
    saveas(gcf, fullfile(resultsDir, ...
        sprintf('Per_User_BER_vs_SNR_K%d.png', K)));
end

end
