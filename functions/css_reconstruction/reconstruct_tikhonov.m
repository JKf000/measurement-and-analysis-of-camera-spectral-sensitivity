function result = reconstruct_tikhonov(A, P, lambda)
%RECONSTRUCT_TIKHONOV Standard Tikhonov regularization.
%
% Requires:
%   third_party/regu/csvd.m
%   third_party/regu/tikhonov.m

    [U, s, V] = csvd(A);

    result.r = tikhonov(U, s, V, P.R, lambda);
    result.g = tikhonov(U, s, V, P.G, lambda);
    result.b = tikhonov(U, s, V, P.B, lambda);

end