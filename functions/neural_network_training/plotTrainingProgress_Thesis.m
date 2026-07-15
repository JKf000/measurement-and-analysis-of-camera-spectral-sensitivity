function plotTrainingProgress_Thesis(trainHistory)

iters = trainHistory.iter;
lossX = trainHistory.lossX;
lossY = trainHistory.lossY;
lossZ = trainHistory.lossZ;

%% ===== 绘图 =====
figure('Color','w','Position',[100 100 1000 700]);
hold on;

plot(iters, lossX, 'r-', 'LineWidth',1.5);
plot(iters, lossY, 'g-', 'LineWidth',1.5);
plot(iters, lossZ, 'b-', 'LineWidth',1.5);

%% ===== 坐标轴格式（完全按你给的风格）=====
set(gca,'FontName','Times New Roman', ...
        'FontSize',20, ...
        'LineWidth',1.2);

xlabel('Iteration', ...
    'FontSize',22, ...
    'FontName','Times New Roman');

ylabel('Loss', ...
    'FontSize',22, ...
    'FontName','Times New Roman');

title('Training Loss Curves of X, Y and Z Channels', ...
      'FontSize',18, ...
      'FontName','Times New Roman');

legend({'X channel','Y channel','Z channel'}, ...
       'Location','northeast', ...
       'FontSize',16, ...
       'FontName','Times New Roman');

grid on;
box on;

%% ===== 对数坐标（推荐）=====
set(gca,'YScale','log');
ylim([1e-6 1e-1]);

hold off;

end