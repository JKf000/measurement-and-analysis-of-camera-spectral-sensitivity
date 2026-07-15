function [alpha_all, lightsource_interp, wl] = calc_alpha_2(lightsource, step)
    % calc_alpha_fromSPD 计算八个通道在输入光源下的系数
    %
    % 输入:
    %   lightsource : 光源光谱矩阵 (301 × N)，波长范围 400:700
    %   step        : 输出插值间隔 (nm)，例如 5 或 10
    %
    % 输出:
    %   alpha_all           : 八通道系数 (8 × N)
    %   lightsource_interp  : 插值后的光源光谱 (length(400:step:700) × N)
    %   wl                  : 插值波长向量

    %% ===== 读取并预处理通道数据 =====
    data = readmatrix('7341.xlsx');
    method = 'linear';

    % 八个通道原始数据
    F_raw = {
        data(:,1:2), data(:,4:5), data(:,7:8), data(:,10:11), ...
        data(:,13:14), data(:,16:17), data(:,19:20), data(:,22:23)
    };

    % 每个通道的插值范围
    ranges = {
        400:439, 412:471, 442:509, 474:549, ...
        513:585, 552:620, 588:670, 626:700
    };

    % 统一波长网格
    wl_grid = (400:700)';  
    num_channels = numel(F_raw);
    R = zeros(length(wl_grid), num_channels);

    % 插值并填充
    for i = 1:num_channels
        Fi = F_raw{i};
        Fi_wl = ranges{i};
        Fi_inten = interp1(Fi(:,1), Fi(:,2), Fi_wl, method, 0);
        Fi_2 = [Fi_wl', Fi_inten'];

        inten_full = zeros(length(wl_grid),1);
        [~, idx] = ismember(Fi_2(:,1), wl_grid);
        inten_full(idx) = Fi_2(:,2);
        R(:,i) = inten_full;
    end

    %% ===== NNLS求解 =====
    num_light = size(lightsource, 2);
    alpha_all = zeros(num_channels, num_light);

    for j = 1:num_light
        S = lightsource(:, j);          % 当前光源光谱 (301×1)
        alpha = lsqnonneg(R, S);        % NNLS 求解 (8×1)
        alpha_all(:, j) = alpha;
    end

    %% ===== 光源插值 =====
    wl = (400:step:700)';   % 输出波长向量
    lightsource_interp = zeros(length(wl), num_light);
    for j = 1:num_light
        lightsource_interp(:, j) = interp1(wl_grid, lightsource(:, j), wl, 'linear', 0);
    end
end
