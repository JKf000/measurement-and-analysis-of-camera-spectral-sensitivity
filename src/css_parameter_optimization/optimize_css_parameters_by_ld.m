clc;
clear;
close all;
tic;

%% CSS参数优化
% 优化方法：
% 1. SVD截断奇异值个数 N
% 2. Tikhonov lambda
% 3. 二阶Tikhonov lambda
% 4. Quadprog gamma
% 5. Polynomial阶数 D
% 6. Fourier阶数 D
% 7. RBF参数 D 与 sigma
%
% LD数据说明：
% ld_points_legacy_names.mat 中：
%   x_point / r_ponit / g_ponit / b_ponit
% 均为78×1原始自动处理版本。
%
% 程序首先删除518 nm组额外补测点：
%   center wavelength = 518.867777817242 nm
% 得到历史77点版本。
%
% 随后删除历史异常点：
%   drop_idx = [9,16,22,33]
% 最终使用73个LD点位进行参数优化。

clc;
clear;
close all;
tic;

%% CSS参数优化：基于LD点位，支持5/9/12 nm
% 可选：
% dataset_name = '5nm';
% dataset_name = '9nm';
% dataset_name = '12nm';

dataset_name = '12nm';

%% 路径设置
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

addpath(genpath(fullfile(projectRoot, 'functions')));
addpath(genpath(fullfile(projectRoot, 'third_party', 'regu')));

inputFolder = fullfile(projectRoot, 'results', 'css_reconstruction', 'inputs');

measurementFolder = fullfile(projectRoot, ...
    'results', ['css_measurement_' dataset_name], 'final_response');

ldFile = fullfile(projectRoot, ...
    'results', 'ld_validation', 'final_result', ...
    'ld_points_legacy_names.mat');

resultFolder = fullfile(projectRoot, ...
    'results', 'css_parameter_optimization', dataset_name);

figureFolder = fullfile(resultFolder, 'figures');

if ~exist(resultFolder, 'dir')
    mkdir(resultFolder);
end

if ~exist(figureFolder, 'dir')
    mkdir(figureFolder);
end

%% 加载光谱矩阵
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

%% 加载LD点位：78点
load(ldFile, ...
    'x_point', ...
    'r_ponit', ...
    'g_ponit', ...
    'b_ponit');

x_point = x_point(:);
r_ponit = r_ponit(:);
g_ponit = g_ponit(:);
b_ponit = b_ponit(:);

ld_count_raw = length(x_point);
fprintf('LD原始点数：%d\n', ld_count_raw);

%% 删除518 nm额外补测点：78 -> 77
legacy_518_wavelength = 518.867777817242;
legacy_518_idx = find(abs(x_point - legacy_518_wavelength) < 1e-6);

x_point(legacy_518_idx) = [];
r_ponit(legacy_518_idx) = [];
g_ponit(legacy_518_idx) = [];
b_ponit(legacy_518_idx) = [];

ld_count_legacy77 = length(x_point);
fprintf('删除518补测点后LD点数：%d\n', ld_count_legacy77);

%% 删除历史异常点：77 -> 73
drop_idx = [9, 16, 22, 33];

x_point(drop_idx) = [];
r_ponit(drop_idx) = [];
g_ponit(drop_idx) = [];
b_ponit(drop_idx) = [];

ld_point_count = length(x_point);
fprintf('最终LD有效点数：%d\n', ld_point_count);

%% 公共参数
wavelength_full = (380:0.5:720)';
wavelength_show = (400:0.5:700)';
idx_show = 41:641;

n = size(A, 2);

opt_result = struct();

%% 1. SVD参数优化
fprintf('\n开始 SVD 参数优化...\n');

[U_svd, S_svd, V_svd] = svd(A, 'econ');

svd_N_list = 1:301;
svd_error_record = zeros(length(svd_N_list), 1);
svd_min_error = inf;

for i = 1:length(svd_N_list)

    N = svd_N_list(i);

    S_cut = S_svd;
    S_cut(N+1:end, :) = 0;

    r_sen = V_svd * pinv(S_cut) * U_svd' * P.R;
    g_sen = V_svd * pinv(S_cut) * U_svd' * P.G;
    b_sen = V_svd * pinv(S_cut) * U_svd' * P.B;

    [mse, coef] = evaluate_by_ld( ...
        r_sen, g_sen, b_sen, wavelength_full, x_point, ...
        r_ponit, g_ponit, b_ponit);

    svd_error_record(i) = mse;

    if mse < svd_min_error
        svd_min_error = mse;
        svd_best_N = N;
        svd_best_coef = coef;
        svd_best.r = r_sen;
        svd_best.g = g_sen;
        svd_best.b = b_sen;
    end
end

opt_result.svd.best_N = svd_best_N;
opt_result.svd.best_coef = svd_best_coef;
opt_result.svd.min_error = svd_min_error;
opt_result.svd.N_list = svd_N_list;
opt_result.svd.error_record = svd_error_record;
opt_result.svd.css = svd_best;

fprintf('SVD最优 N = %d, error = %.6e, coef = %.4f\n', ...
    svd_best_N, svd_min_error, svd_best_coef);

%% 2. Tikhonov参数优化
fprintf('\n开始 Tikhonov 参数优化...\n');

[U_regu, s_regu, V_regu] = csvd(A);

tik_lambda_list = 0.0001:0.0001:0.005;
tik_error_record = zeros(length(tik_lambda_list), 1);
tik_min_error = inf;

for i = 1:length(tik_lambda_list)

    lambda = tik_lambda_list(i);

    r_sen = tikhonov(U_regu, s_regu, V_regu, P.R, lambda);
    g_sen = tikhonov(U_regu, s_regu, V_regu, P.G, lambda);
    b_sen = tikhonov(U_regu, s_regu, V_regu, P.B, lambda);

    [mse, coef] = evaluate_by_ld( ...
        r_sen, g_sen, b_sen, wavelength_full, x_point, ...
        r_ponit, g_ponit, b_ponit);

    tik_error_record(i) = mse;

    if mse < tik_min_error
        tik_min_error = mse;
        tik_best_lambda = lambda;
        tik_best_coef = coef;
        tik_best.r = r_sen;
        tik_best.g = g_sen;
        tik_best.b = b_sen;
    end
end

opt_result.tikhonov.best_lambda = tik_best_lambda;
opt_result.tikhonov.best_coef = tik_best_coef;
opt_result.tikhonov.min_error = tik_min_error;
opt_result.tikhonov.lambda_list = tik_lambda_list;
opt_result.tikhonov.error_record = tik_error_record;
opt_result.tikhonov.css = tik_best;

fprintf('Tikhonov最优 lambda = %.6f, error = %.6e, coef = %.4f\n', ...
    tik_best_lambda, tik_min_error, tik_best_coef);

%% 3. 二阶Tikhonov参数优化
fprintf('\n开始二阶 Tikhonov 参数优化...\n');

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

    r_sen = pinv(H) * A' * P.R;
    g_sen = pinv(H) * A' * P.G;
    b_sen = pinv(H) * A' * P.B;

    [mse, coef] = evaluate_by_ld( ...
        r_sen, g_sen, b_sen, wavelength_full, x_point, ...
        r_ponit, g_ponit, b_ponit);

    tik2_error_record(i) = mse;

    if mse < tik2_min_error
        tik2_min_error = mse;
        tik2_best_lambda = lambda;
        tik2_best_coef = coef;
        tik2_best.r = r_sen;
        tik2_best.g = g_sen;
        tik2_best.b = b_sen;
    end
end

opt_result.tikhonov2.best_lambda = tik2_best_lambda;
opt_result.tikhonov2.best_coef = tik2_best_coef;
opt_result.tikhonov2.min_error = tik2_min_error;
opt_result.tikhonov2.lambda_list = tik2_lambda_list;
opt_result.tikhonov2.error_record = tik2_error_record;
opt_result.tikhonov2.css = tik2_best;

fprintf('二阶Tikhonov最优 lambda = %.6f, error = %.6e, coef = %.4f\n', ...
    tik2_best_lambda, tik2_min_error, tik2_best_coef);

%% 4. Quadprog参数优化
fprintf('\n开始 Quadprog 参数优化...\n');

gamma_list = 0.0001:0.0001:0.002;
quad_error_record = zeros(length(gamma_list), 1);
quad_min_error = inf;

qp_options = optimoptions('quadprog', 'Display', 'off');

for i = 1:length(gamma_list)

    gamma = gamma_list(i);

    H = 2 * (A' * A + gamma * (D2' * D2)) + 1e-6 * eye(n);

    r_sen = quadprog(H, -2 * A' * P.R, [], [], [], [], zeros(n,1), [], [], qp_options);
    g_sen = quadprog(H, -2 * A' * P.G, [], [], [], [], zeros(n,1), [], [], qp_options);
    b_sen = quadprog(H, -2 * A' * P.B, [], [], [], [], zeros(n,1), [], [], qp_options);

    [mse, coef] = evaluate_by_ld( ...
        r_sen, g_sen, b_sen, wavelength_full, x_point, ...
        r_ponit, g_ponit, b_ponit);

    quad_error_record(i) = mse;

    if mse < quad_min_error
        quad_min_error = mse;
        quad_best_gamma = gamma;
        quad_best_coef = coef;
        quad_best.r = r_sen;
        quad_best.g = g_sen;
        quad_best.b = b_sen;
    end
end

opt_result.quadprog.best_gamma = quad_best_gamma;
opt_result.quadprog.best_coef = quad_best_coef;
opt_result.quadprog.min_error = quad_min_error;
opt_result.quadprog.gamma_list = gamma_list;
opt_result.quadprog.error_record = quad_error_record;
opt_result.quadprog.css = quad_best;

fprintf('Quadprog最优 gamma = %.6f, error = %.6e, coef = %.4f\n', ...
    quad_best_gamma, quad_min_error, quad_best_coef);

%% 5. Polynomial阶数优化
fprintf('\n开始 Polynomial 阶数优化...\n');

poly_D_list = 2:20;
poly_error_record = zeros(length(poly_D_list), 1);
poly_coef_record = zeros(length(poly_D_list), 1);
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

    r_sen = Phi * (A_poly \ P.R);
    g_sen = Phi * (A_poly \ P.G);
    b_sen = Phi * (A_poly \ P.B);

    [mse, coef] = evaluate_by_ld( ...
        r_sen, g_sen, b_sen, wavelength_full, x_point, ...
        r_ponit, g_ponit, b_ponit);

    poly_error_record(i) = mse;
    poly_coef_record(i) = coef;

    if mse < poly_min_error
        poly_min_error = mse;
        poly_best_D = D;
        poly_best_coef = coef;
        poly_best.r = r_sen;
        poly_best.g = g_sen;
        poly_best.b = b_sen;
    end
end

opt_result.poly.best_D = poly_best_D;
opt_result.poly.best_coef = poly_best_coef;
opt_result.poly.min_error = poly_min_error;
opt_result.poly.D_list = poly_D_list;
opt_result.poly.error_record = poly_error_record;
opt_result.poly.coef_record = poly_coef_record;
opt_result.poly.css = poly_best;

fprintf('Polynomial最优 D = %d, error = %.6e, coef = %.4f\n', ...
    poly_best_D, poly_min_error, poly_best_coef);

%% 6. Fourier阶数优化
fprintf('\n开始 Fourier 阶数优化...\n');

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

    r_sen = Phi * (A_fourier \ P.R);
    g_sen = Phi * (A_fourier \ P.G);
    b_sen = Phi * (A_fourier \ P.B);

    [mse, coef] = evaluate_by_ld( ...
        r_sen, g_sen, b_sen, wavelength_full, x_point, ...
        r_ponit, g_ponit, b_ponit);

    fourier_error_record(i) = mse;

    if mse < fourier_min_error
        fourier_min_error = mse;
        fourier_best_D = D;
        fourier_best_coef = coef;
        fourier_best.r = r_sen;
        fourier_best.g = g_sen;
        fourier_best.b = b_sen;
    end
end

opt_result.fourier.best_D = fourier_best_D;
opt_result.fourier.best_coef = fourier_best_coef;
opt_result.fourier.min_error = fourier_min_error;
opt_result.fourier.D_list = fourier_D_list;
opt_result.fourier.error_record = fourier_error_record;
opt_result.fourier.css = fourier_best;

fprintf('Fourier最优 D = %d, error = %.6e, coef = %.4f\n', ...
    fourier_best_D, fourier_min_error, fourier_best_coef);

%% 7. RBF参数优化
fprintf('\n开始 RBF 参数优化...\n');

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

        r_sen = Phi * (A_rbf \ P.R);
        g_sen = Phi * (A_rbf \ P.G);
        b_sen = Phi * (A_rbf \ P.B);

        [mse, coef] = evaluate_by_ld( ...
            r_sen, g_sen, b_sen, wavelength_full, x_point, ...
            r_ponit, g_ponit, b_ponit);

        rbf_error_matrix(iD, iS) = mse;

        if mse < rbf_min_error
            rbf_min_error = mse;
            rbf_best_D = D;
            rbf_best_sigma = sigma;
            rbf_best_coef = coef;
            rbf_best.r = r_sen;
            rbf_best.g = g_sen;
            rbf_best.b = b_sen;
        end
    end
end

opt_result.radial.best_D = rbf_best_D;
opt_result.radial.best_sigma = rbf_best_sigma;
opt_result.radial.best_coef = rbf_best_coef;
opt_result.radial.min_error = rbf_min_error;
opt_result.radial.D_list = rbf_D_list;
opt_result.radial.sigma_list = sigma_list;
opt_result.radial.error_matrix = rbf_error_matrix;
opt_result.radial.css = rbf_best;

fprintf('RBF最优 D = %d, sigma = %.2f, error = %.6e, coef = %.4f\n', ...
    rbf_best_D, rbf_best_sigma, rbf_min_error, rbf_best_coef);

%% 保存结果
save(fullfile(resultFolder, ...
    ['css_parameter_optimization_by_ld_' dataset_name '.mat']), ...
    'dataset_name', ...
    'opt_result', ...
    'drop_idx', ...
    'legacy_518_wavelength', ...
    'legacy_518_idx', ...
    'ld_count_raw', ...
    'ld_count_legacy77', ...
    'ld_point_count', ...
    'wavelength_full', ...
    'wavelength_show', ...
    'idx_show', ...
    'A', ...
    'P', ...
    'x_point', ...
    'r_ponit', ...
    'g_ponit', ...
    'b_ponit');

toc;

%% 本地函数

function [mse, coef] = evaluate_by_ld( ...
    r_sen, g_sen, b_sen, wavelength_full, x_point, ...
    r_point, g_point, b_point)

    r_interp = interp1(wavelength_full, r_sen, x_point, 'pchip');
    g_interp = interp1(wavelength_full, g_sen, x_point, 'pchip');
    b_interp = interp1(wavelength_full, b_sen, x_point, 'pchip');

    interp_all = [r_interp; g_interp; b_interp];
    point_all = [r_point; g_point; b_point];

    coef = sum(point_all .* interp_all) / sum(point_all .^ 2);

    scaled_points = coef * point_all;

    relative_error = (interp_all - scaled_points) ./ scaled_points;

    mse = mean(relative_error .^ 2);

end