function [processed_wavelengths, processed_intensities] = process_spectral_data(expanded_bin_sp_allnm)
%PROCESS_SPECTRAL_DATA 处理光谱文件并生成按波长排序的光谱数据
%
% 输入:
%   expanded_bin_sp_allnm - 一个 cell 数组，每行包含文件名，每行代表同一类别
%
% 输出:
%   processed_wavelengths  - 一个二维数组，存储排序后的波长 (NaN 填充)
%   processed_intensities  - 一个二维数组，存储累加平均后的光谱数据 (NaN 填充)

    % 初始化变量
    all_wavelengths = {};
    all_intensities = {};

    % 遍历每行（每个类别）
    for row = 1:size(expanded_bin_sp_allnm, 1)
        % 获取当前行的文件名列表，去除占位字符 '0'
        file_names = expanded_bin_sp_allnm(row, :);
        file_names = file_names(file_names ~= '0');
        
        % 存储当前行的光谱数据
        row_wavelengths = [];
        row_intensities = [];
        
        for file_idx = 1:length(file_names)
            file_name = file_names{file_idx};
            
            % 读取光谱数据
            fid = fopen(file_name, 'r');
            FormatString = repmat('%f ', 1, 2);
            spectrum_raw_data = cell2mat(textscan(fid, FormatString, 'HeaderLines', 39));
            fclose(fid);

            wavelength_data = spectrum_raw_data(:, 1); % 横坐标
            intensity_data = spectrum_raw_data(:, 2);  % 光谱数据
            
            % 合并数据
            row_wavelengths = [row_wavelengths; wavelength_data];
            row_intensities = [row_intensities; intensity_data];
        end
        
        % 将当前行的结果保存到全局变量
        all_wavelengths{row} = row_wavelengths;
        all_intensities{row} = row_intensities;
    end

    % 获取所有行中的最大长度，用于初始化数组
    max_length = max(cellfun(@length, all_wavelengths));
    num_rows = size(expanded_bin_sp_allnm, 1);
    
    % 初始化结果变量
    processed_wavelengths = NaN(num_rows, max_length);
    processed_intensities = NaN(num_rows, max_length);

    % 遍历每行，处理数据
    for col = 1:num_rows
        % 获取当前列的光谱数据
        col_wavelengths = all_wavelengths{col};
        col_intensities = all_intensities{col};
        
        % 创建一个新的结构来存储每个 wavelength 对应的累加强度
        [unique_wavelengths, ~, idx] = unique(col_wavelengths);
        sum_intensities = accumarray(idx, col_intensities, [], @mean);
        
        % 将结果按横坐标排序
        [sorted_wavelengths, sort_idx] = sort(unique_wavelengths);
        sorted_intensities = sum_intensities(sort_idx);

        % 获取当前列的长度
        current_length = length(sorted_wavelengths);
        
        % 保存处理后的结果
        processed_wavelengths(col, 1:current_length) = sorted_wavelengths;
        processed_intensities(col, 1:current_length) = sorted_intensities;
    end
end
