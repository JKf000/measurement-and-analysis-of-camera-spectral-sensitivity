function result = reconstruct_pinv(A, P)
%RECONSTRUCT_PINV CSS reconstruction using Moore-Penrose pseudo-inverse.

    result.r = pinv(A) * P.R;
    result.g = pinv(A) * P.G;
    result.b = pinv(A) * P.B;

end