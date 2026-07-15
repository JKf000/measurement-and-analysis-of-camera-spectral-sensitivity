function [inputFiles, outputFiles, trainIdx, valIdx, testIdx, normParam, useGPU] = ...
    initializeTrainingDataset(inputFolder, outputFolder, valFraction, numTest)

if nargin < 3 || isempty(valFraction)
    valFraction = 0.01;
end

if nargin < 4 || isempty(numTest)
    numTest = 3;
end

inputFiles = dir(fullfile(inputFolder, 'INPUT_batch_*.mat'));
outputFiles = dir(fullfile(outputFolder, 'OUTPUT_batch_*.mat'));

inputFiles = sort_batch_files(inputFiles);
outputFiles = sort_batch_files(outputFiles);

numBatches = numel(inputFiles);

if numBatches == 0
    error('未找到 INPUT_batch_*.mat。');
end

if numel(outputFiles) ~= numBatches
    error('INPUT 和 OUTPUT 批次数量不一致。');
end

fprintf('共 %d 批次数据。\n', numBatches);

datasetRoot = fileparts(inputFolder);
normFile = fullfile(datasetRoot, 'normParam.mat');

if ~exist(normFile, 'file')
    normFile = fullfile(outputFolder, 'normParam.mat');
end

if exist(normFile, 'file')
    load(normFile, 'normParam');
    fprintf('加载归一化参数：%s\n', normFile);
else
    error('未找到 normParam.mat。');
end

rng(0);

allIdx = randperm(numBatches);

numVal = max(1, round(valFraction * numBatches));
numTest = min(numTest, numBatches - numVal - 1);

testIdx = allIdx(1:numTest);
valIdx = allIdx(numTest + 1 : numTest + numVal);
trainIdx = allIdx(numTest + numVal + 1 : end);

fprintf('训练批次：%d，验证批次：%d，测试批次：%d\n', ...
    numel(trainIdx), numel(valIdx), numel(testIdx));

useGPU = canUseGPU();

if useGPU
    fprintf('GPU 可用，使用 GPU 训练。\n');
else
    fprintf('未检测到 GPU，使用 CPU 训练。\n');
end

end

function files = sort_batch_files(files)

names = {files.name};
startIdx = zeros(numel(names), 1);

for i = 1:numel(names)
    token = regexp(names{i}, 'batch_(\d+)_(\d+)', 'tokens', 'once');
    if isempty(token)
        startIdx(i) = i;
    else
        startIdx(i) = str2double(token{1});
    end
end

[~, order] = sort(startIdx);
files = files(order);

end