function result = reconstruct_svd(A, P, numComponents)
%RECONSTRUCT_SVD CSS reconstruction using SVD.
%
% numComponents = [] : use full SVD.
% numComponents = k  : keep first k singular components.

    [U, S, V] = svd(A, 'econ');

    if nargin >= 3 && ~isempty(numComponents)
        s = diag(S);
        k = min(numComponents, length(s));

        S_trunc = zeros(size(S));
        S_trunc(1:k, 1:k) = diag(s(1:k));

        result.r = V * pinv(S_trunc) * U' * P.R;
        result.g = V * pinv(S_trunc) * U' * P.G;
        result.b = V * pinv(S_trunc) * U' * P.B;
    else
        result.r = V * pinv(S) * U' * P.R;
        result.g = V * pinv(S) * U' * P.G;
        result.b = V * pinv(S) * U' * P.B;
    end

end