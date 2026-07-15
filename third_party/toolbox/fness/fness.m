function f=fness(sol,b,A)
n=length(b);
x=sol(1:301);
for it=1:n
    d(it)=b(it)-A(it,:)*x';
end
f=sum(d.^2);

end