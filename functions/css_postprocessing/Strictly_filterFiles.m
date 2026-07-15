function [bin_sp_allnm] = Strictly_filterFiles(bin_sp_r_Flnm_allnm, bin_sp_g_Flnm_allnm, bin_sp_b_Flnm_allnm)
    
    % 获取行数
    numRows = 301;
    % 初始化过滤后的数组
    bin_sp_allnm = cell(numRows, 1);  
    % 对每一行进行处理
    for row = 1:numRows
        % 获取当前行的文件名集合
        r_files = bin_sp_r_Flnm_allnm(row, :);
        g_files = bin_sp_g_Flnm_allnm(row, :);
        b_files = bin_sp_b_Flnm_allnm(row, :);
        
        % 去除 "0" 代表无效路径的部分
        r_files = r_files(r_files ~= "0");
        g_files = g_files(g_files ~= "0");
        b_files = b_files(b_files ~= "0");

        % 找到这三者的交集
        common_files = intersect(intersect(r_files, g_files), b_files);
        
        % 将交集保留在每个数组中
        bin_sp_allnm{row} = common_files;
    end
end
