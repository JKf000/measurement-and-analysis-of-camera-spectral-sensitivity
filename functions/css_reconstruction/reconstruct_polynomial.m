function result = reconstruct_polynomial(A, P, wavelengths, order)
%RECONSTRUCT_POLYNOMIAL CSS reconstruction using polynomial basis.

    wavelengths = wavelengths(:);
    n = length(wavelengths);

    lambda_norm = (wavelengths - min(wavelengths)) ./ ...
                  (max(wavelengths) - min(wavelengths));

    Phi = zeros(n, order + 1);

    for k = 0:order
        Phi(:, k+1) = lambda_norm .^ k;
    end

    A_poly = A * Phi;

    result.r = Phi * (A_poly \ P.R);
    result.g = Phi * (A_poly \ P.G);
    result.b = Phi * (A_poly \ P.B);

end