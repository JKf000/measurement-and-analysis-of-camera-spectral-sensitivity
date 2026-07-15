function Phi = build_rbf_basis(wavelengths, D, sigma)
%BUILD_RBF_BASIS Construct Gaussian radial basis matrix.

    wavelengths = wavelengths(:);
    centers = linspace(min(wavelengths), max(wavelengths), D);

    Phi = zeros(length(wavelengths), D);

    for i = 1:D
        Phi(:, i) = exp(-((wavelengths - centers(i)).^2) ./ (sigma^2));
    end

end