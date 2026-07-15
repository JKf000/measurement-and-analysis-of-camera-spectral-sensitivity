function alldata_std = find_std(alldata)
    % bin_r_Flnm_alldata: 301x40 数组
    % bin_r_Flnm_alldata_std: 301x1 数组，每行的标准差（忽略0）
    % 初始化结果数组
    alldata_std = zeros(301, 1);
    % 对每一行进行操作
    for i = 1:301
        % 找到当前行中非零的元素
        non_zero_values = alldata(i, alldata(i, :) ~= 0);
        % 如果该行有非零元素，则计算标准差
        if ~isempty(non_zero_values)
            alldata_std(i) = std(non_zero_values);
        else
            % 如果该行全为零，可以选择赋值为 NaN 或 0，根据需求
            alldata_std(i) = NaN;  % 或者可以赋值为 0
        end
    end
end
