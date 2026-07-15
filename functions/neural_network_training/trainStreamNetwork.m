function [trainedNet, trainHistory, valHistory] = trainStreamNetwork( ...
    dlnet, trainIdx, inputFiles, outputFiles, ...
    inputFolder, outputFolder, useGPU, params, allValX, allValY, checkpointFolder)

if ~exist(checkpointFolder, 'dir')
    mkdir(checkpointFolder);
end

trainHistory.lossX = [];
trainHistory.lossY = [];
trainHistory.lossZ = [];
trainHistory.iter  = [];

valHistory.mseX = [];
valHistory.mseY = [];
valHistory.mseZ = [];
valHistory.epoch = [];

trailingAvg = [];
trailingAvgSq = [];
iterGlobal = 0;
globalEpoch = 0;

fprintf('\n开始流式训练。\n');

for big = 1:params.bigRounds

    fprintf('\n===== 大轮次 %d/%d =====\n', big, params.bigRounds);

    for epoch = 1:params.maxEpochs

        globalEpoch = globalEpoch + 1;

        fprintf('\n--- Global Epoch %d ---\n', globalEpoch);

        shuffledBatchIdx = trainIdx(randperm(numel(trainIdx)));

        for fileOrder = 1:numel(shuffledBatchIdx)

            idxBatch = shuffledBatchIdx(fileOrder);

            fprintf('处理文件 %d/%d：%s\n', ...
                fileOrder, numel(shuffledBatchIdx), inputFiles(idxBatch).name);

            S_in = load(fullfile(inputFolder, inputFiles(idxBatch).name), 'Input');
            S_out = load(fullfile(outputFolder, outputFiles(idxBatch).name), 'Output');

            X = single(S_in.Input);
            Y = single(S_out.Output);

            N = size(X, 1);
            idxShuffle = randperm(N);

            X = X(idxShuffle, :);
            Y = Y(idxShuffle, :);

            numIterations = ceil(N / params.miniBatchSz);

            for iter = 1:numIterations

                iterGlobal = iterGlobal + 1;

                batchStart = (iter - 1) * params.miniBatchSz + 1;
                batchEnd = min(iter * params.miniBatchSz, N);

                dlX = dlarray(X(batchStart:batchEnd, :)', 'CB');
                dlY = dlarray(Y(batchStart:batchEnd, :)', 'CB');

                if useGPU
                    dlX = gpuArray(dlX);
                    dlY = gpuArray(dlY);
                end

                if iterGlobal < params.warmupIters
                    lrNow = params.learnRateBase * iterGlobal / params.warmupIters;
                else
                    lrNow = params.learnRateBase * ...
                        params.decayRate ^ floor(iterGlobal / params.decayStep);
                end

                [gradients, lossPerChannel] = dlfeval(@modelGradients, dlnet, dlX, dlY);

                [dlnet, trailingAvg, trailingAvgSq] = adamupdate( ...
                    dlnet, gradients, trailingAvg, trailingAvgSq, iterGlobal, lrNow);

                trainHistory.lossX(end+1) = double(gather(extractdata(lossPerChannel(1))));
                trainHistory.lossY(end+1) = double(gather(extractdata(lossPerChannel(2))));
                trainHistory.lossZ(end+1) = double(gather(extractdata(lossPerChannel(3))));
                trainHistory.iter(end+1)  = iterGlobal;

            end
        end

        [mseX, mseY, mseZ] = validateNetwork(dlnet, allValX, allValY, useGPU);

        valHistory.mseX(end+1) = mseX;
        valHistory.mseY(end+1) = mseY;
        valHistory.mseZ(end+1) = mseZ;
        valHistory.epoch(end+1) = globalEpoch;

        checkpointFile = fullfile(checkpointFolder, ...
            sprintf('trained_stage_epoch_%03d.mat', globalEpoch));

        save(checkpointFile, ...
            'dlnet', ...
            'trailingAvg', ...
            'trailingAvgSq', ...
            'globalEpoch', ...
            'iterGlobal', ...
            'trainHistory', ...
            'valHistory', ...
            '-v7.3');

        fprintf('Epoch %d 保存完成，验证 MSE = [%.6e %.6e %.6e]\n', ...
            globalEpoch, mseX, mseY, mseZ);

    end
end

trainedNet = dlnet;

end

function [mseX, mseY, mseZ] = validateNetwork(dlnet, allValX, allValY, useGPU)

valBatchSz = 2000000;
Nval = size(allValX, 1);
numValBatches = ceil(Nval / valBatchSz);

sqErrSum = zeros(1, 3);

for vb = 1:numValBatches

    startIdx = (vb - 1) * valBatchSz + 1;
    endIdx = min(vb * valBatchSz, Nval);

    dlValX = dlarray(single(allValX(startIdx:endIdx, :)'), 'CB');

    if useGPU
        dlValX = gpuArray(dlValX);
    end

    dlYPred = forward(dlnet, dlValX);
    YPred = gather(extractdata(dlYPred))';

    sqErrSum = sqErrSum + sum((YPred - allValY(startIdx:endIdx, :)).^2, 1);

end

mse = sqErrSum / Nval;

mseX = mse(1);
mseY = mse(2);
mseZ = mse(3);

end