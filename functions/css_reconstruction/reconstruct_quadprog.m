function result = reconstruct_quadprog(A, P, gamma)
%RECONSTRUCT_QUADPROG Non-negative quadratic programming reconstruction.
%
% Requires:
%   Optimization Toolbox / quadprog

    n = size(A, 2);

    D2 = diag(ones(n-1,1) * (-1), 1) + ...
         diag(ones(n-1,1) * (-1), -1) + ...
         eye(n) * 2;

    D2(1,1) = 1;
    D2(n,n) = 1;

    H = 2 * (A' * A + gamma * (D2' * D2)) + 1e-6 * eye(n);
    lb = zeros(n, 1);

    options = optimoptions('quadprog', 'Display', 'off');

    result.r = quadprog(H, -2 * A' * P.R, [], [], [], [], lb, [], [], options);
    result.g = quadprog(H, -2 * A' * P.G, [], [], [], [], lb, [], [], options);
    result.b = quadprog(H, -2 * A' * P.B, [], [], [], [], lb, [], [], options);

end