function result = reconstruct_fourier(A, P, wavelengths, order)
%RECONSTRUCT_FOURIER CSS reconstruction using Fourier basis.

    wavelengths = wavelengths(:);
    n = length(wavelengths);

    lambda_norm = (wavelengths - min(wavelengths)) ./ ...
                  (max(wavelengths) - min(wavelengths));

    Phi = zeros(n, 2 * order + 1);
    Phi(:, 1) = 1;

    for k = 1:order
        Phi(:, 2*k) = sin(2 * pi * k * lambda_norm);
        Phi(:, 2*k + 1) = cos(2 * pi * k * lambda_norm);
    end

    A_fourier = A * Phi;

    result.r = Phi * (A_fourier \ P.R);
    result.g = Phi * (A_fourier \ P.G);
    result.b = Phi * (A_fourier \ P.B);

end