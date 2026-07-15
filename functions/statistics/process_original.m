function [r_original, nan_coordinates] = process_original(r_original,cycle)
    nan_coordinates = [];
    [num_rows, num_cols] = size(r_original);
    for iter = 1:cycle
        % 计算 r_original 的平均值
        r_original_ave = nanmean(r_original, 1);
        % 计算 r_original 的标准差
        r_original_std = nanstd(r_original, 0, 1);
        % 计算上下限
        upper_limit = r_original_ave + 2 * r_original_std;
        lower_limit = r_original_ave - 2 * r_original_std;
        % 存储本次迭代中 NaN 元素的临时坐标
        temp_nan_coordinates = [];
        % 遍历 r_original 中的元素
        for i = 1:num_rows
            for j = 1:num_cols
                if r_original(i, j) > upper_limit(1,j) || r_original(i, j) < lower_limit(1,j)
                    % 将超出范围的元素设置为 NaN
                    r_original(i, j) = NaN;
                    % 存储 NaN 元素的坐标
                    temp_nan_coordinates = [temp_nan_coordinates; i, j];
                end
            end
        end
        % 将本次迭代的 NaN 元素坐标添加到总的 nan_coordinates 中
        nan_coordinates = [nan_coordinates; temp_nan_coordinates];
    end
end
