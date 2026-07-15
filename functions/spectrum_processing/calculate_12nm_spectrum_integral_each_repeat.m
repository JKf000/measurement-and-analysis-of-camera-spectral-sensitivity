function spectrum_integral = calculate_12nm_spectrum_integral_each_repeat(folderPath, groupSize)

    fileList = dir(fullfile(folderPath, 'sp*'));

    fileNumbers = arrayfun(@(x) sscanf(x.name, 'sp%d'), fileList);
    [~, sortedIdx] = sort(fileNumbers);
    fileList = fileList(sortedIdx);

    numFiles = numel(fileList);

    if numFiles ~= 301 * groupSize
        error('文件数量错误：%s 中有 %d 个文件，应为 %d 个。', ...
              folderPath, numFiles, 301 * groupSize);
    end

    spectrum_integral = zeros(301, groupSize);

    for wlIdx = 1:301
        for repIdx = 1:groupSize

            fileIdx = (wlIdx - 1) * groupSize + repIdx;
            spectrumFile = fullfile(folderPath, fileList(fileIdx).name);

            fid = fopen(spectrumFile, 'r');

            if fid == -1
                error('无法打开光谱文件：%s', spectrumFile);
            end

            FormatString = repmat('%f ', 1, 2);
            spectrum_raw_data = cell2mat(textscan(fid, FormatString, 'HeaderLines', 39));
            fclose(fid);

            x = spectrum_raw_data(:, 1);
            y = spectrum_raw_data(:, 2);

            spectrum_integral(wlIdx, repIdx) = trapz(x, y);
        end
    end
end