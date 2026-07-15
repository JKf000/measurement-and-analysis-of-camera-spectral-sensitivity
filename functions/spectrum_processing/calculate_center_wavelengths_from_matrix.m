function center_wavelengths = calculate_center_wavelengths_from_matrix(dataMatrix_x, dataMatrix_y)

    numFiles = size(dataMatrix_x, 1);
    center_wavelengths = zeros(numFiles, 1);

    for i = 1:numFiles

        original_x = dataMatrix_x(i, :);
        original_y = dataMatrix_y(i, :);

        total_integral = trapz(original_x, original_y);
        half_integral = total_integral / 2;

        cumulative_integral = cumsum(original_y) * (original_x(2) - original_x(1));
        idx = find(cumulative_integral >= half_integral, 1);

        if ~isempty(idx) && idx > 1
            x1 = original_x(idx - 1);
            x2 = original_x(idx);
            y1 = cumulative_integral(idx - 1);
            y2 = cumulative_integral(idx);

            center_wavelengths(i) = x1 + ...
                (half_integral - y1) * (x2 - x1) / (y2 - y1);
        else
            center_wavelengths(i) = NaN;
        end
    end
end