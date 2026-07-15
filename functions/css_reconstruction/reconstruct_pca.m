function [result, info] = reconstruct_pca(A, P, wavelengths, priorFile, threshold)
%RECONSTRUCT_PCA CSS reconstruction using PCA prior basis.
%
% Requires:
%   Statistics and Machine Learning Toolbox / pca
%
% priorFile:
%   data/css_prior_database/spectral_sensitivity

    wavelengths = wavelengths(:);

    if ~exist(priorFile, 'file')
        warning('PCA prior file not found. PCA reconstruction skipped.');

        n = size(A, 2);

        result.r = NaN(n, 1);
        result.g = NaN(n, 1);
        result.b = NaN(n, 1);

        info.available = false;
        info.N_r = NaN;
        info.N_g = NaN;
        info.N_b = NaN;

        return;
    end

    data = readtable(priorFile);
    data_css = table2array(data(6:66, 2:295));   % 61×294

    data_css_r = data_css(:, 1:3:end);
    data_css_g = data_css(:, 2:3:end);
    data_css_b = data_css(:, 3:3:end);

    wavelength_5nm = 400:5:700;

    [coeff_r, ~, ~, ~, explained_r] = pca(data_css_r');
    [coeff_g, ~, ~, ~, explained_g] = pca(data_css_g');
    [coeff_b, ~, ~, ~, explained_b] = pca(data_css_b');

    N_r = find(cumsum(explained_r) >= threshold, 1);
    N_g = find(cumsum(explained_g) >= threshold, 1);
    N_b = find(cumsum(explained_b) >= threshold, 1);

    Phi_r = interp1(wavelength_5nm, coeff_r(:, 1:N_r), ...
        wavelengths, 'linear', 'extrap');

    Phi_g = interp1(wavelength_5nm, coeff_g(:, 1:N_g), ...
        wavelengths, 'linear', 'extrap');

    Phi_b = interp1(wavelength_5nm, coeff_b(:, 1:N_b), ...
        wavelengths, 'linear', 'extrap');

    result.r = Phi_r * ((A * Phi_r) \ P.R);
    result.g = Phi_g * ((A * Phi_g) \ P.G);
    result.b = Phi_b * ((A * Phi_b) \ P.B);

    info.available = true;
    info.N_r = N_r;
    info.N_g = N_g;
    info.N_b = N_b;
    info.threshold = threshold;

end