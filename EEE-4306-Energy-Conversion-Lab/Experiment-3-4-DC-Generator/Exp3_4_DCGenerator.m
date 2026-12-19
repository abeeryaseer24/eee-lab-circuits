% EEE 4306 Exp 3-4: DC generator curves from our lab readings (1450 rpm). Press Run.
cd(fileparts(mfilename('fullpath')));
Ifs=[0.100 0.145 0.165 0.188]; Es=[157 200 225 250];   % separately excited, no load
Ifp=[0.060 0.110 0.155 0.205]; Ep=[106 150 200 250];   % self excited, no load
IfL=[0.100 0.115 0.165 0.223]; IL=[0.19 0.22 0.29 0.36]; VT=[132 150 200 250]; % loaded, separately excited
RL=1/(1/4860+1/2400+1/1200);
ps=polyfit(Ifs,Es,1); pp=polyfit(Ifp,Ep,1);
fprintf('Slope sep %.0f ohm, self %.0f ohm, RL %.0f ohm\n',ps(1),pp(1),RL);
out='Exp3_4_Graphs.pdf';
f=figure('Color','w','Position',[50 50 700 450]);
plot(Ifs,Es,'ko-',Ifp,Ep,'rs-','LineWidth',1.4); grid on
xlabel('I_f (A)'); ylabel('E_0 (V)'); title('Open circuit characteristic, 1450 rpm');
legend('Separately excited','Self excited','Location','northwest');
exportgraphics(f,out);
clf; plot(Ifs,Es,'ko-',IfL,VT,'rs-','LineWidth',1.4); grid on
xlabel('I_f (A)'); ylabel('Voltage (V)'); title('No load E_0 and loaded V_T (separately excited)');
legend('E_0 (no load)','V_T (R_L = 687 \Omega)','Location','northwest');
exportgraphics(f,out,'Append',true);
clf; plot(IL,VT,'ko',[0 0.4],RL*[0 0.4],'r-','LineWidth',1.4); grid on
xlabel('I_L (A)'); ylabel('V_T (V)'); title('Loaded readings lie on the fixed load line');
legend('Readings','V_T = 687 I_L','Location','northwest');
exportgraphics(f,out,'Append',true);
