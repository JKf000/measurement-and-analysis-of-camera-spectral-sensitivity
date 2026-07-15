
global CES1nm CEStype uvbbCCT cie1931xyz1nm cie1964xyz1nm CIETCS1nm s_linear s_lagrange s_spline s_sprague s_lowess 

FunPath='ColorTool';
addpath(FunPath);

CT_Version='V0.11';
method='IES';
cf=6.73; % cf=6.73  for  CIE-224-2017;    cf=7.54  for  IES TM-30-15

load uvbbCCT;
%1st column:cct; 2nd column:u; 3rd column:v
% function CCT = uv2CCT(uv)

load cie1931xyz1nm;
%function XYZ = SPD2XYZ(SPD, self_lum, sSPD)
% function SPD =RefSPD(T,wl,method)

        load s_linear;
        load s_lagrange;
        load s_spline;
        load s_sprague;
        load s_lowess;
% function SPD=luminantD(Tcp,wl,method,cmf)
% function SPD =RefSPD(T,wl,method)






