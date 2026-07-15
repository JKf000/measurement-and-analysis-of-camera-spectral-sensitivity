function plot_data_all(Flnm_alldata)
    % plot_spectrum: 绘制每一组数据的光谱曲线
    % 输入:
    % bin_r_Flnm_alldata: 301 x 40 的数据矩阵，每列代表一组数据
    % x: 横坐标数据，通常是400到700的波长
    
    % 创建一个新的 figure
    figure;
    x = 400:700;
    % 绘制每一列的图
    hold on; 
    for col = 1:size(Flnm_alldata, 2)
        plot(x, Flnm_alldata(:, col));
    end
    hold off;

    title('Data for Each Group');
    xlabel('Wavelength (nm)');
    ylabel('Intensity');
    grid on; % 添加网格
end
