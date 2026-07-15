clc;
clear;
close all;
tic;

%% CSS参数优化：基于回代误差，支持5/9/12 nm
% 优化依据：
%   最小化回代相对误差平方均值
%
% 回代误差定义：
%   error = (A * sensitivity - camera_response) ./ camera_response
%
% 与LD优化区分：
%   LD优化结果保存于：results/css_parameter_optimization/by_ld/
%   回代优化结果保存于：results/css_parameter_optimization/by_back_projection/

%% 路径设置
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

addpath(genpath(fullfile(projectRoot, 'functions')));
addpath(genpath(fullfile(projectRoot, 'third_party', 'regu')));

dataset_list = {'5nm', '9nm', '12nm'};

for d = 1:numel(dataset_list)

    dataset_name = dataset_list{d};

    fprintf('\n==============================\n');
    fprintf('开始处理 %s 数据\n', dataset_name);
    fprintf('==============================\n');

    %% 加载数据
    [A, P] = load_css_dataset(projectRoot, dataset_name);

    wavelength_full = (380:0.5:720)';
    wavelength_show = (400:0.5:700)';
    idx_show = 41:641;

    n = size(A, 2);

    resultFolder = fullfile(projectRoot, ...
        'results', ...
        'css_parameter_optimization', ...
        'by_back_projection', ...
        dataset_name);

    figureFolder = fullfile(resultFolder, 'figures');

    if ~exist(resultFolder, 'dir')
        mkdir(resultFolder);
    end

    if ~exist(figureFolder, 'dir')
        mkdir(figureFolder);
    end

    opt_result = struct();

    %% 1. SVD截断参数优化
    fprintf('优化 SVD...\n');

    [U_svd, S_svd, V_svd] = svd(A, 'econ');

    svd_N_list = 1:301;
    svd_error_record = zeros(length(svd_N_list), 1);
    svd_min_error = inf;

    for i = 1:length(svd_N_list)

        N = svd_N_list(i);

        S_cut = S_svd;
        S_cut(N+1:end, :) = 0;

        css.r = V_svd * pinv(S_cut) * U_svd' * P.R;
        css.g = V_svd * pinv(S_cut) * U_svd' * P.G;
        css.b = V_svd * pinv(S_cut) * U_svd' * P.B;

        mse = evaluate_back_projection(A, P, css);
        svd_error_record(i) = mse;

        if mse < svd_min_error
            svd_min_error = mse;
            svd_best_N = N;
            svd_best_css = css;
        end

    end

    opt_result.svd.best_N = svd_best_N;
    opt_result.svd.min_error = svd_min_error;
    opt_result.svd.N_list = svd_N_list;
    opt_result.svd.error_record = svd_error_record;
    opt_result.svd.css = svd_best_css;

    %% 2. Tikhonov参数优化
    fprintf('优化 Tikhonov...\n');

    [U_regu, s_regu, V_regu] = csvd(A);

    tik_lambda_list = 0.0001:0.0001:0.005;
    tik_error_record = zeros(length(tik_lambda_list), 1);
    tik_min_error = inf;

    for i = 1:length(tik_lambda_list)

        lambda = tik_lambda_list(i);

        css.r = tikhonov(U_regu, s_regu, V_regu, P.R, lambda);
        css.g = tikhonov(U_regu, s_regu, V_regu, P.G, lambda);
        css.b = tikhonov(U_regu, s_regu, V_regu, P.B, lambda);

        mse = evaluate_back_projection(A, P, css);
        tik_error_record(i) = mse;

        if mse < tik_min_error
            tik_min_error = mse;
            tik_best_lambda = lambda;
            tik_best_css = css;
        end

    end

    opt_result.tikhonov.best_lambda = tik_best_lambda;
    opt_result.tikhonov.min_error = tik_min_error;
    opt_result.tikhonov.lambda_list = tik_lambda_list;
    opt_result.tikhonov.error_record = tik_error_record;
    opt_result.tikhonov.css = tik_best_css;

    %% 3. 二阶Tikhonov参数优化
    fprintf('优化二阶 Tikhonov...\n');

    D2 = diag(ones(n-1,1) * (-1), 1) + ...
         diag(ones(n-1,1) * (-1), -1) + ...
         eye(n) * 2;

    D2(1,1) = 1;
    D2(n,n) = 1;

    tik2_lambda_list = 0.0001:0.0001:0.006;
    tik2_error_record = zeros(length(tik2_lambda_list), 1);
    tik2_min_error = inf;

    for i = 1:length(tik2_lambda_list)

        lambda = tik2_lambda_list(i);

        H = A' * A + lambda * (D2' * D2);

        css.r = pinv(H) * A' * P.R;
        css.g = pinv(H) * A' * P.G;
        css.b = pinv(H) * A' * P.B;

        mse = evaluate_back_projection(A, P, css);
        tik2_error_record(i) = mse;

        if mse < tik2_min_error
            tik2_min_error = mse;
            tik2_best_lambda = lambda;
            tik2_best_css = css;
        end

    end

    opt_result.tikhonov2.best_lambda = tik2_best_lambda;
    opt_result.tikhonov2.min_error = tik2_min_error;
    opt_result.tikhonov2.lambda_list = tik2_lambda_list;
    opt_result.tikhonov2.error_record = tik2_error_record;
    opt_result.tikhonov2.css = tik2_best_css;

    %% 4. Quadprog参数优化
    fprintf('优化 Quadprog...\n');

    gamma_list = 0.0001:0.0001:0.002;
    quad_error_record = zeros(length(gamma_list), 1);
    quad_min_error = inf;

    qp_options = optimoptions('quadprog', 'Display', 'off');

    for i = 1:length(gamma_list)

        gamma = gamma_list(i);

        H = 2 * (A' * A + gamma * (D2' * D2)) + 1e-6 * eye(n);

        css.r = quadprog(H, -2 * A' * P.R, [], [], [], [], zeros(n,1), [], [], qp_options);
        css.g = quadprog(H, -2 * A' * P.G, [], [], [], [], zeros(n,1), [], [], qp_options);
        css.b = quadprog(H, -2 * A' * P.B, [], [], [], [], zeros(n,1), [], [], qp_options);

        mse = evaluate_back_projection(A, P, css);
        quad_error_record(i) = mse;

        if mse < quad_min_error
            quad_min_error = mse;
            quad_best_gamma = gamma;
            quad_best_css = css;
        end

    end

    opt_result.quadprog.best_gamma = quad_best_gamma;
    opt_result.quadprog.min_error = quad_min_error;
    opt_result.quadprog.gamma_list = gamma_list;
    opt_result.quadprog.error_record = quad_error_record;
    opt_result.quadprog.css = quad_best_css;

    %% 5. Polynomial阶数优化
    fprintf('优化 Polynomial...\n');

    poly_D_list = 2:20;
    poly_error_record = zeros(length(poly_D_list), 1);
    poly_min_error = inf;

    lambda_norm = (wavelength_full - min(wavelength_full)) ./ ...
                  (max(wavelength_full) - min(wavelength_full));

    for i = 1:length(poly_D_list)

        D = poly_D_list(i);

        Phi = zeros(n, D + 1);

        for k = 0:D
            Phi(:, k+1) = lambda_norm .^ k;
        end

        A_poly = A * Phi;

        css.r = Phi * (A_poly \ P.R);
        css.g = Phi * (A_poly \ P.G);
        css.b = Phi * (A_poly \ P.B);

        mse = evaluate_back_projection(A, P, css);
        poly_error_record(i) = mse;

        if mse < poly_min_error
            poly_min_error = mse;
            poly_best_D = D;
            poly_best_css = css;
        end

    end

    opt_result.poly.best_D = poly_best_D;
    opt_result.poly.min_error = poly_min_error;
    opt_result.poly.D_list = poly_D_list;
    opt_result.poly.error_record = poly_error_record;
    opt_result.poly.css = poly_best_css;

    %% 6. Fourier阶数优化
    fprintf('优化 Fourier...\n');

    fourier_D_list = 2:40;
    fourier_error_record = zeros(length(fourier_D_list), 1);
    fourier_min_error = inf;

    for i = 1:length(fourier_D_list)

        D = fourier_D_list(i);

        Phi = zeros(n, 2 * D + 1);
        Phi(:, 1) = 1;

        for k = 1:D
            Phi(:, 2*k) = sin(2 * pi * k * lambda_norm);
            Phi(:, 2*k + 1) = cos(2 * pi * k * lambda_norm);
        end

        A_fourier = A * Phi;

        css.r = Phi * (A_fourier \ P.R);
        css.g = Phi * (A_fourier \ P.G);
        css.b = Phi * (A_fourier \ P.B);

        mse = evaluate_back_projection(A, P, css);
        fourier_error_record(i) = mse;

        if mse < fourier_min_error
            fourier_min_error = mse;
            fourier_best_D = D;
            fourier_best_css = css;
        end

    end

    opt_result.fourier.best_D = fourier_best_D;
    opt_result.fourier.min_error = fourier_min_error;
    opt_result.fourier.D_list = fourier_D_list;
    opt_result.fourier.error_record = fourier_error_record;
    opt_result.fourier.css = fourier_best_css;

    %% 7. RBF参数优化
    fprintf('优化 RBF...\n');

    rbf_D_list = 20:1:60;
    sigma_list = 5:1:30;

    rbf_error_matrix = zeros(length(rbf_D_list), length(sigma_list));
    rbf_min_error = inf;

    for iD = 1:length(rbf_D_list)

        D = rbf_D_list(iD);

        for iS = 1:length(sigma_list)

            sigma = sigma_list(iS);

            Phi = build_rbf_basis(wavelength_full, D, sigma);
            A_rbf = A * Phi;

            css.r = Phi * (A_rbf \ P.R);
            css.g = Phi * (A_rbf \ P.G);
            css.b = Phi * (A_rbf \ P.B);

            mse = evaluate_back_projection(A, P, css);
            rbf_error_matrix(iD, iS) = mse;

            if mse < rbf_min_error
                rbf_min_error = mse;
                rbf_best_D = D;
                rbf_best_sigma = sigma;
                rbf_best_css = css;
            end

        end

    end

    opt_result.radial.best_D = rbf_best_D;
    opt_result.radial.best_sigma = rbf_best_sigma;
    opt_result.radial.min_error = rbf_min_error;
    opt_result.radial.D_list = rbf_D_list;
    opt_result.radial.sigma_list = sigma_list;
    opt_result.radial.error_matrix = rbf_error_matrix;
    opt_result.radial.css = rbf_best_css;

    %% 保存结果
    optimization_basis = 'back_projection_relative_mse';

    save(fullfile(resultFolder, ...
        ['css_parameter_optimization_by_back_projection_' dataset_name '.mat']), ...
        'dataset_name', ...
        'optimization_basis', ...
        'opt_result', ...
        'A', ...
        'P', ...
        'wavelength_full', ...
        'wavelength_show', ...
        'idx_show');

    %% 保存图像
    plot_optimization_curve(svd_N_list, svd_error_record, ...
        'SVD Singular Component Number N', ...
        'Mean Relative Back Projection Error^2', ...
        ['SVD Back Projection Optimization - ' dataset_name], ...
        fullfile(figureFolder, 'opt_svd_N_back_projection.png'));

    plot_optimization_curve(tik_lambda_list, tik_error_record, ...
        'Tikhonov \lambda', ...
        'Mean Relative Back Projection Error^2', ...
        ['Tikhonov Back Projection Optimization - ' dataset_name], ...
        fullfile(figureFolder, 'opt_tikhonov_lambda_back_projection.png'));

    plot_optimization_curve(tik2_lambda_list, tik2_error_record, ...
        'Second-order Tikhonov \lambda', ...
        'Mean Relative Back Projection Error^2', ...
        ['Second-order Tikhonov Back Projection Optimization - ' dataset_name], ...
        fullfile(figureFolder, 'opt_tikhonov2_lambda_back_projection.png'));

    plot_optimization_curve(gamma_list, quad_error_record, ...
        'Quadprog \gamma', ...
        'Mean Relative Back Projection Error^2', ...
        ['Quadprog Back Projection Optimization - ' dataset_name], ...
        fullfile(figureFolder, 'opt_quadprog_gamma_back_projection.png'));

    plot_optimization_curve(poly_D_list, poly_error_record, ...
        'Polynomial Degree D', ...
        'Mean Relative Back Projection Error^2', ...
        ['Polynomial Back Projection Optimization - ' dataset_name], ...
        fullfile(figureFolder, 'opt_polynomial_D_back_projection.png'));

    plot_optimization_curve(fourier_D_list, fourier_error_record, ...
        'Fourier Order D', ...
        'Mean Relative Back Projection Error^2', ...
        ['Fourier Back Projection Optimization - ' dataset_name], ...
        fullfile(figureFolder, 'opt_fourier_D_back_projection.png'));

    fig = figure('Visible', 'off');
    imagesc(sigma_list, rbf_D_list, rbf_error_matrix);
    set(gca, 'YDir', 'normal');
    colorbar;
    xlabel('\sigma');
    ylabel('D');
    title(['RBF Back Projection Optimization - ' dataset_name]);
    grid on;

    savefig(fig, fullfile(figureFolder, 'opt_rbf_heatmap_back_projection.fig'));
    exportgraphics(fig, ...
        fullfile(figureFolder, 'opt_rbf_heatmap_back_projection.png'), ...
        'Resolution', 300);
    close(fig);

    fprintf('%s 回代误差参数优化完成。\n', dataset_name);

end

toc;

%% ==================== 本地函数 ====================

function [A, P] = load_css_dataset(projectRoot, dataset_name)

    inputFolder = fullfile(projectRoot, ...
        'results', ...
        'css_reconstruction', ...
        'inputs');

    measurementFolder = fullfile(projectRoot, ...
        'results', ...
        ['css_measurement_' dataset_name], ...
        'final_response');

    P = struct();

    switch dataset_name

        case '5nm'

            load(fullfile(inputFolder, 'spectrum_5.mat'), 'spectrum_5');
            A = spectrum_5;

            load(fullfile(measurementFolder, 'final_response_5nm.mat'), ...
                'r_response_original', ...
                'g_response_original', ...
                'b_response_original');

            P.R = r_response_original(:);
            P.G = g_response_original(:);
            P.B = b_response_original(:);

        case '9nm'

            load(fullfile(inputFolder, 'spectrum_9.mat'), 'spectrum_9');
            A = spectrum_9;

            load(fullfile(measurementFolder, 'final_response_9nm.mat'), ...
                'r_camera_response_9', ...
                'g_camera_response_9', ...
                'b_camera_response_9');

            P.R = r_camera_response_9(:);
            P.G = g_camera_response_9(:);
            P.B = b_camera_response_9(:);

        case '12nm'

            load(fullfile(inputFolder, 'spectrum_12.mat'), 'spectrum_12');
            A = spectrum_12;

            load(fullfile(measurementFolder, 'final_response_12nm.mat'), ...
                'r_camera_response_12', ...
                'g_camera_response_12', ...
                'b_camera_response_12');

            P.R = r_camera_response_12(:);
            P.G = g_camera_response_12(:);
            P.B = b_camera_response_12(:);

        otherwise
            error('dataset_name 必须为 5nm、9nm 或 12nm');

    end

end

function mse = evaluate_back_projection(A, P, css)

    eps_value = 1e-12;

    pred_r = A * css.r;
    pred_g = A * css.g;
    pred_b = A * css.b;

    err_r = (pred_r - P.R) ./ max(abs(P.R), eps_value);
    err_g = (pred_g - P.G) ./ max(abs(P.G), eps_value);
    err_b = (pred_b - P.B) ./ max(abs(P.B), eps_value);

    mse = mean([err_r.^2; err_g.^2; err_b.^2], 'omitnan');

end

function plot_optimization_curve(x, y, xlabelText, ylabelText, titleText, savePath)

    fig = figure('Visible', 'off');

    plot(x, y, '-o', 'LineWidth', 1.2, 'MarkerSize', 3);
    grid on;

    xlabel(xlabelText);
    ylabel(ylabelText);
    title(titleText);

    savefig(fig, strrep(savePath, '.png', '.fig'));
    exportgraphics(fig, savePath, 'Resolution', 300);

    close(fig);

end