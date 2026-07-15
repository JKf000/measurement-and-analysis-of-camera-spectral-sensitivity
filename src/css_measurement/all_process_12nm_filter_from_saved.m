clc;
clear;
close all;
tic;

%% 12nm后处理说明
% 本程序从已保存的12nm中间结果中读取数据，不重新处理RAW图像。
%
% 使用数据：
% 2024-12-19：4组
% 2024-12-20：3组
% 2024-12-24：7组
%
% 删除数据：
% 2024-12-23：不参与最终分析
%
% 处理流程：
% 1. 读取19/20/24三批相机响应和光谱积分
% 2. 合并为14组12nm重复测量数据
% 3. 相机响应除以光谱积分，得到三通道灵敏度
% 4. 对R/G/B分别进行±2σ异常值筛选，迭代10次
% 5. 将筛选坐标同步到原始相机响应和光谱积分
% 6. 保存最终12nm响应曲线和筛选后数据

%% 项目路径
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

addpath(genpath(fullfile(projectRoot, 'functions')));

%% 数据路径
measurementFolder = fullfile(projectRoot, 'results', 'css_measurement');

resultRoot = fullfile(projectRoot, 'results', 'css_measurement_12nm');

finalFolder = fullfile(resultRoot, 'final_response');
cameraFilterFolder = fullfile(resultRoot, 'camera_response_filter');
spectrumFilterFolder = fullfile(resultRoot, 'spectrum_filter');

folderList = {finalFolder, cameraFilterFolder, spectrumFilterFolder};

for i = 1:numel(folderList)
    if ~exist(folderList{i}, 'dir')
        mkdir(folderList{i});
    end
end

%% 读取相机数据：2024-12-19
data19 = load(fullfile(measurementFolder, 'measurement_12nm_20241219.mat'));

rDat_processed_data_19 = reshape(data19.rDat_processed_data, 4, 301);
gDat_processed_data_19 = reshape(data19.gDat_processed_data, 4, 301);
bDat_processed_data_19 = reshape(data19.bDat_processed_data, 4, 301);

%% 读取相机数据：2024-12-20
data20 = load(fullfile(measurementFolder, 'measurement_12nm_20241220.mat'));

rDat_processed_data_20 = reshape(data20.rDat_processed_data, 3, 301);
gDat_processed_data_20 = reshape(data20.gDat_processed_data, 3, 301);
bDat_processed_data_20 = reshape(data20.bDat_processed_data, 3, 301);

%% 读取相机数据：2024-12-24
data24 = load(fullfile(measurementFolder, 'measurement_12nm_20241224.mat'));

rDat_processed_data_24 = reshape(data24.rDat_processed_data, 7, 301);
gDat_processed_data_24 = reshape(data24.gDat_processed_data, 7, 301);
bDat_processed_data_24 = reshape(data24.bDat_processed_data, 7, 301);

%% 合并原始相机响应
camera_r_group_12 = [rDat_processed_data_19; rDat_processed_data_20; rDat_processed_data_24];
camera_g_group_12 = [gDat_processed_data_19; gDat_processed_data_20; gDat_processed_data_24];
camera_b_group_12 = [bDat_processed_data_19; bDat_processed_data_20; bDat_processed_data_24];

%% 读取光谱积分数据
spectrum_integral_19 = calculate_12nm_spectrum_integral_each_repeat( ...
    fullfile(projectRoot, 'data', 'spectrum_12_19_1'), 4);
spectrum_integral_19 = spectrum_integral_19';

spectrum_integral_20 = calculate_12nm_spectrum_integral_each_repeat( ...
    fullfile(projectRoot, 'data', 'spectrum_12_20_1'), 3);
spectrum_integral_20 = spectrum_integral_20';

spectrum_integral_24 = calculate_12nm_spectrum_integral_each_repeat( ...
    fullfile(projectRoot, 'data', 'spectrum_12_24_1'), 7);
spectrum_integral_24 = spectrum_integral_24';

integral_group_original_12 = [spectrum_integral_19; spectrum_integral_20; spectrum_integral_24];

%% 相机响应 / 光谱积分
sensitivity_r_group_12 = camera_r_group_12 ./ integral_group_original_12;
sensitivity_g_group_12 = camera_g_group_12 ./ integral_group_original_12;
sensitivity_b_group_12 = camera_b_group_12 ./ integral_group_original_12;

%% ±2σ异常值筛选，迭代10次
[r_filter_group_12, r_nan_coordinates] = process_original(sensitivity_r_group_12, 10);
[g_filter_group_12, g_nan_coordinates] = process_original(sensitivity_g_group_12, 10);
[b_filter_group_12, b_nan_coordinates] = process_original(sensitivity_b_group_12, 10);

sensitivity_r_filter_group_12 = r_filter_group_12;
sensitivity_g_filter_group_12 = g_filter_group_12;
sensitivity_b_filter_group_12 = b_filter_group_12;

%% 最终12nm响应曲线
r_response_12 = nanmean(sensitivity_r_filter_group_12, 1);
g_response_12 = nanmean(sensitivity_g_filter_group_12, 1);
b_response_12 = nanmean(sensitivity_b_filter_group_12, 1);

%% 同步筛选原始相机响应
camera_r_filter_group_12 = set_nan_values_optimized(r_nan_coordinates, camera_r_group_12);
camera_g_filter_group_12 = set_nan_values_optimized(g_nan_coordinates, camera_g_group_12);
camera_b_filter_group_12 = set_nan_values_optimized(b_nan_coordinates, camera_b_group_12);

r_camera_response_12 = nanmean(camera_r_filter_group_12, 1);
g_camera_response_12 = nanmean(camera_g_filter_group_12, 1);
b_camera_response_12 = nanmean(camera_b_filter_group_12, 1);

%% 同步筛选光谱积分
all_nan_coordinates = [r_nan_coordinates; g_nan_coordinates; b_nan_coordinates];
all_nan_coordinates = unique(all_nan_coordinates, 'rows');

integral_filter_group_12 = set_nan_values_optimized(all_nan_coordinates, integral_group_original_12);
integral_values_12 = nanmean(integral_filter_group_12, 1);

%% 波长轴
wavelength_axis = 400:700;

%% 保存筛选后的相机响应数据
save(fullfile(cameraFilterFolder, 'sensitivity_r_filter_group_12.mat'), ...
    'sensitivity_r_filter_group_12');

save(fullfile(cameraFilterFolder, 'sensitivity_g_filter_group_12.mat'), ...
    'sensitivity_g_filter_group_12');

save(fullfile(cameraFilterFolder, 'sensitivity_b_filter_group_12.mat'), ...
    'sensitivity_b_filter_group_12');

save(fullfile(cameraFilterFolder, 'camera_r_filter_group_12.mat'), ...
    'camera_r_filter_group_12');

save(fullfile(cameraFilterFolder, 'camera_g_filter_group_12.mat'), ...
    'camera_g_filter_group_12');

save(fullfile(cameraFilterFolder, 'camera_b_filter_group_12.mat'), ...
    'camera_b_filter_group_12');

save(fullfile(cameraFilterFolder, 'nan_coordinates_12nm.mat'), ...
    'r_nan_coordinates', ...
    'g_nan_coordinates', ...
    'b_nan_coordinates', ...
    'all_nan_coordinates');

%% 保存筛选后的光谱积分数据
save(fullfile(spectrumFilterFolder, 'integral_filter_group_12.mat'), ...
    'integral_filter_group_12');

save(fullfile(spectrumFilterFolder, 'integral_values_12.mat'), ...
    'integral_values_12');

%% 保存最终结果
save(fullfile(finalFolder, 'final_response_12nm.mat'), ...
    'wavelength_axis', ...
    'r_response_12', ...
    'g_response_12', ...
    'b_response_12', ...
    'r_camera_response_12', ...
    'g_camera_response_12', ...
    'b_camera_response_12', ...
    'integral_values_12', ...
    'sensitivity_r_group_12', ...
    'sensitivity_g_group_12', ...
    'sensitivity_b_group_12', ...
    'sensitivity_r_filter_group_12', ...
    'sensitivity_g_filter_group_12', ...
    'sensitivity_b_filter_group_12', ...
    'camera_r_group_12', ...
    'camera_g_group_12', ...
    'camera_b_group_12', ...
    'camera_r_filter_group_12', ...
    'camera_g_filter_group_12', ...
    'camera_b_filter_group_12', ...
    'integral_group_original_12', ...
    'integral_filter_group_12', ...
    'r_nan_coordinates', ...
    'g_nan_coordinates', ...
    'b_nan_coordinates', ...
    'all_nan_coordinates');

%% 绘图检查
figure;
plot(wavelength_axis, r_response_12, 'r', 'LineWidth', 1.2);
hold on;
plot(wavelength_axis, g_response_12, 'g', 'LineWidth', 1.2);
plot(wavelength_axis, b_response_12, 'b', 'LineWidth', 1.2);
grid on;
xlabel('Wavelength (nm)');
ylabel('Relative Response');
title('Final 12nm RGB Response');
legend('R', 'G', 'B');
hold off;

toc;