clc;
clear;
close all;
tic;

%% =========================================================
% build_reflectivity_unique_5nm.m
%
% 功能：
%   对历史 5 nm 反射率块 Ref5_10_block1_5nm.mat 进行
%   PCA降维 + 流式阈值去重，生成神经网络训练使用的
%   reflectivity_unique_5nm.mat。
%
% 输入：
%   data/reflectance/interpolated/Ref5_10_block1_5nm.mat
%
% 变量：
%   data_new : N × 61
%
% 输出：
%   data/reflectance/final/reflectivity_unique_5nm.mat
%
% 变量：
%   reflectivity_unique : M × 61
%% =========================================================

%% 项目路径
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

%% 输入输出路径
inputFolder = fullfile(projectRoot, ...
    'data', ...
    'reflectance', ...
    'interpolated');

outputFolder = fullfile(projectRoot, ...
    'data', ...
    'reflectance', ...
    'final');

if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

inputFile = fullfile(inputFolder, ...
    'Ref5_10_block1_5nm.mat');

outputFile = fullfile(outputFolder, ...
    'reflectivity_unique_5nm.mat');

if ~exist(inputFile, 'file')
    error('未找到输入文件：%s', inputFile);
end

%% ============= 数据加载 ============
fprintf('加载输入文件：\n%s\n', inputFile);

load(inputFile, 'data_new');

reflectivity_all = data_new;

clear data_new;

N = size(reflectivity_all, 1);
L = size(reflectivity_all, 2);

fprintf('原始反射率样本数: %d\n', N);
fprintf('反射率维度: %d × %d\n', N, L);

if L ~= 61
    error('Ref5_10_block1_5nm.mat 应为 N×61，当前为 %d×%d。', N, L);
end

%% ============= 参数设置 ============
pcaDim    = 10;
blockSize = 50000;
tol       = 0.02;
gpuThresh = 5e7;

useGPU = canUseGPU();

fprintf('PCA维度: %d\n', pcaDim);
fprintf('分块大小: %d\n', blockSize);
fprintf('PCA空间距离阈值: %.4f\n', tol);
fprintf('GPU可用状态: %d\n', useGPU);

%% ============= PCA ============
fprintf('\n执行 PCA（%d 维）...\n', pcaDim);

[coeff, score, ~, ~, explained, mu] = pca( ...
    reflectivity_all, ...
    'NumComponents', pcaDim);

score = single(score);

fprintf('PCA完成，前 %d 主成分累计解释方差 %.2f%%\n', ...
    pcaDim, sum(explained(1:pcaDim)));

%% ============= 流式去重 ============
numBlocks = ceil(N / blockSize);

fprintf('分成 %d 个块处理，每块 %d 条。\n', ...
    numBlocks, blockSize);

rep_scores = [];
rep_idx = [];

for b = 1:numBlocks

    fprintf('\n--- 块 %d/%d ---\n', b, numBlocks);

    sIdx = (b - 1) * blockSize + 1;
    eIdx = min(b * blockSize, N);

    curIdx = sIdx:eIdx;
    blockScore = score(curIdx, :);

    %% 首块初始化代表集合
    if isempty(rep_scores)

        keepMaskBlock = true(size(blockScore, 1), 1);

        tree_block = createns(blockScore, 'NSMethod', 'kdtree');

        for i = 1:size(blockScore, 1)

            if ~keepMaskBlock(i)
                continue;
            end

            nbrs = rangesearch(tree_block, blockScore(i, :), tol);
            nbrs = nbrs{1};

            nbrs(nbrs <= i) = [];

            keepMaskBlock(nbrs) = false;

        end

        kept_local_idx = find(keepMaskBlock);

        rep_scores = blockScore(kept_local_idx, :);
        rep_idx = curIdx(kept_local_idx)';

        clear tree_block;

        fprintf('首块保留 %d 个代表。\n', numel(kept_local_idx));

        continue;

    end

    %% 当前块与已有代表集合比较
    numReps = size(rep_scores, 1);
    bSize = size(blockScore, 1);

    fprintf('当前代表数 %d，本块样本 %d\n', numReps, bSize);

    useGpuPdist2 = useGPU && ...
        (double(bSize) * double(numReps) < gpuThresh);

    if useGpuPdist2

        block_gpu = gpuArray(single(blockScore));
        reps_gpu = gpuArray(single(rep_scores));

        D = pdist2(block_gpu, reps_gpu, 'euclidean');

        minD = min(gather(D), [], 2);

        isUnique = (minD > tol);

        clear block_gpu reps_gpu D minD;

    else

        tree_rep = createns(rep_scores, 'NSMethod', 'kdtree');

        nbrs = rangesearch(tree_rep, blockScore, tol);

        isUnique = false(bSize, 1);

        for i = 1:bSize
            if isempty(nbrs{i})
                isUnique(i) = true;
            end
        end

        clear tree_rep nbrs;

    end

    %% 当前块内部候选去重
    newCandidatesIdx = find(isUnique);

    fprintf('相对于已有代表，本块候选数 %d\n', ...
        numel(newCandidatesIdx));

    if isempty(newCandidatesIdx)
        continue;
    end

    newCandidates = blockScore(newCandidatesIdx, :);

    tree_new = createns(newCandidates, 'NSMethod', 'kdtree');

    keepMaskNew = true(size(newCandidates, 1), 1);

    for i2 = 1:size(newCandidates, 1)

        if ~keepMaskNew(i2)
            continue;
        end

        nbrs2 = rangesearch(tree_new, newCandidates(i2, :), tol);
        nbrs2 = nbrs2{1};

        nbrs2(nbrs2 <= i2) = [];

        keepMaskNew(nbrs2) = false;

    end

    keptLocalNew = find(keepMaskNew);

    clear tree_new;

    rep_scores = [rep_scores; newCandidates(keptLocalNew, :)];
    rep_idx = [rep_idx; curIdx(newCandidatesIdx(keptLocalNew))'];

    fprintf('本块新增代表 %d，当前代表总数 %d\n', ...
        numel(keptLocalNew), size(rep_scores, 1));

end

%% ============= 输出结果 ============
uniqueIdx = rep_idx;

reflectivity_unique = reflectivity_all(uniqueIdx, :);

fprintf('\n最终保留样本数: %d\n', numel(uniqueIdx));
fprintf('最终 reflectivity_unique 尺寸: %d × %d\n', ...
    size(reflectivity_unique, 1), size(reflectivity_unique, 2));

%% ============= 保存结果 ============
wl_reflectance = (400:5:700)';

save(outputFile, ...
    'reflectivity_unique', ...
    'uniqueIdx', ...
    'inputFile', ...
    'wl_reflectance', ...
    'pcaDim', ...
    'blockSize', ...
    'tol', ...
    'gpuThresh', ...
    'coeff', ...
    'mu', ...
    'explained', ...
    '-v7.3');

fprintf('\nreflectivity_unique_5nm 已保存至：\n%s\n', outputFile);

toc;