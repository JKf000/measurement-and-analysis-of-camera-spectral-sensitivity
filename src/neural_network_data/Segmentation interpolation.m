clc;
clear;
close all;
tic;

%% =========================================================
% build_reflectance_blocks_5nm.m
%
% 功能：
%   将原始 31 波段反射率数据插值为 61 波段 5 nm 数据，
%   并按历史规则分块保存。
%
% 输入：
%   data/reflectance/source/
%
% 输出：
%   data/reflectance/interpolated/
%
% 注意：
%   本程序只生成 Ref*_block*_5nm.mat，
%   不执行 PCA 去重，
%   不生成 reflectivity_unique.mat。
%% =========================================================

%% 项目路径
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

%% 输入输出路径
sourceFolder = fullfile(projectRoot, ...
    'data', ...
    'reflectance', ...
    'source');

outputFolder = fullfile(projectRoot, ...
    'data', ...
    'reflectance', ...
    'interpolated');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

%% 原始数据文件
sourceFiles = { ...
    'Ref0_5_unique_expand.mat', ...
    'Ref5_10_unique_expand.mat', ...
    'Ref10_20_unique_expand.mat', ...
    'Ref20_30_unique_expand.mat', ...
    'Ref30_40_unique_expand.mat', ...
    'Ref40_50_unique_expand.mat'};

sourceVars = { ...
    'Ref0_5_unique_expand', ...
    'Ref5_10_unique_expand', ...
    'Ref10_20_unique_expand', ...
    'Ref20_30_unique_expand', ...
    'Ref30_40_unique_expand', ...
    'Ref40_50_unique_expand'};

%% 波长设置
wl_old = (400:10:700)';     % 31 × 1
wl_new = (400:5:700)';      % 61 × 1

%% 历史分块设置
blockDefinitions = struct();

blockDefinitions(1).sourceIndex = 1;
blockDefinitions(1).blockRanges = [ ...
    1        3828746; ...
    3828747  7657492; ...
    7657493 11486238; ...
    11486239 inf];
blockDefinitions(1).blockNames = { ...
    'Ref0_5_block1', ...
    'Ref0_5_block2', ...
    'Ref0_5_block3', ...
    'Ref0_5_block4'};

blockDefinitions(2).sourceIndex = 2;
blockDefinitions(2).blockRanges = [ ...
    1       2773450; ...
    2773451 5546900; ...
    5546901 8320350; ...
    8320351 inf];
blockDefinitions(2).blockNames = { ...
    'Ref5_10_block1', ...
    'Ref5_10_block2', ...
    'Ref5_10_block3', ...
    'Ref5_10_block4'};

blockDefinitions(3).sourceIndex = 3;
blockDefinitions(3).blockRanges = [ ...
    1       3510380; ...
    3510381 7020760; ...
    7020761 inf];
blockDefinitions(3).blockNames = { ...
    'Ref10_20_block1', ...
    'Ref10_20_block2', ...
    'Ref10_20_block3'};

blockDefinitions(4).sourceIndex = 4;
blockDefinitions(4).blockRanges = [1 inf];
blockDefinitions(4).blockNames = {'Ref20_30'};

blockDefinitions(5).sourceIndex = 5;
blockDefinitions(5).blockRanges = [1 inf];
blockDefinitions(5).blockNames = {'Ref30_40'};

blockDefinitions(6).sourceIndex = 6;
blockDefinitions(6).blockRanges = [1 inf];
blockDefinitions(6).blockNames = {'Ref40_50'};

%% 插值内部块大小
chunkSize = 1e5;

%% 逐个原始文件处理
for s = 1:numel(sourceFiles)

    sourceFile = fullfile(sourceFolder, sourceFiles{s});

    if ~exist(sourceFile, 'file')
        error('未找到原始反射率文件：%s', sourceFile);
    end

    fprintf('\n========== 加载 %s ==========\n', sourceFiles{s});

    S = load(sourceFile, sourceVars{s});

    if ~isfield(S, sourceVars{s})
        error('文件 %s 中不存在变量 %s。', ...
            sourceFiles{s}, sourceVars{s});
    end

    data_source = S.(sourceVars{s});

    if size(data_source, 2) ~= 31
        error('%s 应为 N×31，当前为 %d×%d。', ...
            sourceVars{s}, size(data_source,1), size(data_source,2));
    end

    nTotal = size(data_source, 1);

    fprintf('原始尺寸：%d × %d\n', size(data_source,1), size(data_source,2));

    %% 找到对应分块定义
    def = blockDefinitions(s);

    for b = 1:size(def.blockRanges, 1)

        startIdx = def.blockRanges(b, 1);
        endIdx = def.blockRanges(b, 2);

        if isinf(endIdx)
            endIdx = nTotal;
        end

        if startIdx > nTotal
            warning('分块起点超过样本数，跳过：%s', def.blockNames{b});
            continue;
        end

        endIdx = min(endIdx, nTotal);

        blockName = def.blockNames{b};

        fprintf('\n正在处理 %s：rows %d-%d\n', ...
            blockName, startIdx, endIdx);

        data_old = data_source(startIdx:endIdx, :);

        nRows = size(data_old, 1);
        data_new = zeros(nRows, length(wl_new), 'single');

        %% 分块插值
        for i = 1:chunkSize:nRows

            idx = i:min(i + chunkSize - 1, nRows);

            data_new(idx, :) = interp1( ...
                single(wl_old), ...
                single(data_old(idx, :))', ...
                single(wl_new), ...
                'linear', ...
                'extrap')';

            fprintf('  插值 rows %d-%d / %d\n', ...
                idx(1), idx(end), nRows);

        end

        outputFile = fullfile(outputFolder, ...
            [blockName '_5nm.mat']);

        save(outputFile, ...
            'data_new', ...
            'wl_old', ...
            'wl_new', ...
            'sourceFile', ...
            'startIdx', ...
            'endIdx', ...
            '-v7.3');

        fprintf('已保存：%s\n', outputFile);
        fprintf('保存尺寸：%d × %d\n', size(data_new,1), size(data_new,2));

        clear data_old data_new;

    end

    clear data_source S;

end

fprintf('\n所有 5 nm 反射率分块生成完成。\n');
toc;