function R = S3_Sub_core_damage_risk(S, Z, P)
% S3_SUB_CORE_DAMAGE_RISK  Borehole breakout (BHB) and core discing (CD) risk,
%                        and the direction of sigma_p1, for each borehole
%
%   R = S3_Sub_core_damage_risk(S, Z, P)
%     S : 3x3 stress tensor [MPa], compression positive, in the same frame as Z
%         (the frame of the data file: columns ZE, ZN, ZU)
%     Z : N x 3 borehole-axis vectors (ZE, ZN, ZU of the data file).
%         The vector is made to point from the hole bottom to the collar
%         (upward component >= 0).
%     P : structure from S3_params() (P.UCS and P.T0 are used) [MPa]
%
%   Frame in the plane normal to the borehole axis (for each borehole):
%     z : along the borehole axis, from the hole bottom to the collar
%     y : upward (projection of the vertical onto the plane)
%     x : horizontal, x = y cross z (right-handed)
%   R.azim_sp1 : direction of sigma_p1 (maximum in-plane principal stress),
%                measured from the y axis towards the x axis, i.e. clockwise
%                when looking from the collar (from z+). 0-180 deg
%                (0 = vertical in the section, 90 = horizontal).
%                Breakouts (dog ears) form at azimuth_sp1 + 90 deg,
%                i.e. at the sigma_p2 direction.
%
%   Criteria (the same as S1_Sub_drilling_risks.m of Session 1):
%     BHB : (3*sigma_p1 - sigma_p2) - UCS > 0   (Kirsch, 1898; Zoback et al., 1985)
%           Simplified: mud pressure, pore pressure, axial stress and
%           anti-plane shear are ignored.
%     CD  : sigma_tc - T0 > 0, where sigma_tc is the critical tensile stress of
%           Kaga et al. (2003), the maximum over all core lengths, and the
%           necessary condition of that paper (Eqs. 1-2) is satisfied.
%           See S3_Sub_kaga2003_discing.m for its limitations (HQ core, digitized
%           coefficients).
%
%   Output fields (N x 1): S1p, S2p, Sz, azim_sp1, bhb_margin, cd_margin,
%   cd_valid, BHB, CD, label (cell: BHB, CD, BHB, CD or -)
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

N  = size(Z, 1);
sm = trace(S) / 3;                       % mean stress
up = [0; 0; 1];
R.S1p = NaN(N, 1);  R.S2p = NaN(N, 1);  R.Sz = NaN(N, 1);
R.azim_sp1 = NaN(N, 1);
for k = 1:N
    z = Z(k, :)';
    if any(~isfinite(z)) || norm(z) == 0, continue; end
    z = z / norm(z);
    if z(3) < 0, z = -z; end             % from the hole bottom to the collar
    y = up - dot(up, z) * z;
    if norm(y) < 1e-6                    % vertical hole: use the second axis of the frame
        y = [0; 1; 0] - dot([0; 1; 0], z) * z;
    end
    y = y / norm(y);
    x = cross(y, z);
    T = [x, y, z];
    s = T' * S * T;                      % stress in the (x, y, z) frame
    [V, D] = eig(s(1:2, 1:2));
    [d, o] = sort(diag(D), 'descend');
    v1 = V(:, o(1));                     % direction of sigma_p1 in the (x, y) plane
    R.S1p(k) = d(1);  R.S2p(k) = d(2);  R.Sz(k) = s(3, 3);
    R.azim_sp1(k) = mod(atan2d(v1(1), v1(2)), 180);   % from y towards x
end
R.bhb_margin = (3 * R.S1p - R.S2p) - P.UCS;
[stc, ok] = S3_Sub_kaga2003_discing(R.S1p, R.S2p, R.Sz, sm, 'max');
R.cd_margin = stc - P.T0;
R.cd_valid  = ok & isfinite(R.S1p);
R.BHB = R.bhb_margin > 0;
R.CD  = R.cd_valid & (R.cd_margin > 0);
R.label = repmat({'-'}, N, 1);
R.label(R.BHB & ~R.CD) = {'BHB'};
R.label(~R.BHB & R.CD) = {'CD'};
R.label(R.BHB & R.CD)  = {'BHB, CD'};
R.label(~isfinite(R.S1p)) = {''};
end
