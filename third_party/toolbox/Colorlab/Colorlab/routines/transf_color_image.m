function imaATD = transf_color_image(ima_LMS,Mlms2atd)

% TRANSF_COLOR_IMAGE transforms tristimulus images from one color space to another.
% 
% 
%
% INPUT:
%
%     image1 = m*n*3 array with a tristimulus image in space 1.
%        M12 = 3*3 matrix with transform from color space 1 to color space 2.
%
% OUTPUT:
%
%     image2 = m*n*3 array with a tristimulus image in space 2.
%
% SYNTAX:     image2 = transf_color_image(image1,M1)
%
%

imaATD = ima_LMS;

imaATD(:,:,1) = Mlms2atd(1,1)*ima_LMS(:,:,1) + Mlms2atd(1,2)*ima_LMS(:,:,2) + Mlms2atd(1,3)*ima_LMS(:,:,3);
imaATD(:,:,2) = Mlms2atd(2,1)*ima_LMS(:,:,1) + Mlms2atd(2,2)*ima_LMS(:,:,2) + Mlms2atd(2,3)*ima_LMS(:,:,3);
imaATD(:,:,3) = Mlms2atd(3,1)*ima_LMS(:,:,1) + Mlms2atd(3,2)*ima_LMS(:,:,2) + Mlms2atd(3,3)*ima_LMS(:,:,3);
