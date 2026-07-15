clc;
clear;
close all;
tic;

%% Vora Value评价：5/9/12 nm不同CSS重建方法对比
% 本程序用于计算不同重建方法在5 nm、9 nm和12 nm数据下的Vora值。
%
% Vora值用于评价重建得到的RGB光谱灵敏度空间与CIE XYZ色度匹配函数空间之间的相似性。
%
% 数值范围通常为0~1：
%   越接近1，说明重建RGB响应空间与XYZ空间越接近；
%   越小，说明二者子空间差异越大。

%% 项目路径
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

%% 输入路径
xyzFile = fullfile(projectRoot, ...
    'data', ...
    'color_matching_functions', ...
    'xyz.mat');

%% 输出路径
resultFolder = fullfile(projectRoot, ...
    'results', ...
    'css_evaluation', ...
    'vora');

figureFolder = fullfile(resultFolder, 'figures');

if ~exist(resultFolder, 'dir')
    mkdir(resultFolder);
end

if ~exist(figureFolder, 'dir')
    mkdir(figureFolder);
end

%% 加载CIE XYZ色度匹配函数
% xyz应为301×3，对应400:1:700 nm
load(xyzFile, 'xyz');

target_wave = (400:1:700)';      % 301×1
source_wave = (380:0.5:720)';    % 681×1

xyz_group = xyz;

%% 数据集与方法
datasetList = {'5nm', '9nm', '12nm'};

% 与前面统一程序中的 css_result 字段保持一致
methodList = { ...
    'pinv', ...
    'svd', ...
    'tikhonov', ...
    'tikhonov2', ...
    'quadprog', ...
    'poly', ...
    'fourier', ...
    'radial', ...
    'pca'};

%% 初始化结果
Dataset = {};
Method = {};
VoraValue = [];

%% 循环计算
for d = 1:numel(datasetList)

    datasetName = datasetList{d};

    cssFile = fullfile(projectRoot, ...
        'results', ...
        'css_reconstruction', ...
        datasetName, ...
        ['css_reconstruction_9methods_' datasetName '.mat']);

    if ~exist(cssFile, 'file')
        warning('未找到CSS结果文件：%s', cssFile);
        continue;
    end

    load(cssFile, 'css_result');

    for m = 1:numel(methodList)

        method = methodList{m};

        if ~isfield(css_result, method)
            warning('%s 中不存在方法：%s', datasetName, method);
            continue;
        end

        r_curve_681 = css_result.(method).r(:);
        g_curve_681 = css_result.(method).g(:);
        b_curve_681 = css_result.(method).b(:);

        % 如果PCA缺失，可能为NaN
        if any(isnan(r_curve_681)) || any(isnan(g_curve_681)) || any(isnan(b_curve_681))
            vora_value = NaN;
        else
            vora_value = calculate_vora_value( ...
                r_curve_681, ...
                g_curve_681, ...
                b_curve_681, ...
                source_wave, ...
                target_wave, ...
                xyz_group);
        end

        Dataset{end+1,1} = datasetName;
        Method{end+1,1} = method;
        VoraValue(end+1,1) = vora_value;

    end

end

%% 生成结果表
Vora_Table = table( ...
    Dataset, ...
    Method, ...
    VoraValue, ...
    'VariableNames', { ...
    'Dataset', ...
    'Method', ...
    'Vora_Value'});

disp(Vora_Table);

%% 保存结果
save(fullfile(resultFolder, 'vora_results_5_9_12nm.mat'), ...
    'Vora_Table', ...
    'datasetList', ...
    'methodList');

writetable(Vora_Table, ...
    fullfile(resultFolder, 'vora_results_5_9_12nm.xlsx'), ...
    'Sheet', 'Vora');

%% 生成矩阵形式，便于画图
Vora_Matrix = NaN(numel(methodList), numel(datasetList));

for m = 1:numel(methodList)

    for d = 1:numel(datasetList)

        idx = strcmp(Vora_Table.Method, methodList{m}) & ...
              strcmp(Vora_Table.Dataset, datasetList{d});

        if any(idx)
            Vora_Matrix(m,d) = Vora_Table.Vora_Value(idx);
        end

    end

end

Vora_Wide_Table = array2table( ...
    Vora_Matrix, ...
    'VariableNames', datasetList, ...
    'RowNames', methodList);

writetable(Vora_Wide_Table, ...
    fullfile(resultFolder, 'vora_results_5_9_12nm.xlsx'), ...
    'Sheet', 'Wide', ...
    'WriteRowNames', true);

%% 绘制柱状图
fig = figure;

bar(Vora_Matrix);

grid on;
xlabel('Method');
ylabel('Vora Value');
title('Vora Value Comparison of CSS Reconstruction Methods');
legend(datasetList, 'Location', 'best');

set(gca, ...
    'XTick', 1:numel(methodList), ...
    'XTickLabel', methodList, ...
    'XTickLabelRotation', 45, ...
    'FontName', 'Times New Roman', ...
    'FontSize', 11);

savefig(fig, fullfile(figureFolder, 'vora_comparison_5_9_12nm.fig'));

exportgraphics(fig, ...
    fullfile(figureFolder, 'vora_comparison_5_9_12nm.png'), ...
    'Resolution', 300);

toc;

%% ================= 本地函数 =================

function vora_value = calculate_vora_value( ...
    r_curve_681, ...
    g_curve_681, ...
    b_curve_681, ...
    source_wave, ...
    target_wave, ...
    xyz_group)

    % 插值到400:1:700 nm
    r_curve_301 = interp1(source_wave, r_curve_681, target_wave, 'linear');
    g_curve_301 = interp1(source_wave, g_curve_681, target_wave, 'linear');
    b_curve_301 = interp1(source_wave, b_curve_681, target_wave, 'linear');

    % 组成301×3灵敏度矩阵
    sen_group = [r_curve_301, g_curve_301, b_curve_301];

    % 正交化得到子空间基
    US = orth(sen_group);
    UQ = orth(xyz_group);

    % Vora Value
    vora_value = trace(UQ' * US * US' * UQ) / 3;

end