function [spectrum_data_avg, spectrum_axia_avg] = process_spectrum(folderPath, Number_cycle)
    % 获取文件夹中的所有光谱文件（文件名以 sp 开头，不含后缀）
    fileList = dir(fullfile(folderPath, 'sp*'));  % 获取所有以 sp 开头的文件
    
    % 提取文件名中的数字部分，并按数字排序
    fileNumbers = arrayfun(@(x) sscanf(x.name, 'sp%d'), fileList);  % 提取文件名中的数字
    [~, sortedIdx] = sort(fileNumbers);  % 对文件编号排序
    fileList = fileList(sortedIdx);  % 根据排序的索引重排文件列表
    
    % 预分配结果矩阵（每四个文件为一组）
    numFiles = numel(fileList);

    if mod(numFiles, Number_cycle) ~= 0
    error('光谱文件数量 %d 不能被分组数量 %d 整除。', numFiles, Number_cycle);
    end
    
    numGroups = numFiles / Number_cycle;  % 假设文件数量是4的倍数
    
    % 存储每一组光谱数据
    spectrum_data_all = cell(numGroups, 1);
    spectrum_axia_all = cell(numGroups, 1);
    
    for i = 1:numGroups
        groupData = [];
        groupaxia = [];
        
        % 每组包含 Number_cycle 个文件
        for j = 1:Number_cycle
            % 计算当前文件的索引，确保从第一个文件开始
            fileIdx = (i - 1) * Number_cycle + j;  % 这里的fileIdx从1开始
            
            % 确保文件索引在有效范围内
            if fileIdx <= numFiles
                spectrumFile = fullfile(folderPath, fileList(fileIdx).name);
                
                % 打开文件并读取数据
                fid = fopen(spectrumFile, 'r');
                if fid == -1
                    error('无法打开文件: %s', spectrumFile); % 如果文件无法打开，抛出错误
                end
                FormatString = repmat('%f ', 1, 2);
                spectrum_raw_data = cell2mat(textscan(fid, FormatString, 'HeaderLines', 39));
                fclose(fid);
                
                % 提取 y 数据并合并到 groupData
                spectrum_data_y = spectrum_raw_data(:, 2);
                spectrum_data_x = spectrum_raw_data(:, 1);
                groupaxia = [groupaxia spectrum_data_x];
                groupData = [groupData spectrum_data_y];
            end
        end
        
        % 将每一组数据存储
        spectrum_data_all{i} = groupData;
        spectrum_axia_all{i} = groupaxia;
    end
    
    % 计算每行数据的平均值（按列平均）
    spectrum_data_avg = cellfun(@(x) mean(x, 2), spectrum_data_all, 'UniformOutput', false);
    spectrum_axia_avg = cellfun(@(x) mean(x, 2), spectrum_axia_all, 'UniformOutput', false);
end
%示例文件:同文件夹下的 spectrum_process.m
