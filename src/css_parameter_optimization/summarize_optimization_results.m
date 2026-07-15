clc;
clear;
close all;

%% 汇总 LD优化 与 回代误差优化 参数结果
% 本程序不重新计算CSS，只读取已有优化结果，并从误差曲线中提取：
% 1. 最小误差参数 min
% 2. 平台/拐点参数 elbow
% 3. 建议使用参数 selected，默认采用 elbow

%% 项目路径
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

optimizationRoot = fullfile(projectRoot, ...
    'results', ...
    'css_parameter_optimization');

outputFile = fullfile(optimizationRoot, ...
    'optimization_summary_with_elbow.xlsx');

datasetList = {'5nm', '9nm', '12nm'};

criterionList = { ...
    'by_ld', ...
    'by_back_projection'};

criterionNameList = { ...
    'LD', ...
    'Back Projection'};

%% 拐点判据
threshold = 0.01;     % 连续改善小于1%
stable_count = 3;     % 连续3次认为进入平台
rbf_tolerance = 0.02; % RBF选择最小误差2%以内的低复杂度点

%% 初始化表
Dataset = {};
Criterion = {};
Method = {};
ParameterName = {};
MinimumParameterValue = [];
MinimumError = [];
ElbowParameterValue = [];
ElbowError = [];
SelectedParameterValue = [];
SelectedError = [];
SelectedBasis = {};

%% 遍历结果
for c = 1:numel(criterionList)

    criterionFolderName = criterionList{c};
    criterionDisplayName = criterionNameList{c};

    for d = 1:numel(datasetList)

        datasetName = datasetList{d};

        if strcmp(criterionFolderName, 'by_ld')

   
            % LD结果直接放在根目录下
   
            resultFolder = fullfile(optimizationRoot, datasetName);

   
            resultFile = fullfile(resultFolder, ...
                ['css_parameter_optimization_by_ld_' datasetName '.mat']);

        else
            % 回代误差结果放在子目录中
            resultFolder = fullfile(optimizationRoot, ...
                'by_back_projection', ...
                datasetName);

            resultFile = fullfile(resultFolder, ...
                ['css_parameter_optimization_by_back_projection_' datasetName '.mat']);

        end

        if strcmp(criterionFolderName, 'by_ld')

            resultFile = fullfile(resultFolder, ...
                ['css_parameter_optimization_by_ld_' datasetName '.mat']);

        else

            resultFile = fullfile(resultFolder, ...
                ['css_parameter_optimization_by_back_projection_' datasetName '.mat']);

        end

        if ~exist(resultFile, 'file')
            warning('未找到文件：%s', resultFile);
            continue;
        end

        data = load(resultFile, 'opt_result');

        if ~isfield(data, 'opt_result')
            warning('文件中未找到 opt_result：%s', resultFile);
            continue;
        end

        opt_result = data.opt_result;
        methodNames = fieldnames(opt_result);

        for m = 1:numel(methodNames)

            method = methodNames{m};
            R = opt_result.(method);

            switch method

                case 'svd'
                    paramList = get_field_safe(R, {'N_list', 'svd_N_list'});
                    err = R.error_record;

                    [minParam, minErr, elbowParam, elbowErr] = ...
                        summarize_1d(paramList, err, threshold, stable_count);

                    [Dataset, Criterion, Method, ParameterName, ...
                     MinimumParameterValue, MinimumError, ...
                     ElbowParameterValue, ElbowError, ...
                     SelectedParameterValue, SelectedError, SelectedBasis] = ...
                        add_row(Dataset, Criterion, Method, ParameterName, ...
                        MinimumParameterValue, MinimumError, ...
                        ElbowParameterValue, ElbowError, ...
                        SelectedParameterValue, SelectedError, SelectedBasis, ...
                        datasetName, criterionDisplayName, method, ...
                        'N', minParam, minErr, elbowParam, elbowErr);

                case 'tikhonov'
                    paramList = R.lambda_list;
                    err = R.error_record;

                    [minParam, minErr, elbowParam, elbowErr] = ...
                        summarize_1d(paramList, err, threshold, stable_count);

                    [Dataset, Criterion, Method, ParameterName, ...
                     MinimumParameterValue, MinimumError, ...
                     ElbowParameterValue, ElbowError, ...
                     SelectedParameterValue, SelectedError, SelectedBasis] = ...
                        add_row(Dataset, Criterion, Method, ParameterName, ...
                        MinimumParameterValue, MinimumError, ...
                        ElbowParameterValue, ElbowError, ...
                        SelectedParameterValue, SelectedError, SelectedBasis, ...
                        datasetName, criterionDisplayName, method, ...
                        'lambda', minParam, minErr, elbowParam, elbowErr);

                case 'tikhonov2'
                    paramList = R.lambda_list;
                    err = R.error_record;

                    [minParam, minErr, elbowParam, elbowErr] = ...
                        summarize_1d(paramList, err, threshold, stable_count);

                    [Dataset, Criterion, Method, ParameterName, ...
                     MinimumParameterValue, MinimumError, ...
                     ElbowParameterValue, ElbowError, ...
                     SelectedParameterValue, SelectedError, SelectedBasis] = ...
                        add_row(Dataset, Criterion, Method, ParameterName, ...
                        MinimumParameterValue, MinimumError, ...
                        ElbowParameterValue, ElbowError, ...
                        SelectedParameterValue, SelectedError, SelectedBasis, ...
                        datasetName, criterionDisplayName, method, ...
                        'lambda', minParam, minErr, elbowParam, elbowErr);

                case 'quadprog'
                    paramList = R.gamma_list;
                    err = R.error_record;

                    [minParam, minErr, elbowParam, elbowErr] = ...
                        summarize_1d(paramList, err, threshold, stable_count);

                    [Dataset, Criterion, Method, ParameterName, ...
                     MinimumParameterValue, MinimumError, ...
                     ElbowParameterValue, ElbowError, ...
                     SelectedParameterValue, SelectedError, SelectedBasis] = ...
                        add_row(Dataset, Criterion, Method, ParameterName, ...
                        MinimumParameterValue, MinimumError, ...
                        ElbowParameterValue, ElbowError, ...
                        SelectedParameterValue, SelectedError, SelectedBasis, ...
                        datasetName, criterionDisplayName, method, ...
                        'gamma', minParam, minErr, elbowParam, elbowErr);

                case 'poly'
                    paramList = R.D_list;
                    err = R.error_record;

                    [minParam, minErr, elbowParam, elbowErr] = ...
                        summarize_1d(paramList, err, threshold, stable_count);

                    [Dataset, Criterion, Method, ParameterName, ...
                     MinimumParameterValue, MinimumError, ...
                     ElbowParameterValue, ElbowError, ...
                     SelectedParameterValue, SelectedError, SelectedBasis] = ...
                        add_row(Dataset, Criterion, Method, ParameterName, ...
                        MinimumParameterValue, MinimumError, ...
                        ElbowParameterValue, ElbowError, ...
                        SelectedParameterValue, SelectedError, SelectedBasis, ...
                        datasetName, criterionDisplayName, method, ...
                        'D', minParam, minErr, elbowParam, elbowErr);

                case 'fourier'
                    paramList = R.D_list;
                    err = R.error_record;

                    [minParam, minErr, elbowParam, elbowErr] = ...
                        summarize_1d(paramList, err, threshold, stable_count);

                    [Dataset, Criterion, Method, ParameterName, ...
                     MinimumParameterValue, MinimumError, ...
                     ElbowParameterValue, ElbowError, ...
                     SelectedParameterValue, SelectedError, SelectedBasis] = ...
                        add_row(Dataset, Criterion, Method, ParameterName, ...
                        MinimumParameterValue, MinimumError, ...
                        ElbowParameterValue, ElbowError, ...
                        SelectedParameterValue, SelectedError, SelectedBasis, ...
                        datasetName, criterionDisplayName, method, ...
                        'D', minParam, minErr, elbowParam, elbowErr);

                case {'radial', 'rbf'}
                    [minD, minSigma, minErr, elbowD, elbowSigma, elbowErr] = ...
                        summarize_rbf(R.D_list, R.sigma_list, R.error_matrix, rbf_tolerance);

                    [Dataset, Criterion, Method, ParameterName, ...
                     MinimumParameterValue, MinimumError, ...
                     ElbowParameterValue, ElbowError, ...
                     SelectedParameterValue, SelectedError, SelectedBasis] = ...
                        add_row(Dataset, Criterion, Method, ParameterName, ...
                        MinimumParameterValue, MinimumError, ...
                        ElbowParameterValue, ElbowError, ...
                        SelectedParameterValue, SelectedError, SelectedBasis, ...
                        datasetName, criterionDisplayName, method, ...
                        'D', minD, minErr, elbowD, elbowErr);

                    [Dataset, Criterion, Method, ParameterName, ...
                     MinimumParameterValue, MinimumError, ...
                     ElbowParameterValue, ElbowError, ...
                     SelectedParameterValue, SelectedError, SelectedBasis] = ...
                        add_row(Dataset, Criterion, Method, ParameterName, ...
                        MinimumParameterValue, MinimumError, ...
                        ElbowParameterValue, ElbowError, ...
                        SelectedParameterValue, SelectedError, SelectedBasis, ...
                        datasetName, criterionDisplayName, method, ...
                        'sigma', minSigma, minErr, elbowSigma, elbowErr);

                otherwise
                    warning('未识别方法：%s', method);

            end

        end

    end

end

%% 生成表格
summaryTable = table( ...
    Dataset(:), ...
    Criterion(:), ...
    Method(:), ...
    ParameterName(:), ...
    MinimumParameterValue(:), ...
    MinimumError(:), ...
    ElbowParameterValue(:), ...
    ElbowError(:), ...
    SelectedParameterValue(:), ...
    SelectedError(:), ...
    SelectedBasis(:), ...
    'VariableNames', { ...
    'Dataset', ...
    'Criterion', ...
    'Method', ...
    'ParameterName', ...
    'MinimumParameterValue', ...
    'MinimumError', ...
    'ElbowParameterValue', ...
    'ElbowError', ...
    'SelectedParameterValue', ...
    'SelectedError', ...
    'SelectedBasis'});

summaryTable = sortrows(summaryTable, ...
    {'Dataset', 'Method', 'Criterion', 'ParameterName'});

if exist(outputFile, 'file')
    delete(outputFile);
end

writetable(summaryTable, outputFile, ...
    'Sheet', 'All_Parameters');

%% 每个数据集单独sheet
for d = 1:numel(datasetList)

    datasetName = datasetList{d};

    T = summaryTable(strcmp(summaryTable.Dataset, datasetName), :);

    writetable(T, outputFile, ...
        'Sheet', datasetName);

end

fprintf('汇总完成：\n%s\n', outputFile);

%% ==================== 本地函数 ====================

function value = get_field_safe(S, fieldNames)

    value = [];

    for i = 1:numel(fieldNames)
        if isfield(S, fieldNames{i})
            value = S.(fieldNames{i});
            return;
        end
    end

    error('未找到指定字段');

end

function [minParam, minErr, elbowParam, elbowErr] = ...
    summarize_1d(paramList, errorRecord, threshold, stableCount)

    paramList = paramList(:);
    errorRecord = errorRecord(:);

    [minErr, minIdx] = min(errorRecord);
    minParam = paramList(minIdx);

    elbowIdx = find_stable_elbow(errorRecord, threshold, stableCount);

    elbowParam = paramList(elbowIdx);
    elbowErr = errorRecord(elbowIdx);

end

function idx = find_stable_elbow(errorRecord, threshold, stableCount)

    errorRecord = errorRecord(:);

    if numel(errorRecord) <= stableCount + 1
        [~, idx] = min(errorRecord);
        return;
    end

    improve = errorRecord(1:end-1) - errorRecord(2:end);
    relativeImprove = improve ./ max(abs(errorRecord(1:end-1)), eps);

    stableFlag = relativeImprove < threshold;

    idx = [];

    for i = 1:(numel(stableFlag) - stableCount + 1)
        if all(stableFlag(i:i+stableCount-1))
            idx = i;
            break;
        end
    end

    if isempty(idx)
        [~, idx] = min(errorRecord);
    end

end

function [minD, minSigma, minErr, elbowD, elbowSigma, elbowErr] = ...
    summarize_rbf(DList, sigmaList, errorMatrix, tolerance)

    [minErr, linearIdx] = min(errorMatrix(:));
    [minID, minIS] = ind2sub(size(errorMatrix), linearIdx);

    minD = DList(minID);
    minSigma = sigmaList(minIS);

    thresholdErr = minErr * (1 + tolerance);

    candidateMask = errorMatrix <= thresholdErr;
    candidateIdx = find(candidateMask);

    selectedID = minID;
    selectedIS = minIS;
    bestScore = inf;

    for k = 1:numel(candidateIdx)

        [iD, iS] = ind2sub(size(errorMatrix), candidateIdx(k));

        DScore = (DList(iD) - min(DList)) / ...
                 max(max(DList) - min(DList), eps);

        sigmaScore = (sigmaList(iS) - min(sigmaList)) / ...
                     max(max(sigmaList) - min(sigmaList), eps);

        complexityScore = DScore + sigmaScore;

        if complexityScore < bestScore
            bestScore = complexityScore;
            selectedID = iD;
            selectedIS = iS;
        end

    end

    elbowD = DList(selectedID);
    elbowSigma = sigmaList(selectedIS);
    elbowErr = errorMatrix(selectedID, selectedIS);

end

function [Dataset, Criterion, Method, ParameterName, ...
          MinimumParameterValue, MinimumError, ...
          ElbowParameterValue, ElbowError, ...
          SelectedParameterValue, SelectedError, SelectedBasis] = ...
    add_row(Dataset, Criterion, Method, ParameterName, ...
            MinimumParameterValue, MinimumError, ...
            ElbowParameterValue, ElbowError, ...
            SelectedParameterValue, SelectedError, SelectedBasis, ...
            datasetName, criterionName, methodName, paramName, ...
            minParam, minErr, elbowParam, elbowErr)

    Dataset{end+1,1} = datasetName;
    Criterion{end+1,1} = criterionName;
    Method{end+1,1} = methodName;
    ParameterName{end+1,1} = paramName;

    MinimumParameterValue(end+1,1) = minParam;
    MinimumError(end+1,1) = minErr;

    ElbowParameterValue(end+1,1) = elbowParam;
    ElbowError(end+1,1) = elbowErr;

    SelectedParameterValue(end+1,1) = elbowParam;
    SelectedError(end+1,1) = elbowErr;
    SelectedBasis{end+1,1} = 'elbow';

end