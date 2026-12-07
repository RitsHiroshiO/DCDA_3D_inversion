function G = S3_Sub_inplane_stress(P, halfCut)
% S3_SUB_INPLANE_STRESS  For every borehole direction: principal stresses in the plane
%                 normal to the borehole axis, and the normal stress along the axis
%
%   G = S3_Sub_inplane_stress(P, halfCut)
%     P       : structure returned by S3_params()
%     halfCut : if true, set the half with Y < 0 to NaN (half-cut view of the inside)
%
%   In the principal stress coordinate system (X = sigma1, Y = sigma2, Z = sigma3),
%   with the unit vector of the borehole axis n = (nx, ny, nz):
%     Sz = sigma1*nx^2 + sigma2*ny^2 + sigma3*nz^2      (normal stress along the axis)
%     T  = (sigma1+sigma2+sigma3) - Sz                  (trace of the in-plane 2x2 tensor)
%     D  = sigma2*sigma3*nx^2 + sigma1*sigma3*ny^2 + sigma1*sigma2*nz^2
%                                                        (its determinant = n' * adj(sigma) * n)
%     dS = sqrt(T^2 - 4D) = S1 - S2                     (in-plane differential stress,
%                                                        the quantity measured by DCDA)
%     S1, S2 = (T +- dS)/2                              (in-plane maximum and minimum stress)
%
%   References: 3-D stress and Mohr circles: Jaeger, Cook & Zimmerman (2007)
%   "Fundamentals of Rock Mechanics", 4th ed.
%   DCDA: Funato & Ito (2017) IJRMMS 91:112-118, doi:10.1016/j.ijrmms.2016.11.002
%
%   Note: if the borehole axis is not parallel to a principal stress, anti-plane
%   shear stresses (tau_xz, tau_yz) also exist. The DCDA diameter change depends
%   only on the in-plane components, but the failure criteria for the borehole
%   wall and bottom ignore these shear stresses (an approximation).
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

if nargin < 2, halfCut = false; end
[phi, theta] = meshgrid(linspace(0, 2*pi, P.nGrid), linspace(0, pi, P.nGrid));
nx = sin(theta).*cos(phi);  ny = sin(theta).*sin(phi);  nz = cos(theta);
if halfCut
    cut = ny < 0;  nx(cut) = NaN;  ny(cut) = NaN;  nz(cut) = NaN;
end
s1 = P.sigma1;  s2 = P.sigma2;  s3 = P.sigma3;

G.nx = nx;  G.ny = ny;  G.nz = nz;
G.Sz = s1*nx.^2 + s2*ny.^2 + s3*nz.^2;
T    = (s1 + s2 + s3) - G.Sz;
D    = s2*s3*nx.^2 + s1*s3*ny.^2 + s1*s2*nz.^2;
G.dS = sqrt(max(T.^2 - 4*D, 0));
G.S1 = (T + G.dS)/2;
G.S2 = (T - G.dS)/2;
G.sigma_m = (s1 + s2 + s3)/3;
% Surface coordinates (distance from the origin = in-plane differential stress)
G.X = G.dS.*nx;  G.Y = G.dS.*ny;  G.Z = G.dS.*nz;
end
