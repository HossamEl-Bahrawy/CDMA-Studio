% 1. توليد البيانات باستخدام الدالة السابقة
SF = 8;
K = 3;
[H, C, ortho] = generate_walsh_codes(SF, K);

% 2. إنشـاء الفولدرات أوتوماتيك لو مش موجودة
resultsDir = fullfile('Results', 'Member_1_Walsh_Codes');
if ~exist(resultsDir, 'dir')
    mkdir(resultsDir);
end

%% الشكل الأول (Figure 1): Hadamard Matrix H8 باستخدام imagesc
figure('Name', 'Hadamard Matrix H8', 'Color', 'white');
imagesc(H);
colormap(gray);
colorbar;
title('Hadamard Matrix ($H_8$)', 'Interpreter', 'latex', 'FontSize', 14);
xlabel('Column Index', 'FontSize', 12);
ylabel('Row Index', 'FontSize', 12);
grid on;

% حفظ الصورة في الفولدر المحدد
saveas(gcf, fullfile(resultsDir, 'H8_Matrix_Plot.png'));

%% الشكل الثاني (Figure 3.2): Selected Walsh Codes (ثلاثة Subplots لكل مستخدم)
figure('Name', 'Selected Walsh Codes - Subplots', 'Color', 'white', 'Position', [100, 100, 800, 600]);
for i = 1:K
    subplot(K, 1, i);
    stem(1:SF, C(i, :), 'filled', 'LineWidth', 2, 'MarkerSize', 8);
    axis([0.5, SF + 1.5, -1.5, 1.5]);
    grid on;
    title(['User ', num2str(i), ' Walsh Code'], 'FontSize', 11);
    ylabel('Amplitude', 'FontSize', 10);
    if i == K
        xlabel('Chip Index', 'FontSize', 10);
    end
end
sgtitle('Selected Walsh Codes for K = 3 Users ($SF = 8$)', 'Interpreter', 'latex', 'FontSize', 14);

% حفظ الصورة
saveas(gcf, fullfile(resultsDir, 'Selected_Walsh_Subplots.png'));

%% الشكل الثالث (Figure 3.3): مقارنة الـ Three Codes باستخدام Stem Plot معاً
figure('Name', 'Walsh Codes Comparison', 'Color', 'white');
stem(1:SF, C(1, :), 'filled', 'LineWidth', 2, 'DisplayName', 'User 1');
hold on;
stem(1:SF, C(2, :) + 0.1, 'filled', 'LineWidth', 2, 'DisplayName', 'User 2'); % إزاحة بسيطة للوضوح
stem(1:SF, C(3, :) + 0.2, 'filled', 'LineWidth', 2, 'DisplayName', 'User 3');
hold off;
axis([0.5, SF + 0.5, -1.5, 1.8]);
grid on;
legend('Location', 'northeast');
title('Comparison of 3 Walsh Codes', 'FontSize', 14);
xlabel('Chip Index', 'FontSize', 12);
ylabel('Amplitude', 'FontSize', 12);

% حفظ الصورة
saveas(gcf, fullfile(resultsDir, 'Walsh_Codes_Comparison.png'));

disp('تم توليد ورسم وحفظ جميع الـ Figures بنجاح داخل فولدر Results/Member_1_Walsh_Codes!');