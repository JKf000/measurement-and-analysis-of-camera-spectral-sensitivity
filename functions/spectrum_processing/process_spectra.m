function [integrated_spectrum, all_spectrum_data_x, all_spectrum_data] = process_spectra(folderPath)
    % 获取所有以 sp 开头的文件
    filePattern = fullfile(folderPath, 'sp*');
    spectrumFiles = dir(filePattern);  % 获取文件夹中的所有文件

    % 提取文件名中的数字部分，并按数字排序
    fileNumbers = arrayfun(@(x) sscanf(x.name, 'sp%d'), spectrumFiles);  % 提取文件名中的数字
    [~, sortOrder] = sort(fileNumbers);  % 对文件编号进行排序
    spectrumFiles = spectrumFiles(sortOrder);  % 根据排序的索引重排文件列表

    % 初始化存储光谱数据的变量
    all_spectrum_data = cell(length(spectrumFiles), 1);
    all_spectrum_data_x = cell(length(spectrumFiles), 1);

    % 遍历按数字排序后的文件夹中的所有光谱文件
    for k = 1:length(spectrumFiles)
        % 获取当前文件的路径
        spectrumFile = fullfile(folderPath, spectrumFiles(k).name);
        
        % 读取光谱数据
        fid = fopen(spectrumFile, 'r');
        FormatString = repmat('%f ', 1, 2);
        spectrum_raw_data = cell2mat(textscan(fid, FormatString, 'HeaderLines', 39));
        fclose(fid);
        
        % 提取光谱数据的第二列
        spectrum_data_y = spectrum_raw_data(:, 2);
        spectrum_data_x = spectrum_raw_data(:, 1);
        
        % 存储读取的数据
        all_spectrum_data{k} = spectrum_data_y;
        all_spectrum_data_x{k} = spectrum_data_x;
    end

    % 初始化积分结果数组
    integrated_spectrum = zeros(length(all_spectrum_data), 1);

    % 遍历每个光谱数据并进行积分
    for k = 1:length(all_spectrum_data)
        spectrum_data_y = all_spectrum_data{k};  % 获取当前的光谱数据
        
        % 使用 trapz 进行数值积分，x 轴均匀间隔
        integrated_spectrum(k) = trapz(spectrum_data_y);  % 直接对 y 值进行积分
    end
end

% % 不显示每一个光谱对应位置是否合理，如果需要显示，将以下代码全部取消注释且将45行end删除
% %     绘制所有光谱图
%     figure;
%     hold on;  % 保持当前图像
%     for k = 1:length(all_spectrum_data)
%         spectrum_data_y = all_spectrum_data{k};  % 当前的光谱数据
%         spectrum_data_x = all_spectrum_data_x{k};  % 对应的横坐标
% 
%         plot(spectrum_data_x, spectrum_data_y, 'DisplayName', sprintf('Spectrum %d', k));  % 绘制光谱
%     end
%     hold off;
%     xlabel('Wavelength');  % X轴标签
%     ylabel('Intensity');   % Y轴标签
%     title('Spectra');      % 图标题
% end

