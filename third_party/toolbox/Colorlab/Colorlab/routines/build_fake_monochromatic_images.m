function  [imagesn,imagesT] = build_fake_monochromatic_images(refle,imind,lambdas,sigma,Ncol,T_l,Yo,Yw,a,g,tm)

%
% BUILD FAKE MONOCHROMATIC IMAGES builds N visualizable-monochromatic images from a spectral image.
% These are fake because truly monochromatic couldnt be represented at any display. 
% They are wide band so that they have lower saturation and hence they are reproducible in the display
% The spectral image is represented as an indexed image and a colorlab palette of reflectance
% The "monochromatic" images are located at certain bands with certain (non-zero) width (both in nm).
%  
% [images_true_n,images_true_T] = build_fake_monochromatic_images(reflect,im_ind,lambdas,sigma,Ncol,T_l,Yo,Yw,a,g,tm);
% 
% 

RT=refle;
imind;
band = lambdas;
num_bandas = length(band); 

nn = zeros(Ncol,3,num_bandas);
tam = size(imind);
images = zeros(tam(1),tam(2),3,num_bandas);

for i=1:num_bandas;
    i
    lamb = band(i);
    filt = exp(-(RT(:,1)-lamb).^2/sigma^2);
    RT_filt = RT;
    filt = repmat(filt,1,size(RT,2)-1);
    RT_filt(:,2:end) = RT_filt(:,2:end).*filt;
    [T,RR] = spec2tri(T_l,5,RT_filt,[RT_filt(:,1) ones(size(RT_filt(:,1),1),1)],Yo,Yw);
    imT = pal2true(imind,T);
    [imindN,TN]=true2pal(imT,Ncol);
    [nnn,saturat,Tn] = tri2val(TN,Yw,tm,a,g,8);
    imn = pal2true(imindN,nnn);
    imagesT(:,:,:,i) = imT;
    imagesn(:,:,:,i) = imn;
end
