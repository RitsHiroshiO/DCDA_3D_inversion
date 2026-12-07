function [sigma_tc, is_valid, LR] = S3_Sub_kaga2003_discing(Sx, Sy, Sz, sigma_m, LR_query)
% S3_SUB_KAGA2003_DISCING  Critical tensile stress for core discing (Kaga et al., 2003)
%
%   [sigma_tc, is_valid] = S3_Sub_kaga2003_discing(Sx, Sy, Sz, sigma_m, LR_query)
%
%   Sx, Sy  : normal stresses in the plane normal to the core axis (Sx >= Sy) [MPa]
%             (here: secondary principal stresses S1, S2 of that plane)
%   Sz      : normal stress along the core axis [MPa]
%   sigma_m : mean in situ stress (s1+s2+s3)/3 [MPa]
%   LR_query: normalized core-stub length L/R (scalar). 'max' -> maximum of
%             sigma_tc over all tabulated L/R (discing at any length).
%
%   sigma_tc : critical tensile stress, Eq.(5)/(6) of Kaga et al. (2003)
%              sigma_tc = -A*sm + B*Sx - C*Sx.^2/sm - D*(Sx-Sy)
%              Discing is predicted when sigma_tc >= St (tensile strength).
%   is_valid : necessary condition on the direction of tensile stress,
%              Eqs.(1),(2):  Sz/sm <= 1.1  AND  Sz/sm <= 1.6 - 0.60*(Sx-Sy)/sm
%
% Reference:
%   Kaga N, Matsuki K, Sakaguchi K (2003) The in situ stress states associated
%   with core discing estimated by analysis of principal tensile stress.
%   Int J Rock Mech Min Sci 40:653-665. doi:10.1016/S1365-1609(03)00057-1
%
% IMPORTANT LIMITATIONS
%   * Coefficients A-D were DIGITIZED from Fig. 12 of Kaga et al. (2003)
%     (reading error about +-0.005); the paper gives them only graphically.
%   * Valid for an HQ core (core radius / borehole radius = 0.6612),
%     Poisson's ratio 0.25, flat core-stub end, compressive in situ stress.
%   * In Kaga et al., x is defined by the projection of sigma1; here x,y are
%     taken as the in-plane secondary principal axes (approximation).
%   * Kaga et al. regard Eqs.(1)-(2) as only a rough necessary condition.
%
%      Ogasawara et al. (2026), DCDA_3D_inversion.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini). Equations, coefficients and
%      references were checked against the original papers.
% -------------------------------------------------------------------------

LR = [0.158 0.256 0.356 0.456 0.706 0.856 1.056 1.756 2.756 4.256];
A  = [0.200 0.275 0.180 0.168 0.300 0.400 0.556 0.655 0.660 0.660];
B  = [0.240 0.318 0.235 0.228 0.365 0.452 0.592 0.657 0.663 0.664];
C  = [0.020 0.000 0.010 0.017 0.020 0.010 0.018 0.007 0.008 0.008];
D  = [0.090 0.145 0.118 0.103 0.173 0.243 0.283 0.320 0.318 0.318];

f = @(k) -A(k)*sigma_m + B(k)*Sx - C(k)*Sx.^2/sigma_m - D(k)*(Sx - Sy);

if ischar(LR_query) && strcmpi(LR_query, 'max')
    sigma_tc = -inf(size(Sx));
    for k = 1:numel(LR)
        sigma_tc = max(sigma_tc, f(k));
    end
else
    if LR_query >= LR(end)
        k = numel(LR);                               % saturated (long core)
        sigma_tc = f(k);
    else                                             % linear interpolation in L/R
        Ai = interp1(LR, A, LR_query); Bi = interp1(LR, B, LR_query);
        Ci = interp1(LR, C, LR_query); Di = interp1(LR, D, LR_query);
        sigma_tc = -Ai*sigma_m + Bi*Sx - Ci*Sx.^2/sigma_m - Di*(Sx - Sy);
    end
end

is_valid = (Sz/sigma_m <= 1.1) & (Sz/sigma_m <= 1.6 - 0.60*(Sx - Sy)/sigma_m);
end
