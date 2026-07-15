function result = reconstruct_tikhonov2(A, P, lambda)
%RECONSTRUCT_TIKHONOV2 Second-order Tikhonov regularization.

    n = size(A, 2);

    D2 = diag(ones(n-1,1) * (-1), 1) + ...
         diag(ones(n-1,1) * (-1), -1) + ...
         eye(n) * 2;

    D2(1,1) = 1;
    D2(n,n) = 1;

    H = A' * A + lambda * (D2' * D2);

    result.r = pinv(H) * A' * P.R;
    result.g = pinv(H) * A' * P.G;
    result.b = pinv(H) * A' * P.B;

end