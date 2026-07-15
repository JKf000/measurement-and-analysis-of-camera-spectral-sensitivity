%% 12nm数据说明
% 12 nm单色光扫描实验
%
% 本批次数据为固定波长点重复测量模式：
% 例如在400 nm处连续采集group_size次相机RAW图像和同步光谱数据，
% 完成该波长点的重复采集后，再切换至401 nm继续测量。
%
% 四批12 nm数据分别为：
% 2024-12-19：group_size = 4
% 2024-12-20：group_size = 3
% 2024-12-23：group_size = 7
% 2024-12-24：group_size = 7
%
% 后续分析实际选取2024-12-19、2024-12-20、2024-12-24三批数据，
% 共4+3+7=14组重复测量结果。
%
% 相机端：
% - 读取 Canon EOS 500D 的 CR2 RAW 图像
% - 按 Bayer 排列分离 R/G/B 通道
% - 截取固定 ROI
% - 坏点修复
% - 暗背景扣除
% - 计算单张图像通道均值
% - 按 group_size 对重复测量结果分组平均
%
% 光谱仪端：
% - 读取 sp* 光谱文件
% - 按文件编号排序
% - 按 group_size 对同步光谱数据分组
% - 计算平均光谱
% - 计算中心波长
% - 计算光谱积分能量
%
% 归一化：
% - R响应 / 光谱积分
% - G响应 / 光谱积分
% - B响应 / 光谱积分
%
% 模块：CSS测量数据处理
% 实验批次：2024-12-24，FWHM约12 nm
% 功能：相机RAW响应与同步光谱数据联合处理
% 输出：RGB相机响应、平均光谱、中心波长、光谱矩阵
clc;
clear;
close all;
tic;

% ================= 项目根目录 =================
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

% ================= 添加函数路径 =================
addpath(genpath(fullfile(projectRoot, 'functions')));
addpath(genpath(fullfile(projectRoot, 'third_party', 'matlab-readraw')));

% ================= 数据路径 =================
photoFolder = fullfile(projectRoot, 'data', 'photo_12_24_1');
spectrumFolder = fullfile(projectRoot, 'data', 'spectrum_12_24_1');
calibrationFolder = fullfile(projectRoot, 'data', 'calibration');

% ================= 参数 =================
group_size = 7;

% ================= 光谱数据处理 =================
[spectrum_data_avg, spectrum_axia_avg] = process_spectrum(spectrumFolder, group_size);

result_axia = zeros(301, 81);
result_data = zeros(301, 81);

for i = 1:301
    result_axia(i, :) = spectrum_axia_avg{i};
    result_data(i, :) = spectrum_data_avg{i};
end

center_wavelengths = center_spr(result_axia, result_data);

% ================= 光谱积分 =================
integral_values = zeros(301, 1);
x_values = 1:81;

for i = 1:301
    spectrum = spectrum_data_avg{i};
    integral_values(i) = trapz(x_values, spectrum);
end

% ================= 相机图像处理 =================
[rDat_grouped_data, gDat_grouped_data, bDat_grouped_data, ...
 rDat_processed_data, gDat_processed_data, bDat_processed_data] = ...
    process_photo_images(photoFolder, group_size, calibrationFolder);

% ================= 能量归一化 =================
r_response = rDat_grouped_data' ./ integral_values;
g_response = gDat_grouped_data' ./ integral_values;
b_response = bDat_grouped_data' ./ integral_values;

% ================= 生成681点光谱矩阵 =================
[rows, ~] = size(result_data);
spectrum_12_24 = zeros(rows, 300*2 + 1 + 80);

for j = 0:300
    spectrum_12_24(j+1, j*2+1 : j*2+1+80) = result_data(j+1, :);
end

% ================= 保存结果 =================
resultFolder = fullfile(projectRoot, 'results', 'css_measurement');
if ~exist(resultFolder, 'dir')
    mkdir(resultFolder);
end

save(fullfile(resultFolder, 'measurement_12nm_20241224.mat'), ...
    'result_axia', ...
    'result_data', ...
    'center_wavelengths', ...
    'integral_values', ...
    'r_response', ...
    'g_response', ...
    'b_response', ...
    'spectrum_12_24', ...
    'rDat_grouped_data', ...
    'gDat_grouped_data', ...
    'bDat_grouped_data', ...
    'rDat_processed_data', ...
    'gDat_processed_data', ...
    'bDat_processed_data');

toc;