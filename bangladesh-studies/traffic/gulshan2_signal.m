% Signal timing for mixed traffic at Gulshan-2, Dhaka (four approaches, one phase each)
function gulshan2_signal
here = fileparts(mfilename('fullpath')); out = fullfile(here,'results'); if ~exist(out,'dir'), mkdir(out); end
% rows: medium truck, bus, car, motorcycle, autorickshaw, rickshaw, bicycle
% columns: directions 2, 5, 8, 11 (published classified counts)
N = [ 29  22   7   8
      38  11  38  13
     243 451 141 465
     261 220 206 326
      59  94  77  58
      22   7  10  14
     167  28  72  97];
pcu = [3 3 1 0.75 0.75 2 0.5];
q = pcu*N;                 % PCU/h per approach
veh = sum(N,1);            % vehicles per hour, all counted as one
s = 3600; lost = 4; nP = 4; L = nP*lost;
y = q/s; Y = sum(y);
C0 = (1.5*L + 5)/(1 - Y);  % Webster optimum cycle
Cw = round(min(C0, 240));
fprintf('PCU/h: %s   Y = %.3f   Webster cycle = %.0f s\n', mat2str(q), Y, C0);
plans = {'equal split, 120 s', 120, ones(1,4)
         'split by vehicle count, 120 s', 120, veh
         'split by PCU, 120 s', 120, q
         'split by PCU, Webster cycle', Cw, q};
fid = fopen(fullfile(out,'plans.csv'),'w');
fprintf(fid,'plan,cycle_s,green_dir2,green_dir5,green_dir8,green_dir11,delay_s_per_pcu,left_in_queue_pcu\n');
for i = 1:size(plans,1)
  C = plans{i,2}; w = plans{i,3}; g = (C - L)*w/sum(w);
  [dly, left] = average_runs(q, s, g, lost);
  fprintf(fid,'"%s",%d,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f\n', plans{i,1}, C, g, dly, left);
  fprintf('%-32s delay %6.1f s   left %5.1f\n', plans{i,1}, dly, left);
end
fclose(fid);
cyc = 100:10:240; dl = zeros(3,numel(cyc)); sat = [3400 3600 3800];
for k = 1:3
  for i = 1:numel(cyc)
    dl(k,i) = average_runs(q, sat(k), (cyc(i)-L)*q/sum(q), lost);
  end
end
T = [cyc' dl']; fid = fopen(fullfile(out,'delay_vs_cycle.csv'),'w');
fprintf(fid,'cycle_s,delay_s3400,delay_s3600,delay_s3800\n'); fprintf(fid,'%d,%.1f,%.1f,%.1f\n', T'); fclose(fid);
fig = figure('Visible','off','Position',[100 100 900 500],'Color','w'); hold on
sty = {'k--','r-','k-'};
for k = 1:3, plot(cyc, dl(k,:), sty{k}, 'LineWidth', 1.6); end
grid on; box on; xlabel('cycle length (s)'); ylabel('average delay (s per PCU)')
legend({'saturation flow 3400 PCU/h','3600 PCU/h','3800 PCU/h'},'Location','northeast')
title('Gulshan-2 through traffic, green split by PCU')
exportgraphics(fig, fullfile(out,'delay_vs_cycle.png'), 'Resolution', 200); close(fig)
end

function [dly, left] = average_runs(q, s, g, lost)
D = zeros(1,20); R = zeros(1,20);
for seed = 1:20, [D(seed), R(seed)] = one_hour(q, s, g, lost, seed); end
dly = mean(D); left = mean(R);
end

function [dly, left] = one_hour(q, s, g, lost, seed)
rng(seed); C = sum(g) + lost*numel(g);
starts = cumsum([0 g(1:end-1)+lost]) + lost;   % green start of each phase in the cycle
Q = zeros(1,4); area = 0; arrived = 0; lam = q/3600; mu = s/3600;
T = 4200; warm = 600; dt = 1;
for t = 0:T-1
  a = zeros(1,4);
  for i = 1:4, a(i) = poisson(lam(i)); end
  Q = Q + a;
  tc = mod(t, C);
  for i = 1:4
    ov = max(0, min(tc+dt, starts(i)+g(i)) - max(tc, starts(i)));  % green seconds in this step
    Q(i) = max(0, Q(i) - mu*ov);
  end
  if t >= warm, area = area + sum(Q)*dt; arrived = arrived + sum(a); end
end
dly = area/max(arrived,1); left = sum(Q);
end

function k = poisson(lam)
k = 0; p = rand; limit = exp(-lam);
while p > limit, k = k + 1; p = p*rand; end
end
