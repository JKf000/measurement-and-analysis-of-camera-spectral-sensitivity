clc;
clear;
close all;
tic;

%% =========================================================
% main_train_network.m
%
% 功能：
%   读取 INPUT / OUTPUT 数据集
%   构建网络并流式训练
%   保存阶段模型
%   测试并计算色差
%% =========================================================

%% ==================== 项目路径 ====================
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

fprintf('Project root:\n%s\n\n', projectRoot);

%% ==================== 添加函数路径 ====================
addpath(genpath(fullfile(projectRoot, 'functions')));
rehash toolboxcache;

fprintf('Function check:\n');
fprintf('initializeTrainingDataset : %s\n', which('initializeTrainingDataset'));
fprintf('createNetwork             : %s\n', which('createNetwork'));
fprintf('modelGradients            : %s\n', which('modelGradients'));
fprintf('trainStreamNetwork        : %s\n', which('trainStreamNetwork'));
fprintf('loadValidationSet         : %s\n', which('loadValidationSet'));
fprintf('plotTrainingProgress      : %s\n', which('plotTrainingProgress'));
fprintf('evaluateTestSet           : %s\n', which('evaluateTestSet'));
fprintf('calculateColorDifference  : %s\n\n', which('calculateColorDifference'));

if isempty(which('initializeTrainingDataset'))
    error('未找到 initializeTrainingDataset.m，请检查 functions/neural_network_training 路径。');
end

%% ==================== 数据路径 ====================
datasetRoot = fullfile(projectRoot, ...
    'results', ...
    'neural_network_dataset');

inputFolder = fullfile(datasetRoot, 'INPUT');
outputFolder = fullfile(datasetRoot, 'OUTPUT');

if ~exist(inputFolder, 'dir')
    error('未找到 INPUT 文件夹：%s', inputFolder);
end

if ~exist(outputFolder, 'dir')
    error('未找到 OUTPUT 文件夹：%s', outputFolder);
end

%% ==================== 训练结果路径 ====================
trainingRoot = fullfile(projectRoot, ...
    'results', ...
    'neural_network_training');

checkpointFolder = fullfile(trainingRoot, 'checkpoints');
figureFolder = fullfile(trainingRoot, 'figures');
evaluationFolder = fullfile(trainingRoot, 'evaluation');

if ~exist(trainingRoot, 'dir')
    mkdir(trainingRoot);
end

if ~exist(checkpointFolder, 'dir')
    mkdir(checkpointFolder);
end

if ~exist(figureFolder, 'dir')
    mkdir(figureFolder);
end

if ~exist(evaluationFolder, 'dir')
    mkdir(evaluationFolder);
end

%% ==================== 数据划分配置 ====================
valFraction = 0.01;
numTest = 3;

[inputFiles, outputFiles, ...
 trainIdx, valIdx, testIdx, ...
 normParam, useGPU] = ...
    initializeTrainingDataset( ...
        inputFolder, ...
        outputFolder, ...
        valFraction, ...
        numTest);

%% ==================== 网络配置 ====================
inputSize = 11;
outputSize = 3;

dlnet = createNetwork(inputSize, outputSize);

%% ==================== 训练参数 ====================
params = struct();

params.bigRounds = 10;
params.maxEpochs = 10;
params.miniBatchSz = 65536;
params.learnRateBase = 1e-3;
params.validationFraction = valFraction;
params.warmupIters = 2000;
params.decayRate = 0.98;
params.decayStep = 5000;

%% ==================== 验证集加载 ====================
fprintf('\n加载验证集...\n');

[allValX, allValY] = loadValidationSet( ...
    valIdx, ...
    inputFiles, ...
    outputFiles, ...
    inputFolder, ...
    outputFolder, ...
    normParam);

fprintf('验证集尺寸：%d × %d\n', ...
    size(allValX, 1), ...
    size(allValX, 2));

%% ==================== 流式训练 ====================
fprintf('\n开始训练...\n');

[trainedNet, trainHistory, valHistory] = ...
    trainStreamNetwork( ...
        dlnet, ...
        trainIdx, ...
        inputFiles, ...
        outputFiles, ...
        inputFolder, ...
        outputFolder, ...
        useGPU, ...
        params, ...
        allValX, ...
        allValY, ...
        checkpointFolder);

%% ==================== 保存最终网络与训练历史 ====================
save(fullfile(trainingRoot, 'final_trained_network.mat'), ...
    'trainedNet', ...
    'params', ...
    'trainIdx', ...
    'valIdx', ...
    'testIdx', ...
    'normParam', ...
    '-v7.3');

save(fullfile(trainingRoot, 'training_history.mat'), ...
    'trainHistory', ...
    'valHistory', ...
    'params', ...
    'trainIdx', ...
    'valIdx', ...
    'testIdx', ...
    '-v7.3');

fprintf('\n训练历史与最终网络已保存。\n');

%% ==================== 绘制训练曲线 ====================
fig = figure;

plotTrainingProgress_Thesis(trainHistory);

fig = gcf;

saveas(fig, fullfile(figureFolder, 'training_curve.png'));
savefig(fig, fullfile(figureFolder, 'training_curve.fig'));

close(fig);

fprintf('训练曲线已保存。\n');

%% ==================== 测试集评估 ====================
fprintf('\n开始测试集评估...\n');

[testPred_all, ...
 YPred_restore_all, ...
 Y_restore_all, ...
 mseTest_norm_all, ...
 mseTest_orig_all] = ...
    evaluateTestSet( ...
        checkpointFolder, ...
        testIdx, ...
        inputFiles, ...
        outputFiles, ...
        inputFolder, ...
        outputFolder, ...
        normParam, ...
        useGPU);

%% ==================== 色差计算 ====================
fprintf('\n计算色差...\n');

[deltaE_76_all, deltaE_CAM02_all] = ...
    calculateColorDifference( ...
        YPred_restore_all, ...
        Y_restore_all);

%% ==================== 保存评估结果 ====================
save(fullfile(evaluationFolder, 'evaluation_results.mat'), ...
    'testIdx', ...
    'testPred_all', ...
    'YPred_restore_all', ...
    'Y_restore_all', ...
    'mseTest_norm_all', ...
    'mseTest_orig_all', ...
    'deltaE_76_all', ...
    'deltaE_CAM02_all', ...
    '-v7.3');

fprintf('\n评估结果已保存。\n');

%% ==================== 输出统计结果 ====================
mseXYZ = squeeze(mean(mseTest_orig_all, 2));

fprintf('\n========== 测试结果 ==========\n');

fprintf('XYZ MSE:\n');
fprintf('X: %.6e\n', mseXYZ(1));
fprintf('Y: %.6e\n', mseXYZ(2));
fprintf('Z: %.6e\n', mseXYZ(3));

if ~isempty(deltaE_76_all)

    deltaE76 = cell2mat(deltaE_76_all(:));

    fprintf('\nΔE76:\n');
    fprintf('Mean   : %.4f\n', mean(deltaE76));
    fprintf('Median : %.4f\n', median(deltaE76));
    fprintf('95%%    : %.4f\n', prctile(deltaE76, 95));

end

if ~isempty(deltaE_CAM02_all)

    deltaECAM02 = cell2mat(deltaE_CAM02_all(:));
    deltaECAM02 = deltaECAM02(~isnan(deltaECAM02));

    fprintf('\nΔE CAM02-UCS:\n');
    fprintf('Mean   : %.4f\n', mean(deltaECAM02));
    fprintf('Median : %.4f\n', median(deltaECAM02));
    fprintf('95%%    : %.4f\n', prctile(deltaECAM02, 95));

end

fprintf('\n训练完成。\n');
fprintf('\n模型检查点目录：\n%s\n', checkpointFolder);
fprintf('\n训练结果目录：\n%s\n', trainingRoot);

toc;