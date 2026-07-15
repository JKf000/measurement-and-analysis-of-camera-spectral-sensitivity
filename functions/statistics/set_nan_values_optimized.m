function [b_camera_original] = set_nan_values_optimized(b_nan_coordinates, b_camera_original)
    % 将相应位置设为 NaN
    if ~isempty(b_nan_coordinates)
        b_indices = sub2ind(size(b_camera_original), b_nan_coordinates(:, 1), b_nan_coordinates(:, 2));
        b_camera_original(b_indices) = NaN;
    end
end