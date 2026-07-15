%% ==================== 辅助函数 ====================
% function [gradients, loss] = modelGradients(dlnet, dlX, dlY)
%     dlYPred = forward(dlnet, dlX);
%     loss = mse(dlYPred, dlY); % 均方误差
%     gradients = dlgradient(loss, dlnet.Learnables);
% end

function [gradients, lossPerChannel] = modelGradients(dlnet, dlX, dlY)
    dlYPred = forward(dlnet, dlX);   % dlYPred: [3 × batchSize]

    % 按通道计算 MSE
    diff = dlYPred - dlY;            % [3 × batchSize]
    lossPerChannel = mean(diff.^2, 2);  % [3 × 1], 每行对应 X, Y, Z

    % 总 loss 用于梯度计算（可以是三个通道 MSE 平均，也可以自定义权重）
    loss = mean(lossPerChannel);     

    gradients = dlgradient(loss, dlnet.Learnables);
end
