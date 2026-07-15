function [testPred_all, YPred_restore_all, Y_restore_all, ...
    mseTest_norm_all, mseTest_orig_all] = evaluateTestSet( ...
    checkpointFolder, testIdx, inputFiles, outputFiles, ...
    inputFolder, outputFolder, normParam, useGPU)

netFiles = dir(fullfile(checkpointFolder, 'trained_stage_epoch_*.mat'));

if isempty(netFiles)
    error('未找到 trained_stage_epoch_*.mat。');
end

netFiles = sort_checkpoint_files(netFiles);

lastNetFile = netFiles(end);

fprintf('测试最后一个网络：%s\n', lastNetFile.name);

load(fullfile(lastNetFile.folder, lastNetFile.name), 'dlnet');

numTestFiles = numel(testIdx);

testPred_all = cell(1, numTestFiles);
YPred_restore_all = cell(1, numTestFiles);
Y_restore_all = cell(1, numTestFiles);

mseTest_norm_all = zeros(1, numTestFiles, 3);
mseTest_orig_all = zeros(1, numTestFiles, 3);

scaleVec = [normParam.X_max, normParam.Y_max, normParam.Z_max];

for i = 1:numTestFiles

    idx = testIdx(i);

    S_in = load(fullfile(inputFolder, inputFiles(idx).name), 'Input');
    S_out = load(fullfile(outputFolder, outputFiles(idx).name), 'Output');

    X = single(S_in.Input);
    Y = single(S_out.Output);

    dlX = dlarray(X', 'CB');

    if useGPU
        dlX = gpuArray(dlX);
    end

    dlYPred = forward(dlnet, dlX);

    YPred_norm = gather(extractdata(dlYPred))';

    testPred_all{i} = YPred_norm;

    diffNorm = YPred_norm - Y;
    mseTest_norm_all(1, i, :) = mean(diffNorm.^2, 1);

    YPred_restore = YPred_norm .* scaleVec;
    Y_restore = Y .* scaleVec;

    mseTest_orig_all(1, i, :) = mean((YPred_restore - Y_restore).^2, 1);

    YPred_restore_all{i} = YPred_restore;
    Y_restore_all{i} = Y_restore;

end

fprintf('测试集评估完成。\n');

end

function files = sort_checkpoint_files(files)

names = {files.name};
epochNum = zeros(numel(names), 1);

for i = 1:numel(names)
    token = regexp(names{i}, 'epoch_(\d+)', 'tokens', 'once');
    if isempty(token)
        epochNum(i) = i;
    else
        epochNum(i) = str2double(token{1});
    end
end

[~, order] = sort(epochNum);
files = files(order);

end