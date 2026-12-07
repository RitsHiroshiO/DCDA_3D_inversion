function hl = S3_Sub_apply_view(P, ax, az, el)
% S3_SUB_APPLY_VIEW  Apply view angle, lighting and font size according to P
%
%   hl = S3_Sub_apply_view(P, ax, az, el)
%     P.lighting = 'none' | 'soft' | 'full'   (set in S3_params.m)
%     hl : handle of the light created (empty for 'none'). Used in movies to
%          keep the light at the camera: camlight(hl, 'headlight')
%
%   Note on lighting:
%     With lighting, the shaded side becomes darker and the side facing the
%     light becomes whiter by specular reflection. In figures where colour
%     carries meaning (for example, white = boundary), these changes cannot be
%     separated from changes in value, so the default is 'none'.
%     'soft' uses strong ambient light, weak diffuse light and no specular
%     reflection.
%
%      Ogasawara et al. (2026), DCDA_3D_inversion.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_3D_inversion
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini). Equations, coefficients and
%      references were checked against the original papers.

view(ax, az, el);
srf = findobj(ax, 'Type', 'surface');
hl  = gobjects(0);
switch P.lighting
    case 'none'
        lighting(ax, 'none');
    case 'soft'
        set(srf, 'AmbientStrength', 0.7, 'DiffuseStrength', 0.35, ...
                 'SpecularStrength', 0, 'BackFaceLighting', 'lit');
        hl = camlight(ax, 'headlight');
        lighting(ax, 'gouraud');
    case 'full'
        hl = camlight(ax, 'headlight');
        lighting(ax, 'gouraud');
    otherwise
        error('P.lighting must be none, soft or full.');
end
S3_Sub_set_fonts(ancestor(ax, 'figure'), P.fontSize);
end
