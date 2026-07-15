function [alldata, allnm] = filter_values(alldata, allnm, alldata_avg, alldata_std)
    % alldata: 301x40 数组，每行是该波长的数值
    % allnm: 301x40 数组，存储对应的文件名
    % alldata_avg: 301x1 数组，存储每行的平均值
    % alldata_std: 301x1 数组，存储每行的标准差
    % 返回更新后的 alldata 和 allnm

    % 遍历每一行
    for i = 1:301
        for j = 1:size(alldata, 2)
            % 计算每个元素的上下界
            lower_bound = alldata_avg(i) - 2.4 * alldata_std(i);
            upper_bound = alldata_avg(i) + 2.4 * alldata_std(i);
            
            % 判断该元素是否在区间内
            if alldata(i, j) < lower_bound || alldata(i, j) > upper_bound
                % 不在范围内，设置为0
                alldata(i, j) = 0;
                allnm(i, j) = 0; % 对应的文件名位置也设为0
            end
        end
    end
end


