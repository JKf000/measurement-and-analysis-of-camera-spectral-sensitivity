function [allValX, allValY] = loadValidationSet(valIdx, inputFiles, outputFiles, inputFolder, outputFolder, normParam)
    allValX = [];
    allValY = [];
    for idx = valIdx
        S_in  = load(fullfile(inputFolder, inputFiles(idx).name));
        S_out = load(fullfile(outputFolder, outputFiles(idx).name));
        Xv = double(S_in.Input);
        Yv = double(S_out.Output);
        if ~isempty(normParam)
            Yv(:,1) = Yv(:,1)/normParam.X_max;
            Yv(:,2) = Yv(:,2)/normParam.Y_max;
            Yv(:,3) = Yv(:,3)/normParam.Z_max;
        end
        allValX = [allValX; Xv];
        allValY = [allValY; Yv];
    end
    fprintf('验证集样本数：%d\n', size(allValX,1));
end
