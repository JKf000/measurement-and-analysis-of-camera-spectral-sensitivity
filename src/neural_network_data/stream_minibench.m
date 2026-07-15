clc;
clear;
close all;
tic;

%% =========================================================
% stream_minibench.m
%
% 功能：
%   使用历史5 nm神经网络数据流程，生成训练数据。
%
% 输入：
%   Input = [R, G, B, alpha_1, ..., alpha_8]
%
% 输出：
%   Output = [X, Y, Z]
%
% 说明：
%   1. r_response_5 / g_response_5 / b_response_5 为 301×1，400:1:700 nm。
%   2. xyz 为 301×3，400:1:700 nm。
%   3. reflectivity_unique_5nm 为 N×61，400:5:700 nm。
%   4. calc_alpha_2 输出 lightsource_interp 为 61×numLight。
%% =========================================================

%% ==================== 项目路径 ====================
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

functionFolder = fullfile(projectRoot, ...
    'functions', ...
    'neural_network_data');

colorToolFolderLower = fullfile(functionFolder, 'colortool');
colorToolFolderUpper = fullfile(functionFolder, 'ColorTool');

addpath(genpath(functionFolder));
addpath(fullfile(projectRoot, 'data', 'illuminants'));

if exist(colorToolFolderLower, 'dir')
    addpath(genpath(colorToolFolderLower));
end

if exist(colorToolFolderUpper, 'dir')
    addpath(genpath(colorToolFolderUpper));
end

originalFolder = pwd;
cleanupObj = onCleanup(@() cd(originalFolder));
cd(functionFolder);

fprintf('Project root:\n%s\n\n', projectRoot);

%% ==================== 检查关键函数 ====================
if isempty(which('param'))
    error('未找到 param.m，请确认其位于 functions/neural_network_data/ 下。');
end

if isempty(which('luminantD'))
    error('未找到 luminantD，请确认其位于 colortool/ 或 functions/neural_network_data/ 下。');
end

if isempty(which('calc_alpha_2'))
    error('未找到 calc_alpha_2.m，请确认其位于 functions/neural_network_data/ 下。');
end

fprintf('Function paths:\n');
fprintf('param        : %s\n', which('param'));
fprintf('luminantD    : %s\n', which('luminantD'));
fprintf('calc_alpha_2 : %s\n\n', which('calc_alpha_2'));

%% ==================== 输入路径 ====================
cssFolder = fullfile(projectRoot, ...
    'data', ...
    'css_legacy');

cmfFolder = fullfile(projectRoot, ...
    'data', ...
    'color_matching_functions');

reflectanceFolder = fullfile(projectRoot, ...
    'data', ...
    'reflectance', ...
    'final');

illuminantFolder = fullfile(projectRoot, ...
    'data', ...
    'illuminants');

%% ==================== 输出路径 ====================
resultRoot = fullfile(projectRoot, ...
    'results', ...
    'neural_network_dataset');

inputFolder = fullfile(resultRoot, 'INPUT');
outputFolder = fullfile(resultRoot, 'OUTPUT');

if ~exist(resultRoot, 'dir')
    mkdir(resultRoot);
end

if ~exist(inputFolder, 'dir')
    mkdir(inputFolder);
end

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

%% ==================== 输入文件 ====================
rFile = fullfile(cssFolder, 'r_response_5.mat');
gFile = fullfile(cssFolder, 'g_response_5.mat');
bFile = fullfile(cssFolder, 'b_response_5.mat');

xyzFile = fullfile(cmfFolder, 'xyz.mat');

reflectivityFile = fullfile(reflectanceFolder, ...
    'reflectivity_unique_5nm.mat');

lightFile = fullfile(illuminantFolder, ...
    'light_A.csv');

channelFile = fullfile(illuminantFolder, ...
    '7341.xlsx');

requiredFiles = { ...
    rFile, ...
    gFile, ...
    bFile, ...
    xyzFile, ...
    reflectivityFile, ...
    lightFile, ...
    channelFile};

for i = 1:numel(requiredFiles)
    if ~exist(requiredFiles{i}, 'file')
        error('缺少必要输入文件：\n%s', requiredFiles{i});
    end
end

%% ==================== 数据加载 ====================
fprintf('Loading input data...\n');

load(rFile, 'r_response_5');
load(gFile, 'g_response_5');
load(bFile, 'b_response_5');

load(xyzFile, 'xyz');

load(reflectivityFile, 'reflectivity_unique');

data_real_light = readmatrix(lightFile);

fprintf('Data loaded successfully.\n\n');

%% ==================== 数据格式检查 ====================
r_response_5 = r_response_5(:);
g_response_5 = g_response_5(:);
b_response_5 = b_response_5(:);

if length(r_response_5) ~= 301 || ...
   length(g_response_5) ~= 301 || ...
   length(b_response_5) ~= 301
    error('r/g/b_response_5 应为 301×1，对应 400:1:700 nm。');
end

if size(xyz, 1) ~= 301 || size(xyz, 2) ~= 3
    error('xyz 应为 301×3，对应 400:1:700 nm。');
end

if size(reflectivity_unique, 2) ~= 61
    error('reflectivity_unique 应为 N×61，对应 400:5:700 nm。');
end

if size(data_real_light, 1) < 1511 || size(data_real_light, 2) < 392
    error('light_A.csv 尺寸不足，至少需要 1511 行、392 列。');
end

fprintf('Data size check:\n');
fprintf('r_response_5        : %d × %d\n', size(r_response_5,1), size(r_response_5,2));
fprintf('g_response_5        : %d × %d\n', size(g_response_5,1), size(g_response_5,2));
fprintf('b_response_5        : %d × %d\n', size(b_response_5,1), size(b_response_5,2));
fprintf('xyz                 : %d × %d\n', size(xyz,1), size(xyz,2));
fprintf('reflectivity_unique : %d × %d\n\n', size(reflectivity_unique,1), size(reflectivity_unique,2));

%% ==================== 光源构建 ====================
fprintf('Building illuminants...\n');

param;

Tcp = 4000:1000:20000;
step = 5;
wl_original = (400:700)';
methodSPD = 9;

DSPD = luminantD(Tcp, wl_original, methodSPD, 0);

lightsource_D = DSPD(:, 2:end);
lightsource_D = normalize_columns_01(lightsource_D);

incandescent_idx = [111 112 117 123 136];

led_idx = [ ...
    620 646 658 667 ...
    150 258 353 426 ...
    533 552 598 703 ...
    809 1063 1209 ...
    1349 1475 1511];

lightsource_incandescent = data_real_light(incandescent_idx, 92:392)';
lightsource_led = data_real_light(led_idx, 92:392)';

lightsource_all = [ ...
    lightsource_D, ...
    lightsource_incandescent, ...
    lightsource_led];

[alpha_all, lightsource_interp, wl] = calc_alpha_2( ...
    lightsource_all, step);

wl = wl(:);

numLight = size(lightsource_interp, 2);
alphaDim = size(alpha_all, 1);

fprintf('Illuminant count : %d\n', numLight);
fprintf('Alpha dimension  : %d\n', alphaDim);
fprintf('Light source size: %d × %d\n\n', ...
    size(lightsource_interp,1), size(lightsource_interp,2));

if alphaDim ~= 8
    warning('当前 alpha 特征维度为 %d，不是历史预期的8维。', alphaDim);
end

if length(wl) ~= 61
    error('calc_alpha_2 输出 wl 应为 61×1，对应 400:5:700 nm。');
end

if size(lightsource_interp, 1) ~= 61
    error('lightsource_interp 应为 61×numLight。');
end

%% ==================== CSS 与 XYZ 插值 ====================
fprintf('Interpolating CSS and XYZ to 5 nm grid...\n');

sen_group = [ ...
    r_response_5, ...
    g_response_5, ...
    b_response_5];

xyz_group = xyz;

wl_old = (400:700)';
wl_new = wl;

sen_group_interp = interp1(wl_old, sen_group, wl_new, 'linear');
xyz_group_interp = interp1(wl_old, xyz_group, wl_new, 'linear');

[sen_norm, sen_norm_param] = normalize_matrix_01(sen_group_interp);
[xyz_norm, xyz_norm_param] = normalize_matrix_01(xyz_group_interp);

fprintf('sen_norm size: %d × %d\n', size(sen_norm,1), size(sen_norm,2));
fprintf('xyz_norm size: %d × %d\n\n', size(xyz_norm,1), size(xyz_norm,2));

%% ==================== 反射率二次去重 ====================
fprintf('Deduplicating reflectance data...\n');

reflectivity_all = reflectivity_unique;

reflectivity_rounded = round(reflectivity_all * 100);

[~, uniqueIdx] = unique(reflectivity_rounded, ...
    'rows', ...
    'stable');

reflectivity_filtered = reflectivity_all(uniqueIdx, :);

fprintf('Original reflectance samples : %d\n', ...
    size(reflectivity_all, 1));

fprintf('Filtered reflectance samples : %d\n', ...
    size(reflectivity_filtered, 1));

fprintf('Filtered reflectance size    : %d × %d\n\n', ...
    size(reflectivity_filtered, 1), size(reflectivity_filtered, 2));

if size(reflectivity_filtered, 2) ~= length(wl)
    error('反射率波段数与 wl 不一致。reflectivity=%d, wl=%d。', ...
        size(reflectivity_filtered,2), length(wl));
end

%% ==================== 批处理参数 ====================
batchSize = 50000;

numSamples = size(reflectivity_filtered, 1);
numBatches = ceil(numSamples / batchSize);

fprintf('Batch size        : %d\n', batchSize);
fprintf('Number of batches: %d\n\n', numBatches);

%% ==================== 第一遍：统计全局最大值 ====================
fprintf('Pass 1: computing global maxima...\n');

maxParam = initialize_max_param();

for b = 1:numBatches

    fprintf('Pass 1 batch %d/%d\n', b, numBatches);

    [startIdx, endIdx] = get_batch_range( ...
        b, batchSize, numSamples);

    reflBatch = reflectivity_filtered(startIdx:endIdx, :)';

    for i = 1:numLight

        light = lightsource_interp(:, i);
        refl_light = reflBatch .* light;

        RGB = refl_light' * sen_norm;
        XYZ = refl_light' * xyz_norm;

        maxParam = update_max_param(maxParam, RGB, XYZ);

    end

end

fprintf('\nGlobal RGB max: R=%f, G=%f, B=%f\n', ...
    maxParam.R, maxParam.G, maxParam.B);

fprintf('Global XYZ max: X=%f, Y=%f, Z=%f\n\n', ...
    maxParam.X, maxParam.Y, maxParam.Z);

%% ==================== 第二遍：生成并保存训练数据 ====================
fprintf('Pass 2: generating dataset...\n');

for b = 1:numBatches

    fprintf('Pass 2 batch %d/%d\n', b, numBatches);

    [startIdx, endIdx] = get_batch_range( ...
        b, batchSize, numSamples);

    reflBatch = reflectivity_filtered(startIdx:endIdx, :)';

    nBatch = endIdx - startIdx + 1;

    Input = zeros(nBatch * numLight, 3 + alphaDim, 'single');
    Output = zeros(nBatch * numLight, 3, 'single');

    for i = 1:numLight

        light = lightsource_interp(:, i);
        refl_light = reflBatch .* light;

        RGB = refl_light' * sen_norm;
        XYZ = refl_light' * xyz_norm;

        RGB(:, 1) = RGB(:, 1) ./ maxParam.R;
        RGB(:, 2) = RGB(:, 2) ./ maxParam.G;
        RGB(:, 3) = RGB(:, 3) ./ maxParam.B;

        XYZ(:, 1) = XYZ(:, 1) ./ maxParam.X;
        XYZ(:, 2) = XYZ(:, 2) ./ maxParam.Y;
        XYZ(:, 3) = XYZ(:, 3) ./ maxParam.Z;

        rows = (i - 1) * nBatch + (1:nBatch);

        alpha_feature = repmat(alpha_all(:, i)', nBatch, 1);

        Input(rows, :) = single([RGB, alpha_feature]);
        Output(rows, :) = single(XYZ);

    end

    inputFile = fullfile(inputFolder, ...
        sprintf('INPUT_batch_%d_%d.mat', startIdx, endIdx));

    outputFile = fullfile(outputFolder, ...
        sprintf('OUTPUT_batch_%d_%d.mat', startIdx, endIdx));

    save(inputFile, 'Input', '-v7.3');
    save(outputFile, 'Output', '-v7.3');

    fprintf('Saved Input : %s\n', inputFile);
    fprintf('Saved Output: %s\n', outputFile);

end

%% ==================== 保存归一化参数和元信息 ====================
normParam = struct();

normParam.R_max = maxParam.R;
normParam.G_max = maxParam.G;
normParam.B_max = maxParam.B;

normParam.X_max = maxParam.X;
normParam.Y_max = maxParam.Y;
normParam.Z_max = maxParam.Z;

normParam.sen_norm_param = sen_norm_param;
normParam.xyz_norm_param = xyz_norm_param;

metadata = struct();

metadata.description = ...
    'Dataset for neural network color mapping: [RGB + illuminant alpha features] -> XYZ.';

metadata.note = ...
    'Reflectance inputs use historical 5 nm data: reflectivity_unique_5nm.mat. CSS and XYZ are 1 nm data interpolated to 5 nm.';

metadata.input_format = ...
    '[R, G, B, alpha_1, alpha_2, ..., alpha_8]';

metadata.output_format = ...
    '[X, Y, Z]';

metadata.projectRoot = projectRoot;

metadata.css_files = {rFile, gFile, bFile};
metadata.xyz_file = xyzFile;
metadata.reflectivity_file = reflectivityFile;
metadata.light_file = lightFile;
metadata.channel_file = channelFile;

metadata.wavelength_original = wl_old;
metadata.wavelength_generated = wl_new;

metadata.Tcp = Tcp;
metadata.step = step;
metadata.methodSPD = methodSPD;

metadata.incandescent_idx = incandescent_idx;
metadata.led_idx = led_idx;

metadata.numLight = numLight;
metadata.alphaDim = alphaDim;

metadata.batchSize = batchSize;
metadata.numSamplesOriginal = size(reflectivity_all, 1);
metadata.numSamplesFiltered = size(reflectivity_filtered, 1);
metadata.numBatches = numBatches;

metadata.generated_at = datestr(now);

save(fullfile(resultRoot, 'normParam.mat'), 'normParam');
save(fullfile(resultRoot, 'dataset_metadata.mat'), 'metadata');

fprintf('\nDataset generation completed.\n');
fprintf('Input folder:\n%s\n', inputFolder);
fprintf('Output folder:\n%s\n', outputFolder);
fprintf('Metadata folder:\n%s\n', resultRoot);

toc;

%% ==================== 本地函数 ====================

function X_norm = normalize_columns_01(X)

    X_min = min(X, [], 1);
    X_max = max(X, [], 1);

    denominator = X_max - X_min;
    denominator(denominator == 0) = 1;

    X_norm = (X - X_min) ./ denominator;

end

function [X_norm, param] = normalize_matrix_01(X)

    param.min = min(X(:));
    param.max = max(X(:));

    denominator = param.max - param.min;

    if denominator == 0
        denominator = 1;
    end

    X_norm = (X - param.min) ./ denominator;

end

function maxParam = initialize_max_param()

    maxParam.R = 0;
    maxParam.G = 0;
    maxParam.B = 0;

    maxParam.X = 0;
    maxParam.Y = 0;
    maxParam.Z = 0;

end

function maxParam = update_max_param(maxParam, RGB, XYZ)

    maxParam.R = max(maxParam.R, max(RGB(:, 1)));
    maxParam.G = max(maxParam.G, max(RGB(:, 2)));
    maxParam.B = max(maxParam.B, max(RGB(:, 3)));

    maxParam.X = max(maxParam.X, max(XYZ(:, 1)));
    maxParam.Y = max(maxParam.Y, max(XYZ(:, 2)));
    maxParam.Z = max(maxParam.Z, max(XYZ(:, 3)));

end

function [startIdx, endIdx] = get_batch_range(batchIndex, batchSize, numSamples)

    startIdx = (batchIndex - 1) * batchSize + 1;
    endIdx = min(batchIndex * batchSize, numSamples);

end