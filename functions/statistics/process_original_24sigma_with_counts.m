function [data_filtered, nan_coordinates, non_nan_counts] = ...
    process_original_24sigma_with_counts(data_filtered, cycle)
%PROCESS_ORIGINAL_24SIGMA_WITH_COUNTS
%
% 功能：
%   对重复测量数据进行 ±2.4σ 迭代异常值筛选
%
% 输入：
%   data_filtered  - N×301 数据矩阵
%                    (例如9×301的9nm重复测量数据)
%
%   cycle          - 迭代次数
%                    推荐：10
%
% 输出：
%   data_filtered  - 筛选后的数据（异常值置为NaN）
%
%   nan_coordinates
%                    被筛除点坐标
%                    [row, col]
%
%   non_nan_counts
%                    每个波长剩余有效点数量
%                    1×301

    nan_coordinates = [];

    [num_rows, num_cols] = size(data_filtered);

    for iter = 1:cycle

        % 当前均值
        data_mean = nanmean(data_filtered, 1);

        % 当前标准差
        data_std = nanstd(data_filtered, 0, 1);

        % ±2.4σ范围
        upper_limit = data_mean + 2.4 .* data_std;
        lower_limit = data_mean - 2.4 .* data_std;

        temp_nan_coordinates = [];

        for i = 1:num_rows
            for j = 1:num_cols

                if isnan(data_filtered(i,j))
                    continue;
                end

                if data_filtered(i,j) > upper_limit(j) || ...
                   data_filtered(i,j) < lower_limit(j)

                    data_filtered(i,j) = NaN;

                    temp_nan_coordinates = ...
                        [temp_nan_coordinates; i, j];

                end

            end
        end

        nan_coordinates = ...
            [nan_coordinates; temp_nan_coordinates];

    end

    % 去除重复坐标
    if ~isempty(nan_coordinates)
        nan_coordinates = unique(nan_coordinates, 'rows');
    end

    % 每个波长剩余有效点数
    non_nan_counts = sum(~isnan(data_filtered), 1);

end