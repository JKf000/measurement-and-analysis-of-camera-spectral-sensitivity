function [l,a,b,c] = XYZ2LAB(XYZ,SXYZ)
%XYZ,sample XYZ; SXYZ,source XYZ
for i=1:3
q(:,i)=(XYZ(i,:)./SXYZ(i));
if q(:,i)>(6/29)^3
    q(:,i)=q(:,i).^(1/3);
  else q(:,i)=(841/108)*q(:,i)+4/29;
end
end
l=116*q(:,2)-16;
a=500*(q(:,1)-q(:,2));
b=200*(q(:,2)-q(:,3));
 %C*
 c=sqrt(a.^2+b.^2);

end

