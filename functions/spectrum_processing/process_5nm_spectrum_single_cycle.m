function [dataMatrix_x, dataMatrix_y, integral_values] = ...
    process_5nm_spectrum_single_cycle(folderPath, numFiles)

    filePrefix = 'sp';

    dataMatrix_x = zeros(numFiles, 81);
    dataMatrix_y = zeros(numFiles, 81);
    integral_values = zeros(1, numFiles);

    for i = 0:numFiles-1

        filename = fullfile(folderPath, sprintf('%s%d', filePrefix, i));

        fid = fopen(filename, 'r');

        if fid == -1
            error('无法打开光谱文件：%s', filename);
        end

        FormatString = repmat('%f ', 1, 2);
        spectrum_raw_data = cell2mat(textscan(fid, FormatString, 'HeaderLines', 39));
        fclose(fid);

        spectrum_data_x = spectrum_raw_data(:, 1);
        spectrum_data_y = spectrum_raw_data(:, 2);

        dataMatrix_x(i+1, :) = spectrum_data_x;
        dataMatrix_y(i+1, :) = spectrum_data_y;

        integral_values(i+1) = trapz(spectrum_data_x, spectrum_data_y);
    end
end