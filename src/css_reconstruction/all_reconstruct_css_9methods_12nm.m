clc;
clear;
close all;
tic;

%% CSS重建：12 nm数据，8种主方法 + PCA补充方法
% 本程序使用12 nm测量数据进行相机光谱灵敏度函数重建。
%
% 重要说明：
% 1. 右端项使用筛选后的原始相机响应：
%       r_camera_response_12
%       g_camera_response_12
%       b_camera_response_12
%
% 2. 不使用已经除以光谱积分的：
%       r_response_12
%       g_response_12
%       b_response_12
%
% 因为 r_response_12 等已经近似为直接测量得到的灵敏度，
% 不能再作为逆问题的相机响应输入。
%
% 3. SVD方法本程序默认使用完整奇异值，不进行截断。
%    历史代码中保留前34个成分属于后续参数优化内容。
%
% 4. PCA作为补充方法，不计入8种主方法。

%% 依赖程序包
% MATLAB built-in:
%   pinv, svd, mldivide, interp1
%
% Optimization Toolbox:
%   quadprog
%
% Statistics and Machine Learning Toolbox:
%   pca
%
% Third-party:
%   third_party/regu/
%       csvd.m
%       tikhonov.m
%
% Project functions:
%   functions/css_reconstruction/
%       reconstruct_pinv.m
%       reconstruct_svd.m
%       reconstruct_tikhonov.m
%       reconstruct_tikhonov2.m
%       reconstruct_quadprog.m
%       reconstruct_polynomial.m
%       reconstruct_fourier.m
%       reconstruct_rbf.m
%       reconstruct_pca.m
%       build_rbf_basis.m

%% 项目路径
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

addpath(genpath(fullfile(projectRoot, 'functions')));
addpath(genpath(fullfile(projectRoot, 'third_party', 'regu')));

%% 输入路径
inputFolder = fullfile(projectRoot, 'results', 'css_reconstruction', 'inputs');
measurementFolder = fullfile(projectRoot, 'results', 'css_measurement_12nm', 'final_response');

%% 输出路径
resultFolder = fullfile(projectRoot, 'results', 'css_reconstruction', '12nm');
figureFolder = fullfile(resultFolder, 'figures');

folderList = {resultFolder, figureFolder};

for i = 1:numel(folderList)
    if ~exist(folderList{i}, 'dir')
        mkdir(folderList{i});
    end
end

%% 加载数据
load(fullfile(inputFolder, 'spectrum_12.mat'), 'spectrum_12');

load(fullfile(measurementFolder, 'final_response_12nm.mat'), ...
    'r_camera_response_12', ...
    'g_camera_response_12', ...
    'b_camera_response_12');

A = spectrum_12;   % 301×681

P = struct();
P.R = r_camera_response_12(:);
P.G = g_camera_response_12(:);
P.B = b_camera_response_12(:);

wavelength_full = (380:0.5:720)';
wavelength_show = (400:0.5:700)';
idx_show = 41:641;

%% 参数说明
% 以下参数均为历史调试/优化参数。
% 本程序保留这些参数以复现已有结果，后续可单独进行参数优化分析。

lambda_tik = 0.0050;
lambda_tik2 = 0.0500;
gamma_quadprog = 0.05;

poly_order = 16;
fourier_order = 13;

rbf_D = 33;
rbf_sigma = 7;

pca_explained_threshold = 99.9;

priorFile = fullfile(projectRoot, ...
    'data', ...
    'css_prior_database', ...
    'spectral_sensitivity.xlsx');

disp(priorFile)
disp(exist(priorFile,'file'))

%% 8种主方法 + PCA补充方法
css_result = struct();
pca_info = struct();

%% 1. PINV：Moore-Penrose伪逆
css_result.pinv = reconstruct_pinv(A, P);

%% 2. SVD full：完整奇异值分解
css_result.svd = reconstruct_svd(A, P, []);

%% 3. 标准Tikhonov正则化
css_result.tikhonov = reconstruct_tikhonov(A, P, lambda_tik);

%% 4. 二阶Tikhonov正则化
css_result.tikhonov2 = reconstruct_tikhonov2(A, P, lambda_tik2);

%% 5. 非负二次规划：quadprog
css_result.quadprog = reconstruct_quadprog(A, P, gamma_quadprog);

%% 6. 多项式基函数拟合
css_result.poly = reconstruct_polynomial( ...
    A, P, wavelength_full, poly_order);

%% 7. 傅里叶基函数拟合
css_result.fourier = reconstruct_fourier( ...
    A, P, wavelength_full, fourier_order);

%% 8. 径向基函数拟合
css_result.radial = reconstruct_rbf( ...
    A, P, wavelength_full, rbf_D, rbf_sigma);

%% 9. PCA补充方法
[css_result.pca, pca_info] = reconstruct_pca( ...
    A, P, wavelength_full, priorFile, pca_explained_threshold);

%% 计算回代相对误差
method_names = fieldnames(css_result);

back_error = struct();

for m = 1:numel(method_names)

    method = method_names{m};

    back_error.(method).r = ...
        ((A * css_result.(method).r) - P.R) ./ P.R;

    back_error.(method).g = ...
        ((A * css_result.(method).g) - P.G) ./ P.G;

    back_error.(method).b = ...
        ((A * css_result.(method).b) - P.B) ./ P.B;

end

%% 保存结果
parameters = struct();

parameters.lambda_tik = lambda_tik;
parameters.lambda_tik2 = lambda_tik2;
parameters.gamma_quadprog = gamma_quadprog;

parameters.poly_order = poly_order;
parameters.fourier_order = fourier_order;

parameters.rbf_D = rbf_D;
parameters.rbf_sigma = rbf_sigma;

parameters.pca_explained_threshold = pca_explained_threshold;
parameters.priorFile = priorFile;
parameters.pca_info = pca_info;

data_note = [
    "CSS reconstruction using 12 nm measurement data.";
    "Right-hand side uses filtered raw camera responses.";
    "Normalized responses divided by spectrum integral are not used as inverse problem inputs.";
    "SVD uses full singular values in this archive version.";
    "PCA is an additional reference method, not included in the 8 primary methods."
];

save(fullfile(resultFolder, 'css_reconstruction_9methods_12nm.mat'), ...
    'A', ...
    'P', ...
    'wavelength_full', ...
    'wavelength_show', ...
    'idx_show', ...
    'css_result', ...
    'back_error', ...
    'parameters', ...
    'method_names', ...
    'data_note');

%% 保存单独变量，便于兼容旧程序
r_sensitivity_pinv_12 = css_result.pinv.r;
g_sensitivity_pinv_12 = css_result.pinv.g;
b_sensitivity_pinv_12 = css_result.pinv.b;

r_sensitivity_svd_12 = css_result.svd.r;
g_sensitivity_svd_12 = css_result.svd.g;
b_sensitivity_svd_12 = css_result.svd.b;

r_sensitivity_tik_12 = css_result.tikhonov.r;
g_sensitivity_tik_12 = css_result.tikhonov.g;
b_sensitivity_tik_12 = css_result.tikhonov.b;

r_sensitivity_tik2_12 = css_result.tikhonov2.r;
g_sensitivity_tik2_12 = css_result.tikhonov2.g;
b_sensitivity_tik2_12 = css_result.tikhonov2.b;

r_sensitivity_quadprog_12 = css_result.quadprog.r;
g_sensitivity_quadprog_12 = css_result.quadprog.g;
b_sensitivity_quadprog_12 = css_result.quadprog.b;

r_sensitivity_poly_12 = css_result.poly.r;
g_sensitivity_poly_12 = css_result.poly.g;
b_sensitivity_poly_12 = css_result.poly.b;

r_sensitivity_fourier_12 = css_result.fourier.r;
g_sensitivity_fourier_12 = css_result.fourier.g;
b_sensitivity_fourier_12 = css_result.fourier.b;

r_sensitivity_radial_12 = css_result.radial.r;
g_sensitivity_radial_12 = css_result.radial.g;
b_sensitivity_radial_12 = css_result.radial.b;

r_sensitivity_pca_12 = css_result.pca.r;
g_sensitivity_pca_12 = css_result.pca.g;
b_sensitivity_pca_12 = css_result.pca.b;

save(fullfile(resultFolder, 'css_reconstruction_legacy_variables_12nm.mat'), ...
    'r_sensitivity_pinv_12', ...
    'g_sensitivity_pinv_12', ...
    'b_sensitivity_pinv_12', ...
    'r_sensitivity_svd_12', ...
    'g_sensitivity_svd_12', ...
    'b_sensitivity_svd_12', ...
    'r_sensitivity_tik_12', ...
    'g_sensitivity_tik_12', ...
    'b_sensitivity_tik_12', ...
    'r_sensitivity_tik2_12', ...
    'g_sensitivity_tik2_12', ...
    'b_sensitivity_tik2_12', ...
    'r_sensitivity_quadprog_12', ...
    'g_sensitivity_quadprog_12', ...
    'b_sensitivity_quadprog_12', ...
    'r_sensitivity_poly_12', ...
    'g_sensitivity_poly_12', ...
    'b_sensitivity_poly_12', ...
    'r_sensitivity_fourier_12', ...
    'g_sensitivity_fourier_12', ...
    'b_sensitivity_fourier_12', ...
    'r_sensitivity_radial_12', ...
    'g_sensitivity_radial_12', ...
    'b_sensitivity_radial_12', ...
    'r_sensitivity_pca_12', ...
    'g_sensitivity_pca_12', ...
    'b_sensitivity_pca_12');

%% 绘制并保存每种方法的CSS曲线
for m = 1:numel(method_names)

    method = method_names{m};

    fig = figure('Visible', 'off');

    plot(wavelength_show, css_result.(method).r(idx_show), ...
        'r', 'LineWidth', 1.2);
    hold on;

    plot(wavelength_show, css_result.(method).g(idx_show), ...
        'g', 'LineWidth', 1.2);

    plot(wavelength_show, css_result.(method).b(idx_show), ...
        'b', 'LineWidth', 1.2);

    grid on;
    xlabel('Wavelength (nm)');
    ylabel('Sensitivity');
    title(['12 nm CSS Reconstruction - ' method]);
    legend('R', 'G', 'B', 'Location', 'best');

    set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

    savefig(fig, fullfile(figureFolder, ['css_' method '.fig']));

    exportgraphics(fig, ...
        fullfile(figureFolder, ['css_' method '.png']), ...
        'Resolution', 300);

    close(fig);

end

%% 绘制并保存每种方法的回代误差
for m = 1:numel(method_names)

    method = method_names{m};

    fig = figure('Visible', 'off');

    plot(400:700, back_error.(method).r, ...
        'r', 'LineWidth', 1.0);
    hold on;

    plot(400:700, back_error.(method).g, ...
        'g', 'LineWidth', 1.0);

    plot(400:700, back_error.(method).b, ...
        'b', 'LineWidth', 1.0);

    grid on;
    xlabel('Wavelength (nm)');
    ylabel('Relative Error');
    title(['12 nm Back Projection Error - ' method]);
    legend('R', 'G', 'B', 'Location', 'best');

    set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

    savefig(fig, fullfile(figureFolder, ['back_error_' method '.fig']));

    exportgraphics(fig, ...
        fullfile(figureFolder, ['back_error_' method '.png']), ...
        'Resolution', 300);

    close(fig);

end

%% 绘制并保存所有方法叠加对比图
figCompareR = figure('Visible', 'off');
hold on;

for m = 1:numel(method_names)
    method = method_names{m};
    plot(wavelength_show, css_result.(method).r(idx_show), ...
        'LineWidth', 1.0);
end

grid on;
xlabel('Wavelength (nm)');
ylabel('Sensitivity');
title('12 nm R-channel CSS Comparison');
legend(method_names, 'Location', 'best');
set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

savefig(figCompareR, fullfile(figureFolder, 'compare_r_channel.fig'));
exportgraphics(figCompareR, ...
    fullfile(figureFolder, 'compare_r_channel.png'), ...
    'Resolution', 300);
close(figCompareR);

figCompareG = figure('Visible', 'off');
hold on;

for m = 1:numel(method_names)
    method = method_names{m};
    plot(wavelength_show, css_result.(method).g(idx_show), ...
        'LineWidth', 1.0);
end

grid on;
xlabel('Wavelength (nm)');
ylabel('Sensitivity');
title('12 nm G-channel CSS Comparison');
legend(method_names, 'Location', 'best');
set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

savefig(figCompareG, fullfile(figureFolder, 'compare_g_channel.fig'));
exportgraphics(figCompareG, ...
    fullfile(figureFolder, 'compare_g_channel.png'), ...
    'Resolution', 300);
close(figCompareG);

figCompareB = figure('Visible', 'off');
hold on;

for m = 1:numel(method_names)
    method = method_names{m};
    plot(wavelength_show, css_result.(method).b(idx_show), ...
        'LineWidth', 1.0);
end

grid on;
xlabel('Wavelength (nm)');
ylabel('Sensitivity');
title('12 nm B-channel CSS Comparison');
legend(method_names, 'Location', 'best');
set(gca, 'FontName', 'Times New Roman', 'FontSize', 12);

savefig(figCompareB, fullfile(figureFolder, 'compare_b_channel.fig'));
exportgraphics(figCompareB, ...
    fullfile(figureFolder, 'compare_b_channel.png'), ...
    'Resolution', 300);
close(figCompareB);

toc;