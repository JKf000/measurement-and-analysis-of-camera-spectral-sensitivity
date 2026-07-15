function result = reconstruct_rbf(A, P, wavelengths, D, sigma)
%RECONSTRUCT_RBF CSS reconstruction using Gaussian radial basis functions.

    Phi = build_rbf_basis(wavelengths, D, sigma);

    A_rbf = A * Phi;

    result.r = Phi * (A_rbf \ P.R);
    result.g = Phi * (A_rbf \ P.G);
    result.b = Phi * (A_rbf \ P.B);

end