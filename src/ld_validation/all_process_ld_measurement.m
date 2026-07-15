clc;
clear;
close all;
tic;

%% 数据版本说明
% 本程序仅完成LD原始测量数据的批量处理与归档，不进行异常点删除。
%
% 由于当前数据目录中包含518 nm组的一个额外补测点位：
% center wavelength ≈ 518.867777817242 nm，
% 因此本程序自动处理后得到的原始LD点位数量为78个。
%
% 历史论文分析版本中，该补测点位未纳入后续分析。
% 因此在后续LD验证程序中，需要删除：
%   ld_nominal_all == 518 且
%   ld_center_wavelengths_all ≈ 518.867777817242 nm
%
% 删除该点后，LD数据由78×1恢复为历史分析使用的77×1。
%
% 注意：
% 本程序不删除该点，也不删除其他异常点。
% 所有筛选、删除和验证评价应在后续程序中完成。

%% LD精细化测量数据处理
% 数据结构：
% data/photo_ld/photo_405/1/
% data/spectrum_ld/spectrum_405/1/
%
% 每个最底层文件夹为一个LD点位；
% 每个点位内部约30次重复测量。
%
% 本程序完成：
% 1. 遍历全部LD波长组
% 2. 读取每个LD点位的重复光谱和RAW图像
% 3. 计算光谱积分、中心波长、RGB响应
% 4. 对每个点位的重复测量直接平均
% 5. 保存分组结果、总结果、兼容旧变量名
% 6. 保存每组检查图像 .fig 和 .png

%% 项目路径
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

addpath(genpath(fullfile(projectRoot, 'functions')));
addpath(genpath(fullfile(projectRoot, 'third_party', 'matlab-readraw')));
addpath(fullfile(projectRoot, 'data', 'calibration'));

%% 数据路径
photoRoot = fullfile(projectRoot, 'data', 'photo_ld');
spectrumRoot = fullfile(projectRoot, 'data', 'spectrum_ld');

%% 结果路径
resultRoot = fullfile(projectRoot, 'results', 'ld_validation');

groupResultFolder = fullfile(resultRoot, 'group_results');
finalResultFolder = fullfile(resultRoot, 'final_result');
figureRoot = fullfile(resultRoot, 'figures');

folderList = {groupResultFolder, finalResultFolder, figureRoot};

for i = 1:numel(folderList)
    if ~exist(folderList{i}, 'dir')
        mkdir(folderList{i});
    end
end

%% LD标称波长组
ld_groups = [405 450 488 505 518 520 630 660];

%% 总结果初始化
ld_nominal_all = [];
ld_point_index_all = [];
ld_center_wavelengths_all = [];

ld_r_response_all = [];
ld_g_response_all = [];
ld_b_response_all = [];

ld_r_camera_all = [];
ld_g_camera_all = [];
ld_b_camera_all = [];

ld_integral_all = [];
ld_repeat_count_all = [];

%% 遍历全部LD波长组
for g = 1:numel(ld_groups)

    nominal_wl = ld_groups(g);

    fprintf('\n==============================\n');
    fprintf('正在处理 LD 标称波长组：%d nm\n', nominal_wl);
    fprintf('==============================\n');

    spectrumMainFolder = fullfile(spectrumRoot, ['spectrum_' num2str(nominal_wl)]);
    imageMainFolder = fullfile(photoRoot, ['photo_' num2str(nominal_wl)]);

    currentFigureFolder = fullfile(figureRoot, num2str(nominal_wl));

    if ~exist(currentFigureFolder, 'dir')
        mkdir(currentFigureFolder);
    end

    if ~exist(spectrumMainFolder, 'dir')
        warning('未找到光谱文件夹：%s，跳过。', spectrumMainFolder);
        continue;
    end

    if ~exist(imageMainFolder, 'dir')
        warning('未找到照片文件夹：%s，跳过。', imageMainFolder);
        continue;
    end

    %% 获取当前波长组下的LD点位文件夹
    subFolders = dir(spectrumMainFolder);
    subFolders = subFolders([subFolders.isdir] & ...
        ~ismember({subFolders.name}, {'.', '..'}));

    subFolderNames = {subFolders.name};
    subFolderNames = sort_nat(subFolderNames);

    numPoints = length(subFolderNames);

    fprintf('发现 %d 个LD点位。\n', numPoints);

    %% 当前组结果初始化
    group_center_wavelengths = NaN(numPoints, 1);

    group_r_response = NaN(numPoints, 1);
    group_g_response = NaN(numPoints, 1);
    group_b_response = NaN(numPoints, 1);

    group_r_camera = NaN(numPoints, 1);
    group_g_camera = NaN(numPoints, 1);
    group_b_camera = NaN(numPoints, 1);

    group_integral = NaN(numPoints, 1);
    group_repeat_count = NaN(numPoints, 1);

    group_all_center_wavelengths = cell(numPoints, 1);
    group_all_integrals = cell(numPoints, 1);

    group_all_r_camera = cell(numPoints, 1);
    group_all_g_camera = cell(numPoints, 1);
    group_all_b_camera = cell(numPoints, 1);

    group_all_r_response = cell(numPoints, 1);
    group_all_g_response = cell(numPoints, 1);
    group_all_b_response = cell(numPoints, 1);

    %% 遍历当前波长组下的每个LD点位
    for p = 1:numPoints

        pointName = subFolderNames{p};

        fprintf('正在处理 %d nm 第 %s 个点位\n', nominal_wl, pointName);

        spectrumFolderPath = fullfile(spectrumMainFolder, pointName);
        imageFolderPath = fullfile(imageMainFolder, pointName);

        %% 光谱处理
        [integrated_spectrum, all_spectrum_data_x, all_spectrum_data] = ...
            process_spectra(spectrumFolderPath);

        integrated_spectrum = integrated_spectrum(:)';

        %% 图像处理
        [mean_r_array, mean_g_array, mean_b_array] = ...
            process_images_partcoordinate(imageFolderPath);

        mean_r_array = mean_r_array(:)';
        mean_g_array = mean_g_array(:)';
        mean_b_array = mean_b_array(:)';

        %% 对齐重复次数
        repeatNum = min([
            length(integrated_spectrum), ...
            length(mean_r_array), ...
            length(mean_g_array), ...
            length(mean_b_array), ...
            length(all_spectrum_data)
        ]);

        if repeatNum == 0
            warning('%d nm 第 %s 个点位无有效重复数据，跳过。', ...
                nominal_wl, pointName);
            continue;
        end

        center_wavelengths = NaN(1, repeatNum);

        for j = 1:repeatNum

            spectrum_x = all_spectrum_data_x{j};
            spectrum_y = all_spectrum_data{j};

            center_wavelengths(j) = center_spr(spectrum_x, spectrum_y);

        end

        %% 重复测量响应：相机响应 / 光谱积分
        r_response_repeat = mean_r_array(1:repeatNum) ./ integrated_spectrum(1:repeatNum);
        g_response_repeat = mean_g_array(1:repeatNum) ./ integrated_spectrum(1:repeatNum);
        b_response_repeat = mean_b_array(1:repeatNum) ./ integrated_spectrum(1:repeatNum);

        %% 点位平均
        group_center_wavelengths(p) = nanmean(center_wavelengths);

        group_r_response(p) = nanmean(r_response_repeat);
        group_g_response(p) = nanmean(g_response_repeat);
        group_b_response(p) = nanmean(b_response_repeat);

        group_r_camera(p) = nanmean(mean_r_array(1:repeatNum));
        group_g_camera(p) = nanmean(mean_g_array(1:repeatNum));
        group_b_camera(p) = nanmean(mean_b_array(1:repeatNum));

        group_integral(p) = nanmean(integrated_spectrum(1:repeatNum));
        group_repeat_count(p) = repeatNum;

        %% 保存当前点位完整重复数据
        group_all_center_wavelengths{p} = center_wavelengths;
        group_all_integrals{p} = integrated_spectrum(1:repeatNum);

        group_all_r_camera{p} = mean_r_array(1:repeatNum);
        group_all_g_camera{p} = mean_g_array(1:repeatNum);
        group_all_b_camera{p} = mean_b_array(1:repeatNum);

        group_all_r_response{p} = r_response_repeat;
        group_all_g_response{p} = g_response_repeat;
        group_all_b_response{p} = b_response_repeat;

    end

    %% 保存当前波长组数据
    save(fullfile(groupResultFolder, ['ld_group_' num2str(nominal_wl) '.mat']), ...
        'nominal_wl', ...
        'subFolderNames', ...
        'group_center_wavelengths', ...
        'group_r_response', ...
        'group_g_response', ...
        'group_b_response', ...
        'group_r_camera', ...
        'group_g_camera', ...
        'group_b_camera', ...
        'group_integral', ...
        'group_repeat_count', ...
        'group_all_center_wavelengths', ...
        'group_all_integrals', ...
        'group_all_r_camera', ...
        'group_all_g_camera', ...
        'group_all_b_camera', ...
        'group_all_r_response', ...
        'group_all_g_response', ...
        'group_all_b_response');

    %% 保存当前波长组图像：归一化响应散点
    fig1 = figure('Visible', 'off');

    scatter(group_center_wavelengths, group_r_response, 35, 'r', 'filled');
    hold on;
    scatter(group_center_wavelengths, group_g_response, 35, 'g', 'filled');
    scatter(group_center_wavelengths, group_b_response, 35, 'b', 'filled');

    grid on;
    xlabel('Center Wavelength (nm)');
    ylabel('Normalized Camera Response');
    title(sprintf('%d nm LD Normalized Response', nominal_wl));
    legend('R', 'G', 'B', 'Location', 'best');

    set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

    savefig(fig1, fullfile(currentFigureFolder, 'response_scatter.fig'));

    exportgraphics(fig1, ...
        fullfile(currentFigureFolder, 'response_scatter.png'), ...
        'Resolution', 300);

    close(fig1);

    %% 保存当前波长组图像：原始相机响应
    fig2 = figure('Visible', 'off');

    scatter(group_center_wavelengths, group_r_camera, 35, 'r', 'filled');
    hold on;
    scatter(group_center_wavelengths, group_g_camera, 35, 'g', 'filled');
    scatter(group_center_wavelengths, group_b_camera, 35, 'b', 'filled');

    grid on;
    xlabel('Center Wavelength (nm)');
    ylabel('Camera Response');
    title(sprintf('%d nm LD Raw Camera Response', nominal_wl));
    legend('R', 'G', 'B', 'Location', 'best');

    set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

    savefig(fig2, fullfile(currentFigureFolder, 'camera_response.fig'));

    exportgraphics(fig2, ...
        fullfile(currentFigureFolder, 'camera_response.png'), ...
        'Resolution', 300);

    close(fig2);

    %% 保存当前波长组图像：光谱积分
    fig3 = figure('Visible', 'off');

    scatter(group_center_wavelengths, group_integral, 35, 'filled');

    grid on;
    xlabel('Center Wavelength (nm)');
    ylabel('Spectrum Integral');
    title(sprintf('%d nm LD Spectrum Integral', nominal_wl));

    set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

    savefig(fig3, fullfile(currentFigureFolder, 'spectrum_integral.fig'));

    exportgraphics(fig3, ...
        fullfile(currentFigureFolder, 'spectrum_integral.png'), ...
        'Resolution', 300);

    close(fig3);

    %% 保存当前波长组图像：重复次数统计
    fig4 = figure('Visible', 'off');

    bar(group_repeat_count);

    grid on;
    xlabel('LD Point Index');
    ylabel('Repeat Count');
    title(sprintf('%d nm LD Repeat Count', nominal_wl));

    set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

    savefig(fig4, fullfile(currentFigureFolder, 'repeat_count.fig'));

    exportgraphics(fig4, ...
        fullfile(currentFigureFolder, 'repeat_count.png'), ...
        'Resolution', 300);

    close(fig4);

    %% 汇总当前组到总结果
    ld_nominal_all = [ld_nominal_all; repmat(nominal_wl, numPoints, 1)];
    ld_point_index_all = [ld_point_index_all; (1:numPoints)'];

    ld_center_wavelengths_all = [ld_center_wavelengths_all; group_center_wavelengths];

    ld_r_response_all = [ld_r_response_all; group_r_response];
    ld_g_response_all = [ld_g_response_all; group_g_response];
    ld_b_response_all = [ld_b_response_all; group_b_response];

    ld_r_camera_all = [ld_r_camera_all; group_r_camera];
    ld_g_camera_all = [ld_g_camera_all; group_g_camera];
    ld_b_camera_all = [ld_b_camera_all; group_b_camera];

    ld_integral_all = [ld_integral_all; group_integral];
    ld_repeat_count_all = [ld_repeat_count_all; group_repeat_count];

end

%% 保存全部LD点位结果
save(fullfile(finalResultFolder, 'ld_measurement_all.mat'), ...
    'ld_groups', ...
    'ld_nominal_all', ...
    'ld_point_index_all', ...
    'ld_center_wavelengths_all', ...
    'ld_r_response_all', ...
    'ld_g_response_all', ...
    'ld_b_response_all', ...
    'ld_r_camera_all', ...
    'ld_g_camera_all', ...
    'ld_b_camera_all', ...
    'ld_integral_all', ...
    'ld_repeat_count_all');

%% 保存兼容旧变量名
x_point = ld_center_wavelengths_all;
r_ponit = ld_r_response_all;
g_ponit = ld_g_response_all;
b_ponit = ld_b_response_all;

save(fullfile(finalResultFolder, 'ld_points_legacy_names.mat'), ...
    'x_point', ...
    'r_ponit', ...
    'g_ponit', ...
    'b_ponit');

%% 保存总图：所有LD点位归一化响应
figAll1 = figure('Visible', 'off');

scatter(ld_center_wavelengths_all, ld_r_response_all, 25, 'r', 'filled');
hold on;
scatter(ld_center_wavelengths_all, ld_g_response_all, 25, 'g', 'filled');
scatter(ld_center_wavelengths_all, ld_b_response_all, 25, 'b', 'filled');

grid on;
xlabel('Center Wavelength (nm)');
ylabel('Normalized Camera Response');
title('All LD Points Normalized Response');
legend('R', 'G', 'B', 'Location', 'best');

set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

savefig(figAll1, fullfile(figureRoot, 'all_ld_response_scatter.fig'));

exportgraphics(figAll1, ...
    fullfile(figureRoot, 'all_ld_response_scatter.png'), ...
    'Resolution', 300);

close(figAll1);

%% 保存总图：所有LD点位重复次数
figAll2 = figure('Visible', 'off');

bar(ld_repeat_count_all);

grid on;
xlabel('LD Point Index');
ylabel('Repeat Count');
title('All LD Points Repeat Count');

set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

savefig(figAll2, fullfile(figureRoot, 'all_ld_repeat_count.fig'));

exportgraphics(figAll2, ...
    fullfile(figureRoot, 'all_ld_repeat_count.png'), ...
    'Resolution', 300);

close(figAll2);

toc;

