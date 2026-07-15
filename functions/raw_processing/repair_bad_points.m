function data_part = repair_bad_points(data_part, bad_points, radius)

    for k = 1:size(bad_points, 1)

        x = bad_points(k, 1);
        y = bad_points(k, 2);

        if x > 0 && x <= size(data_part, 1) && y > 0 && y <= size(data_part, 2)

            row_start = max(1, x - radius);
            row_end = min(size(data_part, 1), x + radius);
            col_start = max(1, y - radius);
            col_end = min(size(data_part, 2), y + radius);

            neighborhood = data_part(row_start:row_end, col_start:col_end);
            center_value = data_part(x, y);

            neighborhood(neighborhood == center_value) = NaN;

            data_part(x, y) = mean(neighborhood(~isnan(neighborhood)));
        end
    end
end