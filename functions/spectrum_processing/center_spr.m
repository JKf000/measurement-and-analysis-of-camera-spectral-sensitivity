% function center_wavelengths=center_spr(dataMatrix_x,dataMatrix_y)
% center_wavelengths = zeros(301, 1);
% for i = 1:301
%     original_x = dataMatrix_x(i, :);
%     original_y = dataMatrix_y(i, :);
%     cumulative_integral = cumsum(original_y) * (original_x(2) - original_x(1)); 
%     center_wavelengths(i)=interp1(cumulative_integral,original_x,cumulative_integral(end)/2 ,"linear");
% 
% end
% end
function center_wavelength = center_spr(mean_data_x, mean_data_y)

    mean_data_x = mean_data_x(:);
    mean_data_y = mean_data_y(:);

    if numel(mean_data_x) < 2 || numel(mean_data_y) < 2
        center_wavelength = NaN;
        return;
    end

    cumulative_integral = cumsum(mean_data_y) * (mean_data_x(2) - mean_data_x(1));

    center_wavelength = interp1( ...
        cumulative_integral, ...
        mean_data_x, ...
        cumulative_integral(end) / 2, ...
        'linear');

end