function [deltaE_76_all, deltaE_CAM02_all] = calculateColorDifference(YPred_restore_all, Y_restore_all)
% calculateColorDifference 计算多个网络、多组测试文件的色差（CIE76 & CAM02-UCS）
%
% 输入：
%   YPred_restore_all - cell(numNetworks, numTestFiles)，预测反归一化值 [N×3]
%   Y_restore_all     - cell(numNetworks, numTestFiles)，真实反归一化值 [N×3]
%
% 输出：
%   deltaE_76_all      - cell(numNetworks, numTestFiles)，CIE76 ΔE
%   deltaE_CAM02_all   - cell(numNetworks, numTestFiles)，CAM02-UCS ΔE

if ~exist('XYZ2Lab','file') || ~exist('CIE_whitepoint','file')
    warning('未找到所需函数，色差计算被跳过。');
    deltaE_76_all = [];
    deltaE_CAM02_all = [];
    return;
end

% 固定白点 D65
White_76 = [95.047, 100.000, 108.883];

[numNetworks, numTestFiles] = size(YPred_restore_all);
deltaE_76_all     = cell(numNetworks, numTestFiles);
deltaE_CAM02_all  = cell(numNetworks, numTestFiles);

for n = 1:numNetworks
    for i = 1:numTestFiles
        Y_pred = YPred_restore_all{n,i};
        Y_true = Y_restore_all{n,i};
        N_samples = size(Y_true,1);

        % --------- CIE76 (逐样本计算) ---------
        deltaE76 = zeros(N_samples,1);
        for j = 1:N_samples
            Lab_real = XYZ2Lab(Y_true(j,:), White_76);
            Lab_pred = XYZ2Lab(Y_pred(j,:), White_76);
            deltaE76(j) = norm(Lab_real - Lab_pred);
        end
        deltaE_76_all{n,i} = deltaE76;

% --------- CAM02-UCS ---------
        try
            % 用真实值和预测值的 Y 通道共同确定缩放尺度
            scale = max([Y_true(:,2); Y_pred(:,2)]);
            if scale <= 0
                error('Y 通道最大值非正，无法进行 CAM02 归一化。');
            end

            Y_true_n = Y_true / scale;
            Y_pred_n = Y_pred / scale;

            % 仅处理负值，不做上限截断
            Y_true_n(Y_true_n < 0) = 0;
            Y_pred_n(Y_pred_n < 0) = 0;

            % 白点归一化到 Y = 1
            wp_cam = CIE_whitepoint('D65');
            wp_cam = wp_cam / wp_cam(2);

            % CAM02 参数
            prm = CIECAM02_parameters(wp_cam, 20, 64/pi/5, 'average');
            prmUCS = CAM02UCS_parameters();

            % XYZ -> CIECAM02
            cam_real = CIEXYZ_to_CIECAM02(Y_true_n, prm);
            cam_pred = CIEXYZ_to_CIECAM02(Y_pred_n, prm);

            % CIECAM02 -> CAM02-UCS
            Jab_r = CIECAM02_to_CAM02UCS(cam_real, prmUCS, true);
            Jab_p = CIECAM02_to_CAM02UCS(cam_pred, prmUCS, true);

            % 色差
            deltaE_CAM02_all{n,i} = sqrt(sum((Jab_r - Jab_p).^2, 2));

        catch ME
            warning('CAM02-UCS 色差计算失败 (网络 %d, 文件 %d): %s', n, i, ME.message);
            deltaE_CAM02_all{n,i} = NaN(N_samples,1);
        end

    end
end
end


%原本CAM02色差计算模型
% % --------- CAM02-UCS (向量化) ---------
%         try
%             Ymax_cam = max(Y_true(:));
%             Y_true_n = min(max(Y_true ./ Ymax_cam, 0), 1);
%             Y_pred_n = min(max(Y_pred ./ Ymax_cam, 0), 1);
% 
%             wp_cam = CIE_whitepoint('D65');
%             prm = CIECAM02_parameters(wp_cam, 20, 64/pi/5, 'average');
%             prmUCS = CAM02UCS_parameters();
% 
%             cam_real = CIEXYZ_to_CIECAM02(Y_true_n, prm);
%             cam_pred = CIEXYZ_to_CIECAM02(Y_pred_n, prm);
% 
%             Jab_r = CIECAM02_to_CAM02UCS(cam_real, prmUCS, true);
%             Jab_p = CIECAM02_to_CAM02UCS(cam_pred, prmUCS, true);
% 
%             deltaE_CAM02_all{n,i} = sqrt(sum((Jab_r - Jab_p).^2, 2));
%         catch
%             warning('CAM02-UCS 色差计算失败 (网络 %d, 文件 %d)', n, i);
%             deltaE_CAM02_all{n,i} = NaN(N_samples,1);
%         end