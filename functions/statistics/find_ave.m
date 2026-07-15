function alldata_avg = find_ave(alldata)
    % bin_r_Flnm_alldata: 301x40 数组
    % bin_r_Flnm_alldata_avg: 301x1 数组，每行的平均值（忽略0）
    % 初始化结果数组
    alldata_avg = zeros(301, 1);
    % 对每一行进行操作
    for i = 1:301
        % 找到当前行中非零的元素
        non_zero_values = alldata(i, alldata(i, :) ~= 0);
        % 计算平均值(排除0值不计入计算)
        if ~isempty(non_zero_values)
            alldata_avg(i) = mean(non_zero_values);
        else
            % 如果该行全为零，可以选择赋值为 NaN 或 0，根据需求
            alldata_avg(i) = NaN;
        end
    end
end
