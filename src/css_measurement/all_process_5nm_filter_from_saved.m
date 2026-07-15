clc;
clear;
close all;
tic;
%% 依赖函数
%
% raw_processing/
%   process_5nm_photo_single_cycle.m
%
% spectrum_processing/
%   center_spr.m
%
% statistics/
%   find_ave.m
%   find_std.m
%   filter_values.m
%
% css_postprocessing/
%   Strictly_filterFiles.m
%   process_spectral_data.m
%   plot_data_all.m
%
%% 5nm后处理说明
% 本程序从已保存的5nm中间结果中读取数据，不重新处理RAW图像。
%
% 输入：
% results/css_measurement_5nm/
% ├─ camera_response/r_data
% ├─ camera_response/g_data
% ├─ camera_response/b_data
% ├─ spectrum_integral
% └─ center_wavelengths
%
% 处理：
% 1. 读取19轮相机响应、光谱积分、中心波长
% 2. 按中心波长归并到400-700 nm整数波长
% 3. 对每个波长点进行±2.4σ迭代筛选，迭代10次
% 4. 对R/G/B三通道保留的光谱文件取交集
% 5. 重新生成筛选后的平均光谱与积分值
% 6. 保存筛选后的相机数据、光谱数据和最终5nm响应曲线

%% 项目路径
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

addpath(genpath(fullfile(projectRoot, 'functions')));

%% 数据路径
resultRoot = fullfile(projectRoot, 'results', 'css_measurement_5nm');

integral_folder = fullfile(resultRoot, 'spectrum_integral');
r_folder = fullfile(resultRoot, 'camera_response', 'r_data');
g_folder = fullfile(resultRoot, 'camera_response', 'g_data');
b_folder = fullfile(resultRoot, 'camera_response', 'b_data');
center_folder = fullfile(resultRoot, 'center_wavelengths');

finalFolder = fullfile(resultRoot, 'final_response');
cameraFilterFolder = fullfile(resultRoot, 'camera_response_filter');
spectrumFilterFolder = fullfile(resultRoot, 'spectrum_filter');

folderList = {finalFolder, cameraFilterFolder, spectrumFilterFolder};

for i = 1:numel(folderList)
    if ~exist(folderList{i}, 'dir')
        mkdir(folderList{i});
    end
end

%% 19组数据名称
cycleList = {
    '12_6_1'
    '12_6_2'
    '12_6_3'
    '12_6_4'
    '12_6_5'
    '12_6_6'
    '12_7_1'
    '12_7_2'
    '12_7_3'
    '12_7_4'
    '12_7_5'
    '12_7_6'
    '12_7_7'
    '12_7_8'
    '12_8_1'
    '12_8_2'
    '12_8_3'
    '12_8_4'
    '12_8_5'
};

numCycles = numel(cycleList);

%% 预分配
bin_r_Flnm_allnm = strings(301, 40);
bin_g_Flnm_allnm = strings(301, 40);
bin_b_Flnm_allnm = strings(301, 40);

bin_sp_r_Flnm_allnm = strings(301, 40);
bin_sp_g_Flnm_allnm = strings(301, 40);
bin_sp_b_Flnm_allnm = strings(301, 40);

bin_r_Flnm_alldata = zeros(301, 40);
bin_g_Flnm_alldata = zeros(301, 40);
bin_b_Flnm_alldata = zeros(301, 40);

bin_r_Flnm_alldata_original = zeros(301, 40);
bin_g_Flnm_alldata_original = zeros(301, 40);
bin_b_Flnm_alldata_original = zeros(301, 40);

integral_group_Flnm_original = zeros(301, 40);

%% 读取并按中心波长重分箱
for c = 1:numCycles

    cycleName = cycleList{c};

    fprintf('\n正在读取并重分箱：%s\n', cycleName);

    integral_data = load(fullfile(integral_folder, ['integral_' cycleName '.mat']));
    r_data = load(fullfile(r_folder, ['rDat_processed_data_' cycleName '.mat']));
    g_data = load(fullfile(g_folder, ['gDat_processed_data_' cycleName '.mat']));
    b_data = load(fullfile(b_folder, ['bDat_processed_data_' cycleName '.mat']));
    center_data = load(fullfile(center_folder, ['center_' cycleName '.mat']));

    integral_value = integral_data.(['integral_' cycleName]);
    r_img = r_data.(['rDat_processed_data_' cycleName]);
    g_img = g_data.(['gDat_processed_data_' cycleName]);
    b_img = b_data.(['bDat_processed_data_' cycleName]);
    center_value = center_data.(['center_' cycleName]);

    rSens = r_img ./ integral_value;
    gSens = g_img ./ integral_value;
    bSens = b_img ./ integral_value;

    rSens_original = r_img;
    gSens_original = g_img;
    bSens_original = b_img;

    for j = 1:301

        if center_value(j) >= 399.5 && center_value(j) <= 700.5

            wl = floor(center_value(j) + 0.5);
            rowIdx = wl - 399;

            if rowIdx >= 1 && rowIdx <= 301

                emptyIdx = find(bin_r_Flnm_alldata(rowIdx, :) == 0, 1);

                if ~isempty(emptyIdx)

                    bin_r_Flnm_alldata(rowIdx, emptyIdx) = rSens(j);
                    bin_g_Flnm_alldata(rowIdx, emptyIdx) = gSens(j);
                    bin_b_Flnm_alldata(rowIdx, emptyIdx) = bSens(j);

                    bin_r_Flnm_alldata_original(rowIdx, emptyIdx) = rSens_original(j);
                    bin_g_Flnm_alldata_original(rowIdx, emptyIdx) = gSens_original(j);
                    bin_b_Flnm_alldata_original(rowIdx, emptyIdx) = bSens_original(j);

                    integral_group_Flnm_original(rowIdx, emptyIdx) = integral_value(j);

                    photoName = "photo_" + cycleName + "_" + string(j);
                    spectrumName = fullfile(projectRoot, 'data', ['spectrum_' cycleName], ['sp' num2str(j-1)]);

                    bin_r_Flnm_allnm(rowIdx, emptyIdx) = photoName;
                    bin_g_Flnm_allnm(rowIdx, emptyIdx) = photoName;
                    bin_b_Flnm_allnm(rowIdx, emptyIdx) = photoName;

                    bin_sp_r_Flnm_allnm(rowIdx, emptyIdx) = spectrumName;
                    bin_sp_g_Flnm_allnm(rowIdx, emptyIdx) = spectrumName;
                    bin_sp_b_Flnm_allnm(rowIdx, emptyIdx) = spectrumName;
                end
            end
        end
    end
end

%% ±2.4σ迭代筛选
for iteration = 1:10

    fprintf('正在进行第 %d 次 ±2.4σ 筛选\n', iteration);

    bin_r_Flnm_alldata_avg = find_ave(bin_r_Flnm_alldata);
    bin_g_Flnm_alldata_avg = find_ave(bin_g_Flnm_alldata);
    bin_b_Flnm_alldata_avg = find_ave(bin_b_Flnm_alldata);

    bin_r_Flnm_alldata_std = find_std(bin_r_Flnm_alldata);
    bin_g_Flnm_alldata_std = find_std(bin_g_Flnm_alldata);
    bin_b_Flnm_alldata_std = find_std(bin_b_Flnm_alldata);

    [bin_r_Flnm_alldata, bin_r_Flnm_allnm] = ...
        filter_values(bin_r_Flnm_alldata, bin_r_Flnm_allnm, ...
        bin_r_Flnm_alldata_avg, bin_r_Flnm_alldata_std);

    [bin_g_Flnm_alldata, bin_g_Flnm_allnm] = ...
        filter_values(bin_g_Flnm_alldata, bin_g_Flnm_allnm, ...
        bin_g_Flnm_alldata_avg, bin_g_Flnm_alldata_std);

    [bin_b_Flnm_alldata, bin_b_Flnm_allnm] = ...
        filter_values(bin_b_Flnm_alldata, bin_b_Flnm_allnm, ...
        bin_b_Flnm_alldata_avg, bin_b_Flnm_alldata_std);

    [bin_r_Flnm_alldata, bin_sp_r_Flnm_allnm] = ...
        filter_values(bin_r_Flnm_alldata, bin_sp_r_Flnm_allnm, ...
        bin_r_Flnm_alldata_avg, bin_r_Flnm_alldata_std);

    [bin_g_Flnm_alldata, bin_sp_g_Flnm_allnm] = ...
        filter_values(bin_g_Flnm_alldata, bin_sp_g_Flnm_allnm, ...
        bin_g_Flnm_alldata_avg, bin_g_Flnm_alldata_std);

    [bin_b_Flnm_alldata, bin_sp_b_Flnm_allnm] = ...
        filter_values(bin_b_Flnm_alldata, bin_sp_b_Flnm_allnm, ...
        bin_b_Flnm_alldata_avg, bin_b_Flnm_alldata_std);
end

%% 最终相机响应
r_response = find_ave(bin_r_Flnm_alldata);
g_response = find_ave(bin_g_Flnm_alldata);
b_response = find_ave(bin_b_Flnm_alldata);

%% 将0替换为NaN，用于保存筛选后矩阵
bin_r_Flnm_alldata(bin_r_Flnm_alldata == 0) = NaN;
bin_g_Flnm_alldata(bin_g_Flnm_alldata == 0) = NaN;
bin_b_Flnm_alldata(bin_b_Flnm_alldata == 0) = NaN;

nan_indices_r = isnan(bin_r_Flnm_alldata);
nan_indices_g = isnan(bin_g_Flnm_alldata);
nan_indices_b = isnan(bin_b_Flnm_alldata);

bin_r_Flnm_alldata_original(nan_indices_r) = NaN;
bin_g_Flnm_alldata_original(nan_indices_g) = NaN;
bin_b_Flnm_alldata_original(nan_indices_b) = NaN;

%% R/G/B共同保留光谱文件
bin_sp_allnm = Strictly_filterFiles( ...
    bin_sp_r_Flnm_allnm, ...
    bin_sp_g_Flnm_allnm, ...
    bin_sp_b_Flnm_allnm);

%% 展开光谱文件名
numRows = size(bin_sp_allnm, 1);
maxFiles = 40;
expanded_bin_sp_allnm = strings(numRows, maxFiles);

for row = 1:numRows
    common_files = bin_sp_allnm{row};

    if ~isempty(common_files)
        numCommonFiles = length(common_files);
        expanded_bin_sp_allnm(row, 1:numCommonFiles) = common_files;
        expanded_bin_sp_allnm(row, numCommonFiles+1:end) = "0";
    else
        expanded_bin_sp_allnm(row, :) = "0";
    end
end

%% 处理筛选后光谱
[processed_wavelengths, processed_intensities] = process_spectral_data(expanded_bin_sp_allnm);

integral_values = zeros(301, 1);

for i = 1:301
    wavelength = processed_wavelengths(i, :);
    intensity = processed_intensities(i, :);

    valid_data = ~isnan(wavelength) & ~isnan(intensity);

    wavelength = wavelength(valid_data);
    intensity = intensity(valid_data);

    if ~isempty(wavelength)
        integral_values(i) = trapz(wavelength, intensity);
    else
        integral_values(i) = NaN;
    end
end

%% 验证：先平均相机响应，再除以筛选后积分
r_response_original = nanmean(bin_r_Flnm_alldata_original, 2);
g_response_original = nanmean(bin_g_Flnm_alldata_original, 2);
b_response_original = nanmean(bin_b_Flnm_alldata_original, 2);

r_response_2 = r_response_original ./ integral_values;
g_response_2 = g_response_original ./ integral_values;
b_response_2 = b_response_original ./ integral_values;

%% 有效数量统计
valid_count_r = sum(~isnan(bin_r_Flnm_alldata), 2);
valid_count_g = sum(~isnan(bin_g_Flnm_alldata), 2);
valid_count_b = sum(~isnan(bin_b_Flnm_alldata), 2);

wavelength_axis = (400:700)';

%% 保存筛选后的三通道相机数据
save(fullfile(cameraFilterFolder, 'r_response_filtered_matrix.mat'), ...
    'bin_r_Flnm_alldata');

save(fullfile(cameraFilterFolder, 'g_response_filtered_matrix.mat'), ...
    'bin_g_Flnm_alldata');

save(fullfile(cameraFilterFolder, 'b_response_filtered_matrix.mat'), ...
    'bin_b_Flnm_alldata');

save(fullfile(cameraFilterFolder, 'r_camera_original_filtered_matrix.mat'), ...
    'bin_r_Flnm_alldata_original');

save(fullfile(cameraFilterFolder, 'g_camera_original_filtered_matrix.mat'), ...
    'bin_g_Flnm_alldata_original');

save(fullfile(cameraFilterFolder, 'b_camera_original_filtered_matrix.mat'), ...
    'bin_b_Flnm_alldata_original');

save(fullfile(cameraFilterFolder, 'camera_filter_file_index.mat'), ...
    'bin_r_Flnm_allnm', ...
    'bin_g_Flnm_allnm', ...
    'bin_b_Flnm_allnm', ...
    'valid_count_r', ...
    'valid_count_g', ...
    'valid_count_b');

%% 保存筛选后的光谱数据
save(fullfile(spectrumFilterFolder, 'processed_wavelengths.mat'), ...
    'processed_wavelengths');

save(fullfile(spectrumFilterFolder, 'processed_intensities.mat'), ...
    'processed_intensities');

save(fullfile(spectrumFilterFolder, 'integral_values5nm.mat'), ...
    'integral_values');

save(fullfile(spectrumFilterFolder, 'bin_sp_allnm.mat'), ...
    'bin_sp_allnm');

save(fullfile(spectrumFilterFolder, 'expanded_bin_sp_allnm.mat'), ...
    'expanded_bin_sp_allnm');

save(fullfile(spectrumFilterFolder, 'spectrum_filter_file_index.mat'), ...
    'bin_sp_r_Flnm_allnm', ...
    'bin_sp_g_Flnm_allnm', ...
    'bin_sp_b_Flnm_allnm');

%% 保存最终结果
save(fullfile(finalFolder, 'final_response_5nm.mat'), ...
    'wavelength_axis', ...
    'r_response', ...
    'g_response', ...
    'b_response', ...
    'r_response_2', ...
    'g_response_2', ...
    'b_response_2', ...
    'r_response_original', ...
    'g_response_original', ...
    'b_response_original', ...
    'integral_values', ...
    'processed_wavelengths', ...
    'processed_intensities', ...
    'bin_r_Flnm_alldata', ...
    'bin_g_Flnm_alldata', ...
    'bin_b_Flnm_alldata', ...
    'bin_r_Flnm_alldata_original', ...
    'bin_g_Flnm_alldata_original', ...
    'bin_b_Flnm_alldata_original', ...
    'bin_sp_allnm', ...
    'expanded_bin_sp_allnm', ...
    'valid_count_r', ...
    'valid_count_g', ...
    'valid_count_b', ...
    'cycleList');

%% 绘图检查
figure;
plot(wavelength_axis, r_response, 'r');
hold on;
plot(wavelength_axis, g_response, 'g');
plot(wavelength_axis, b_response, 'b');
xlabel('Wavelength (nm)');
ylabel('Relative Response');
title('Final 5nm RGB Response');
grid on;
hold off;

toc;