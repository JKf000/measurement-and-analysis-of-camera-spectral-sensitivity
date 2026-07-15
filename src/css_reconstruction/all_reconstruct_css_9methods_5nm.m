clc;
clear;
close all;
tic;

%% CSS重建：5 nm数据（9种方法：8主 + PCA）
% 输入：spectrum_5 + 原始相机响应（未归一化）
% 输出：光谱灵敏度函数 CSS

%% 依赖说明
% MATLAB:
%   pinv, svd, mldivide, interp1
% Optimization Toolbox:
%   quadprog
% Statistics Toolbox:
%   pca
% Third-party:
%   csvd, tikhonov
% Project:
%   functions/css_reconstruction/

%% 路径设置
currentFile = mfilename('fullpath');
srcFolder = fileparts(currentFile);
projectRoot = fullfile(srcFolder, '..', '..');

addpath(genpath(fullfile(projectRoot, 'functions')));
addpath(genpath(fullfile(projectRoot, 'third_party', 'regu')));

%% 输入路径
inputFolder = fullfile(projectRoot, ...
    'results', 'css_reconstruction', 'inputs');

measurementFolder = fullfile(projectRoot, ...
    'results', 'css_measurement_5nm', 'final_response');

%% 输出路径
resultFolder = fullfile(projectRoot, ...
    'results', 'css_reconstruction', '5nm');

figureFolder = fullfile(resultFolder, 'figures');

if ~exist(resultFolder, 'dir'); mkdir(resultFolder); end
if ~exist(figureFolder, 'dir'); mkdir(figureFolder); end

%% 加载数据
load(fullfile(inputFolder, 'spectrum_5.mat'), 'spectrum_5');

load(fullfile(measurementFolder, 'final_response_5nm.mat'), ...
    'r_response_original', ...
    'g_response_original', ...
    'b_response_original');

A = spectrum_5;

P.R = r_response_original(:);
P.G = g_response_original(:);
P.B = b_response_original(:);

%% 波长定义
wavelength_full = (380:0.5:720)';
wavelength_show = (400:0.5:700)';
idx_show = 41:641;

n = size(A,2);

%% 参数（与9/12 nm保持一致）
lambda_tik = 0.0050;
lambda_tik2 = 0.0500;
gamma_quadprog = 0.05;

poly_order = 16;
fourier_order = 13;

rbf_D = 33;
rbf_sigma = 7;

pca_threshold = 99.9;

%% =========================
%  1. PINV
%% =========================
css.pinv.r = pinv(A) * P.R;
css.pinv.g = pinv(A) * P.G;
css.pinv.b = pinv(A) * P.B;

%% =========================
%  2. SVD（全奇异值）
%% =========================
[U,S,V] = svd(A,'econ');

css.svd.r = V * pinv(S) * U' * P.R;
css.svd.g = V * pinv(S) * U' * P.G;
css.svd.b = V * pinv(S) * U' * P.B;

%% =========================
%  3. Tikhonov
%% =========================
[U2,s2,V2] = csvd(A);

css.tikhonov.r = tikhonov(U2,s2,V2,P.R,lambda_tik);
css.tikhonov.g = tikhonov(U2,s2,V2,P.G,lambda_tik);
css.tikhonov.b = tikhonov(U2,s2,V2,P.B,lambda_tik);

%% =========================
%  4. 2阶Tikhonov
%% =========================
D2 = diag(ones(n-1,1)*(-1),1) + ...
     diag(ones(n-1,1)*(-1),-1) + ...
     eye(n)*2;

D2(1,1)=1;
D2(n,n)=1;

H = A'*A + lambda_tik2*(D2'*D2);

css.tikhonov2.r = pinv(H)*A'*P.R;
css.tikhonov2.g = pinv(H)*A'*P.G;
css.tikhonov2.b = pinv(H)*A'*P.B;

%% =========================
%  5. Quadprog
%% =========================
Hq = 2*(A'*A + gamma_quadprog*(D2'*D2)) + 1e-6*eye(n);
lb = zeros(n,1);
opt = optimoptions('quadprog','Display','off');

css.quadprog.r = quadprog(Hq,-2*A'*P.R,[],[],[],[],lb,[],[],opt);
css.quadprog.g = quadprog(Hq,-2*A'*P.G,[],[],[],[],lb,[],[],opt);
css.quadprog.b = quadprog(Hq,-2*A'*P.B,[],[],[],[],lb,[],[],opt);

%% =========================
%  6. Polynomial
%% =========================
x = (wavelength_full-min(wavelength_full)) / ...
    (max(wavelength_full)-min(wavelength_full));

Phi = zeros(n,poly_order+1);
for i=0:poly_order
    Phi(:,i+1)=x.^i;
end

A2 = A*Phi;

css.poly.r = Phi*(A2\P.R);
css.poly.g = Phi*(A2\P.G);
css.poly.b = Phi*(A2\P.B);

%% =========================
%  7. Fourier
%% =========================
PhiF = zeros(n,2*fourier_order+1);
PhiF(:,1)=1;

for i=1:fourier_order
    PhiF(:,2*i)=sin(2*pi*i*x);
    PhiF(:,2*i+1)=cos(2*pi*i*x);
end

A3 = A*PhiF;

css.fourier.r = PhiF*(A3\P.R);
css.fourier.g = PhiF*(A3\P.G);
css.fourier.b = PhiF*(A3\P.B);

%% =========================
%  8. RBF
%% =========================
centers = linspace(min(wavelength_full),max(wavelength_full),rbf_D);
PhiR = zeros(n,rbf_D);

for i=1:rbf_D
    PhiR(:,i)=exp(-((wavelength_full-centers(i)).^2)/(rbf_sigma^2));
end

A4 = A*PhiR;

css.rbf.r = PhiR*(A4\P.R);
css.rbf.g = PhiR*(A4\P.G);
css.rbf.b = PhiR*(A4\P.B);

%% =========================
%  9. PCA
%% =========================
priorFile = fullfile(projectRoot,...
    'data','css_prior_database','spectral_sensitivity.xlsx');

if exist(priorFile,'file')

    data = readtable(priorFile);
    X = table2array(data(6:66,2:295));

    Xr = X(:,1:3:end);
    Xg = X(:,2:3:end);
    Xb = X(:,3:3:end);

    wl5 = 400:5:700;

    [Cr,~,~,~,Er] = pca(Xr');
    [Cg,~,~,~,Eg] = pca(Xg');
    [Cb,~,~,~,Eb] = pca(Xb');

    Nr = find(cumsum(Er)>=pca_threshold,1);
    Ng = find(cumsum(Eg)>=pca_threshold,1);
    Nb = find(cumsum(Eb)>=pca_threshold,1);

    Pr = interp1(wl5,Cr(:,1:Nr),wavelength_full,'linear','extrap');
    Pg = interp1(wl5,Cg(:,1:Ng),wavelength_full,'linear','extrap');
    Pb = interp1(wl5,Cb(:,1:Nb),wavelength_full,'linear','extrap');

    css.pca.r = Pr*((A*Pr)\P.R);
    css.pca.g = Pg*((A*Pg)\P.G);
    css.pca.b = Pb*((A*Pb)\P.B);

else
    warning('PCA missing');
    css.pca.r = NaN(n,1);
    css.pca.g = NaN(n,1);
    css.pca.b = NaN(n,1);
end

%% =========================
% 误差计算
%% =========================
methods = fieldnames(css);

err = struct();

for i=1:length(methods)
    m = methods{i};

    err.(m).r = (A*css.(m).r - P.R)./P.R;
    err.(m).g = (A*css.(m).g - P.G)./P.G;
    err.(m).b = (A*css.(m).b - P.B)./P.B;
end

%% =========================
% 保存
%% =========================
save(fullfile(resultFolder,'css_5nm_all.mat'),...
    'css','err','methods');

%% =========================
% 图像输出
%% =========================
for i=1:length(methods)

    m = methods{i};

    fig = figure('Visible','off');

    plot(wavelength_show,css.(m).r(idx_show),'r'); hold on;
    plot(wavelength_show,css.(m).g(idx_show),'g');
    plot(wavelength_show,css.(m).b(idx_show),'b');

    title(['5nm CSS - ' m]);
    xlabel('Wavelength');
    ylabel('Sensitivity');
    grid on;

    savefig(fig, fullfile(figureFolder,['css_' m '.fig']));
    exportgraphics(fig, fullfile(figureFolder,['css_' m '.png']), 'Resolution',300);

    close(fig);
end

toc;