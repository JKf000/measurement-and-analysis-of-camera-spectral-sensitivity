function [Y,newmap] = cmunique2(im)

%
% CMUNIQUE2: indexed image and palette with minimum number of distinct colors in true color image.
%
% CMUNIQUE2 fixes the issues with large palettes (or large color images) in the original cmunique.m that comes with Matlab.
% CMUNIQUE2 solves the issue by simply rearranging the array and
% identifying the distinct rows. Therefore (as opposed to cmunique) it is
% restricted to work with true-color inputs (3d-arrays).
% 
% This error in cmunique was identified by Maria Jose Luque and solved by Walter Roberson in 2017.
% In 2018 the error was still present in Matlab's cmunique.m
%
% SYNTAX:
%
%  [im,map] = cmunique2(im3);
%
%  INPUT: 
%
%    - im3 = true-color image (m*n*3 array -uint8, uint16, or double-)
%
%  OUTPUT:
%
%    - im  = indexed image (m*n array of integers) 
%            This image is made of uint8, uint18 or double real numbers 
%            depending on the number of distinct colors.
%
%    - map = colormap (C*m matrix).  
%            This colormap inherits the nature (uint8, uint16 or double) from
%            data in the true-color input. Therefore, in principle, it
%            IS NOT in the [0,1] range of regular Matlab colormaps.
%            The user has to check the convenience of further normalizations to the [0,1] range. 
%               

%
% https://it.mathworks.com/matlabcentral/answers/324344-why-an-error-occurs-in-cmunique-with-images-with-colour-palettes-larger-than-256-256-colours
% 

[newmap, ~, uidx] = unique( reshape(im, [], 3), 'rows');
Y = reshape(uidx, size(im, 1), size(im, 2) );
mlen = length(newmap);
if mlen <= 256
  Y = uint8(Y - 1);
elseif mlen <= 65536
  Y = uint16(Y - 1);
%else leave it as-is
end