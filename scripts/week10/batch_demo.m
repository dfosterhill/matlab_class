%test code to demo batch operation

clear all
close all

x=1:1:10;
y=rand(size(x));
figure(1)
plot(x,y,'ro');
print -dpng -r300 batch_demo.png

%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"onright"}
%---
