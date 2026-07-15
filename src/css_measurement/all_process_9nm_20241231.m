clc;
clear;
close all;
tic;

%% 9nm数据说明
% 9 nm单色光扫描实验
%
% 数据批次：
% 2024-12-31
%
% 输入数据：
% photo_12_31_1
% spectrum_12_31_1
%
% 数据模式：
% 单点重复测量模式。
% 每个波长点重复测量9次，然后进入下一个波长点。
%
% 处理流程：
% 1. RAW图像读取
% 2. Bayer通道分离
% 3. ROI截取
% 4. 坏点修复
% 5. 暗背景扣除
% 6. 光谱读取与积分
% 7. 相机响应 / 光谱积分
% 8. ±2.4σ异常值筛选，迭代10次
% 9. 同步筛选原始相机响应和光谱积分
% 10. 保存最终9nm响应曲线

%% 项目路径
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

addpath(genpath(fullfile(projectRoot, 'functions')));
addpath(genpath(fullfile(projectRoot, 'third_party', 'matlab-readraw')));

%% 数据路径
dataRoot = fullfile(projectRoot, 'data');
photoFolder = fullfile(dataRoot, 'photo_12_31_1');
spectrumFolder = fullfile(dataRoot, 'spectrum_12_31_1');
calibrationFolder = fullfile(dataRoot, 'calibration');

%% 结果路径
resultRoot = fullfile(projectRoot, 'results', 'css_measurement_9nm');

cameraFolder = fullfile(resultRoot, 'camera_response');
spectrumFolderOut = fullfile(resultRoot, 'spectrum_matrix');
integralFolder = fullfile(resultRoot, 'spectrum_integral');
cameraFilterFolder = fullfile(resultRoot, 'camera_response_filter');
spectrumFilterFolder = fullfile(resultRoot, 'spectrum_filter');
finalFolder = fullfile(resultRoot, 'final_response');

folderList = {cameraFolder, spectrumFolderOut, integralFolder, ...
              cameraFilterFolder, spectrumFilterFolder, finalFolder};

for i = 1:numel(folderList)
    if ~exist(folderList{i}, 'dir')
        mkdir(folderList{i});
    end
end

%% 参数
group_size = 9;
numWavelengths = 301;

%% Step 1：处理相机图像
[rDat_grouped_data, gDat_grouped_data, bDat_grouped_data, ...
 rDat_processed_data, gDat_processed_data, bDat_processed_data] = ...
    process_photo_images(photoFolder, group_size, calibrationFolder);

rDat_processed_data_31 = reshape(rDat_processed_data, group_size, numWavelengths);
gDat_processed_data_31 = reshape(gDat_processed_data, group_size, numWavelengths);
bDat_processed_data_31 = reshape(bDat_processed_data, group_size, numWavelengths);

save(fullfile(cameraFolder, 'rDat_processed_data_31.mat'), 'rDat_processed_data_31');
save(fullfile(cameraFolder, 'gDat_processed_data_31.mat'), 'gDat_processed_data_31');
save(fullfile(cameraFolder, 'bDat_processed_data_31.mat'), 'bDat_processed_data_31');

save(fullfile(cameraFolder, 'rDat_grouped_data_31.mat'), 'rDat_grouped_data');
save(fullfile(cameraFolder, 'gDat_grouped_data_31.mat'), 'gDat_grouped_data');
save(fullfile(cameraFolder, 'bDat_grouped_data_31.mat'), 'bDat_grouped_data');

%% Step 2：处理光谱数据
[spectrum_data_avg, spectrum_axia_avg] = process_spectrum(spectrumFolder, group_size);

result_axia = zeros(numWavelengths, 81);
result_data = zeros(numWavelengths, 81);

for i = 1:numWavelengths
    result_axia(i, :) = spectrum_axia_avg{i};
    result_data(i, :) = spectrum_data_avg{i};
end

center_wavelengths = center_spr(result_axia, result_data);

%% Step 3：计算每次重复测量的光谱积分
spectrum_integral_31 = calculate_12nm_spectrum_integral_each_repeat( ...
    spectrumFolder, group_size);

save(fullfile(integralFolder, 'spectrum_integral_31.mat'), 'spectrum_integral_31');

%% Step 4：构建平均光谱矩阵
[rows, ~] = size(result_data);
spectrum_9 = zeros(rows, 300*2 + 1 + 80);

for j = 0:300
    spectrum_9(j+1, j*2+1 : j*2+1+80) = result_data(j+1, :);
end

save(fullfile(spectrumFolderOut, 'spectrum_9.mat'), 'spectrum_9');
save(fullfile(spectrumFolderOut, 'result_axia_9.mat'), 'result_axia');
save(fullfile(spectrumFolderOut, 'result_data_9.mat'), 'result_data');
save(fullfile(spectrumFolderOut, 'center_wavelengths_9.mat'), 'center_wavelengths');

%% Step 5：响应归一化
spectrum_integral_31_t = spectrum_integral_31';

r_31 = zeros(group_size, numWavelengths);
g_31 = zeros(group_size, numWavelengths);
b_31 = zeros(group_size, numWavelengths);

for i = 1:size(spectrum_integral_31_t, 1)
    r_31(i, :) = rDat_processed_data_31(i, :) ./ spectrum_integral_31_t(i, :);
    g_31(i, :) = gDat_processed_data_31(i, :) ./ spectrum_integral_31_t(i, :);
    b_31(i, :) = bDat_processed_data_31(i, :) ./ spectrum_integral_31_t(i, :);
end

sensitivity_r_group_9 = r_31;
sensitivity_g_group_9 = g_31;
sensitivity_b_group_9 = b_31;

%% Step 6：±2.4σ筛选，迭代10次
[r_filter_group_9, r_nan_coordinates, r_counts] = ...
    process_original_24sigma_with_counts(sensitivity_r_group_9, 10);

[g_filter_group_9, g_nan_coordinates, g_counts] = ...
    process_original_24sigma_with_counts(sensitivity_g_group_9, 10);

[b_filter_group_9, b_nan_coordinates, b_counts] = ...
    process_original_24sigma_with_counts(sensitivity_b_group_9, 10);

sensitivity_r_filter_group_9 = r_filter_group_9;
sensitivity_g_filter_group_9 = g_filter_group_9;
sensitivity_b_filter_group_9 = b_filter_group_9;

%% Step 7：最终9nm响应
r_response_9 = nanmean(sensitivity_r_filter_group_9, 1);
g_response_9 = nanmean(sensitivity_g_filter_group_9, 1);
b_response_9 = nanmean(sensitivity_b_filter_group_9, 1);

%% Step 8：同步筛选原始相机响应
r_camera_original_31 = rDat_processed_data_31;
g_camera_original_31 = gDat_processed_data_31;
b_camera_original_31 = bDat_processed_data_31;

r_camera_filter_group_9 = set_nan_values_optimized(r_nan_coordinates, r_camera_original_31);
g_camera_filter_group_9 = set_nan_values_optimized(g_nan_coordinates, g_camera_original_31);
b_camera_filter_group_9 = set_nan_values_optimized(b_nan_coordinates, b_camera_original_31);

r_camera_response_9 = nanmean(r_camera_filter_group_9, 1);
g_camera_response_9 = nanmean(g_camera_filter_group_9, 1);
b_camera_response_9 = nanmean(b_camera_filter_group_9, 1);

%% Step 9：同步筛选光谱积分
all_nan_coordinates = [r_nan_coordinates; g_nan_coordinates; b_nan_coordinates];
all_nan_coordinates = unique(all_nan_coordinates, 'rows');

integral_filter_group_9 = set_nan_values_optimized(all_nan_coordinates, spectrum_integral_31_t);
integral_values_9 = nanmean(integral_filter_group_9, 1);

%% Step 10：保存筛选后的相机响应数据
save(fullfile(cameraFilterFolder, 'sensitivity_r_filter_group_9.mat'), ...
    'sensitivity_r_filter_group_9');

save(fullfile(cameraFilterFolder, 'sensitivity_g_filter_group_9.mat'), ...
    'sensitivity_g_filter_group_9');

save(fullfile(cameraFilterFolder, 'sensitivity_b_filter_group_9.mat'), ...
    'sensitivity_b_filter_group_9');

save(fullfile(cameraFilterFolder, 'r_camera_filter_group_9.mat'), ...
    'r_camera_filter_group_9');

save(fullfile(cameraFilterFolder, 'g_camera_filter_group_9.mat'), ...
    'g_camera_filter_group_9');

save(fullfile(cameraFilterFolder, 'b_camera_filter_group_9.mat'), ...
    'b_camera_filter_group_9');

save(fullfile(cameraFilterFolder, 'nan_coordinates_9nm.mat'), ...
    'r_nan_coordinates', ...
    'g_nan_coordinates', ...
    'b_nan_coordinates', ...
    'all_nan_coordinates');

save(fullfile(cameraFilterFolder, 'valid_counts_9nm.mat'), ...
    'r_counts', ...
    'g_counts', ...
    'b_counts');

%% Step 11：保存筛选后的光谱积分数据
save(fullfile(spectrumFilterFolder, 'integral_filter_group_9.mat'), ...
    'integral_filter_group_9');

save(fullfile(spectrumFilterFolder, 'integral_values_9.mat'), ...
    'integral_values_9');

%% Step 12：保存最终结果
wavelength_axis = 400:700;

save(fullfile(finalFolder, 'final_response_9nm.mat'), ...
    'wavelength_axis', ...
    'r_response_9', ...
    'g_response_9', ...
    'b_response_9', ...
    'r_camera_response_9', ...
    'g_camera_response_9', ...
    'b_camera_response_9', ...
    'integral_values_9', ...
    'sensitivity_r_group_9', ...
    'sensitivity_g_group_9', ...
    'sensitivity_b_group_9', ...
    'sensitivity_r_filter_group_9', ...
    'sensitivity_g_filter_group_9', ...
    'sensitivity_b_filter_group_9', ...
    'r_camera_filter_group_9', ...
    'g_camera_filter_group_9', ...
    'b_camera_filter_group_9', ...
    'integral_filter_group_9', ...
    'r_counts', ...
    'g_counts', ...
    'b_counts', ...
    'r_nan_coordinates', ...
    'g_nan_coordinates', ...
    'b_nan_coordinates', ...
    'all_nan_coordinates', ...
    'spectrum_9', ...
    'center_wavelengths');

%% 绘图检查
figure;
plot(wavelength_axis, r_response_9, 'r', 'LineWidth', 1.2);
hold on;
plot(wavelength_axis, g_response_9, 'g', 'LineWidth', 1.2);
plot(wavelength_axis, b_response_9, 'b', 'LineWidth', 1.2);
grid on;
xlabel('Wavelength (nm)');
ylabel('Relative Response');
title('Final 9nm RGB Response');
legend('R', 'G', 'B');
hold off;

toc;