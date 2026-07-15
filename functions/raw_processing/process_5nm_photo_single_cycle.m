function [rDat_processed_data, gDat_processed_data, bDat_processed_data] = ...
    process_5nm_photo_single_cycle(input_folder, calibrationFolder, numFiles)

    image_files = dir(fullfile(input_folder, '*.CR2'));

    if numel(image_files) ~= numFiles
        error('图像数量错误：%s 中有 %d 张CR2，但应为 %d 张。', ...
              input_folder, numel(image_files), numFiles);
    end

    load(fullfile(calibrationFolder, 'bad_points_part_r_coordinate.mat'), 'bad_points_r_part');
    load(fullfile(calibrationFolder, 'bad_points_part_g_coordinate.mat'), 'bad_points_g_part');
    load(fullfile(calibrationFolder, 'bad_points_part_b_coordinate.mat'), 'bad_points_b_part');

    load(fullfile(calibrationFolder, 'r_dark_channel.mat'), 'r_dark_channel');
    load(fullfile(calibrationFolder, 'g_dark_channel.mat'), 'g_dark_channel');
    load(fullfile(calibrationFolder, 'b_dark_channel.mat'), 'b_dark_channel');

    scan_radius = 2;

    imgx = 4770;
    imgy = 3178;

    dc = readraw;

    crop_size_x = 200;
    crop_size_y = 150;
    crop_center_x = 1193;
    crop_center_y_r = 795;
    crop_center_y_g = 1589;

    rDat_processed_data = zeros(1, numFiles);
    gDat_processed_data = zeros(1, numFiles);
    bDat_processed_data = zeros(1, numFiles);

    for i = 1:numFiles

        image_path = fullfile(input_folder, image_files(i).name);
        im = imread(dc, image_path, '-D -j -W -T -4');

        rDat = double(im(1:2:imgy, 1:2:imgx));
        rDat_part = rDat(crop_center_y_r - crop_size_y : crop_center_y_r + crop_size_y, ...
                         crop_center_x - crop_size_x : crop_center_x + crop_size_x);

        rDat_part = repair_bad_points(rDat_part, bad_points_r_part, scan_radius);
        rDat_part = rDat_part - r_dark_channel;
        rDat_processed_data(i) = mean(rDat_part(:));

        [bX, bY] = meshgrid(1:2:imgx, 1:imgy);
        bX(1:2:imgy, :) = bX(1:2:imgy, :) + 1;
        gDat = double(im(sub2ind([imgy, imgx], bY, bX)));

        gDat_part = gDat(crop_center_y_g - crop_size_y : crop_center_y_g + crop_size_y, ...
                         crop_center_x - crop_size_x : crop_center_x + crop_size_x);

        gDat_part = repair_bad_points(gDat_part, bad_points_g_part, scan_radius);
        gDat_part = gDat_part - g_dark_channel;
        gDat_processed_data(i) = mean(gDat_part(:));

        bDat = double(im(2:2:imgy, 2:2:imgx));
        bDat_part = bDat(crop_center_y_r - crop_size_y : crop_center_y_r + crop_size_y, ...
                         crop_center_x - crop_size_x : crop_center_x + crop_size_x);

        bDat_part = repair_bad_points(bDat_part, bad_points_b_part, scan_radius);
        bDat_part = bDat_part - b_dark_channel;
        bDat_processed_data(i) = mean(bDat_part(:));
    end
end