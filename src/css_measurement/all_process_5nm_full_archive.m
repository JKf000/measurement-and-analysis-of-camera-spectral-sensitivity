clc;
clear;
close all;
tic;

%% 5nm数据说明
% 5 nm单色光全谱循环扫描实验
%
% 每一轮扫描包含：
% - 301张 Canon EOS 500D CR2 RAW图像
% - 301个同步光谱文件 sp0 ~ sp300
%
% 数据结构：
% 2024-12-06：photo_12_6_1 ~ photo_12_6_6，共6轮
% 2024-12-07：photo_12_7_1 ~ photo_12_7_8，共8轮
% 2024-12-08：photo_12_8_1 ~ photo_12_8_5，共5轮
%
% 本程序完成：
% 1. RAW图像读取
% 2. Bayer通道分离
% 3. ROI截取
% 4. 坏点修复
% 5. 暗背景扣除
% 6. 光谱读取
% 7. 光谱积分
% 8. 中心波长计算
% 9. 按中心波长归并到400-700 nm
% 10. 保存全部中间结果与最终归并结果
% 11. 申明:该程序并未对光谱数据以及相机数据进行筛选即:±2.5σ筛选！！

%% 项目路径
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

addpath(genpath(fullfile(projectRoot, 'functions')));
addpath(genpath(fullfile(projectRoot, 'third_party', 'matlab-readraw')));

dataRoot = fullfile(projectRoot, 'data');
calibrationFolder = fullfile(dataRoot, 'calibration');

%% 结果路径
resultRoot = fullfile(projectRoot, 'results', 'css_measurement_5nm');

cameraRFolder = fullfile(resultRoot, 'camera_response', 'r_data');
cameraGFolder = fullfile(resultRoot, 'camera_response', 'g_data');
cameraBFolder = fullfile(resultRoot, 'camera_response', 'b_data');
integralFolder = fullfile(resultRoot, 'spectrum_integral');
centerFolder = fullfile(resultRoot, 'center_wavelengths');
spectrumFolderOut = fullfile(resultRoot, 'spectrum_matrix');
finalFolder = fullfile(resultRoot, 'final_binned_result');

folderList = {cameraRFolder, cameraGFolder, cameraBFolder, ...
              integralFolder, centerFolder, spectrumFolderOut, finalFolder};

for i = 1:numel(folderList)
    if ~exist(folderList{i}, 'dir')
        mkdir(folderList{i});
    end
end

%% 批次配置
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
numFiles = 301;

%% Stage 1：逐轮初处理
for c = 1:numCycles

    cycleName = cycleList{c};

    fprintf('\n正在初处理：%s\n', cycleName);

    photoFolder = fullfile(dataRoot, ['photo_' cycleName]);
    spectrumFolder = fullfile(dataRoot, ['spectrum_' cycleName]);

    [dataMatrix_x, dataMatrix_y, integral_values] = ...
        process_5nm_spectrum_single_cycle(spectrumFolder, numFiles);

    center_wavelengths = calculate_center_wavelengths_from_matrix(dataMatrix_x, dataMatrix_y);

    [rDat_processed_data, gDat_processed_data, bDat_processed_data] = ...
        process_5nm_photo_single_cycle(photoFolder, calibrationFolder, numFiles);

    integral_var_name = ['integral_' cycleName];
    r_var_name = ['rDat_processed_data_' cycleName];
    g_var_name = ['gDat_processed_data_' cycleName];
    b_var_name = ['bDat_processed_data_' cycleName];
    center_var_name = ['center_' cycleName];
    spectrum_var_name = ['spectrum_' cycleName];

    eval([integral_var_name ' = integral_values;']);
    eval([r_var_name ' = rDat_processed_data;']);
    eval([g_var_name ' = gDat_processed_data;']);
    eval([b_var_name ' = bDat_processed_data;']);
    eval([center_var_name ' = center_wavelengths;']);
    eval([spectrum_var_name ' = dataMatrix_y;']);

    save(fullfile(integralFolder, [integral_var_name '.mat']), integral_var_name);
    save(fullfile(cameraRFolder, [r_var_name '.mat']), r_var_name);
    save(fullfile(cameraGFolder, [g_var_name '.mat']), g_var_name);
    save(fullfile(cameraBFolder, [b_var_name '.mat']), b_var_name);
    save(fullfile(centerFolder, [center_var_name '.mat']), center_var_name);
    save(fullfile(spectrumFolderOut, [spectrum_var_name '.mat']), spectrum_var_name);

    fprintf('已保存：%s\n', cycleName);
end

%% Stage 2：中心波长归并
grouped_r = NaN(301, numCycles);
grouped_g = NaN(301, numCycles);
grouped_b = NaN(301, numCycles);

valid_count = zeros(301, 1);

for c = 1:numCycles

    cycleName = cycleList{c};

    integral_data = load(fullfile(integralFolder, ['integral_' cycleName '.mat']));
    r_data = load(fullfile(cameraRFolder, ['rDat_processed_data_' cycleName '.mat']));
    g_data = load(fullfile(cameraGFolder, ['gDat_processed_data_' cycleName '.mat']));
    b_data = load(fullfile(cameraBFolder, ['bDat_processed_data_' cycleName '.mat']));
    center_data = load(fullfile(centerFolder, ['center_' cycleName '.mat']));

    integral_value = integral_data.(['integral_' cycleName]);
    r_img = r_data.(['rDat_processed_data_' cycleName]);
    g_img = g_data.(['gDat_processed_data_' cycleName]);
    b_img = b_data.(['bDat_processed_data_' cycleName]);
    center_value = center_data.(['center_' cycleName]);

    r_processed = r_img ./ integral_value;
    g_processed = g_img ./ integral_value;
    b_processed = b_img ./ integral_value;

    for j = 1:301

        if center_value(j) >= 399.5 && center_value(j) <= 700.5

            group_idx = floor(center_value(j) - 399.5) + 1;

            if group_idx >= 1 && group_idx <= 301

                if isnan(grouped_r(group_idx, c))
                    grouped_r(group_idx, c) = r_processed(j);
                    grouped_g(group_idx, c) = g_processed(j);
                    grouped_b(group_idx, c) = b_processed(j);
                else
                    grouped_r(group_idx, c) = mean([grouped_r(group_idx, c), r_processed(j)], 'omitnan');
                    grouped_g(group_idx, c) = mean([grouped_g(group_idx, c), g_processed(j)], 'omitnan');
                    grouped_b(group_idx, c) = mean([grouped_b(group_idx, c), b_processed(j)], 'omitnan');
                end
            end
        end
    end
end

avg_r = nanmean(grouped_r, 2);
avg_g = nanmean(grouped_g, 2);
avg_b = nanmean(grouped_b, 2);

std_r = nanstd(grouped_r, 0, 2);
std_g = nanstd(grouped_g, 0, 2);
std_b = nanstd(grouped_b, 0, 2);

for i = 1:301
    valid_count(i) = sum(~isnan(grouped_r(i, :)));
end

wavelength_axis = (400:700)';

save(fullfile(finalFolder, 'binned_response_5nm.mat'), ...
    'wavelength_axis', ...
    'grouped_r', ...
    'grouped_g', ...
    'grouped_b', ...
    'avg_r', ...
    'avg_g', ...
    'avg_b', ...
    'std_r', ...
    'std_g', ...
    'std_b', ...
    'valid_count', ...
    'cycleList');

toc;