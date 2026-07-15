function [mean_r_array, mean_g_array, mean_b_array] = process_images_partcoordinate(imgFolder)
    % 读取光谱文件夹中的数据并处理
    load('r_dark_channel.mat');
    load('g_dark_channel.mat');
    load('b_dark_channel.mat');
    
    % 图像尺寸
    imgx = 4770;
    imgy = 3178;

    % 获取所有图像文件
    imgFiles = dir(fullfile(imgFolder, 'IMG_*.CR2'));  % 获取所有图片文件
    
    % 初始化输出数组
    mean_r_array = zeros(1, length(imgFiles));
    mean_g_array = zeros(1, length(imgFiles)); 
    mean_b_array = zeros(1, length(imgFiles));

    %加载坏点坐标
    load('bad_points_part_r_coordinate.mat', 'bad_points_r_part');
    load('bad_points_part_g_coordinate.mat', 'bad_points_g_part');
    load('bad_points_part_b_coordinate.mat', 'bad_points_b_part');

    % 循环处理每一张图像
    for i = 1:length(imgFiles)
        % 获取当前图像文件名
        imgFile = fullfile(imgFolder, imgFiles(i).name);
        
        % 读取图像数据
        dc = readraw;
        im = imread(dc, imgFile, '-D -j -W -T -4');
        
        % 对红色通道进行处理
        rDat = im(1:2:imgy, 1:2:imgx);
        rDat = double(rDat);
        rDat_part = rDat(795 - 150:795 + 150, 1193 - 200:1193 + 200);
        rDat_part = rDat_part - r_dark_channel;

        % 修复红色通道中的坏点
        rDat_part = remove_bad_points(rDat_part, bad_points_r_part);
        % 计算红色通道的均值
        mean_r_array(i) = mean(rDat_part(:)); 

        % 对蓝色通道进行处理
        [bX, bY] = meshgrid(1:2:imgx, 1:imgy);
        bX(1:2:imgy, :) = bX(1:2:imgy, :) + 1;
        bDat = im(2:2:imgy, 2:2:imgx);
        bDat = double(bDat);
        bDat_part = bDat(795 - 150:795 + 150, 1193 - 200:1193 + 200);
        bDat_part = bDat_part - b_dark_channel;

        % 修复蓝色通道中的坏点
        bDat_part = remove_bad_points(bDat_part, bad_points_b_part);
        
        % 计算蓝色通道的均值
        mean_b_array(i) = mean(bDat_part(:)); 

        % 对绿色通道进行处理
        gDat = im(sub2ind([imgy, imgx], bY, bX));
        gDat = double(gDat);
        gDat_part = gDat(1589 - 150:1589 + 150, 1193 - 200:1193 + 200);
        gDat_part = gDat_part - g_dark_channel;

        % 修复绿色通道中的坏点
        gDat_part = remove_bad_points(gDat_part, bad_points_g_part);
        
        % 计算绿色通道的均值
        mean_g_array(i) = mean(gDat_part(:));  
    end
end

function corrected_dat = remove_bad_points(dat_part, bad_points)
    % 修复图像中的坏点，坏点用邻域均值替代
    for k = 1:size(bad_points, 1)
        x = bad_points(k, 1);
        y = bad_points(k, 2);
        if x > 0 && x <= size(dat_part, 2) && y > 0 && y <= size(dat_part, 1)
            row_start = max(1, x - 2);
            row_end = min(size(dat_part, 1), x + 2);
            col_start = max(1, y - 2);
            col_end = min(size(dat_part, 2), y + 2);
            neighborhood = dat_part(row_start:row_end, col_start:col_end);
            neighborhood(neighborhood == dat_part(x, y)) = NaN;
            dat_part(x, y) = mean(neighborhood(~isnan(neighborhood)));
        end
    end
    corrected_dat = dat_part;
end
