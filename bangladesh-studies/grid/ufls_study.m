% Under-frequency load shedding (UFLS) study, single-area swing equation
% df/dt = f0/(2H) * (-loss + governor + shed - D*df/f0), powers in per unit of load
function ufls_study
here = fileparts(mfilename('fullpath')); out = fullfile(here,'results'); if ~exist(out,'dir'), mkdir(out); end
cases = struct('name',{'Peak','Off-peak'},'load',{13000,8000},'H',{5,3.5});
schemes = {'none','recorded2014','staged','adaptive'};
losses = 200:50:6000;                         % lost generation, MW
fid = fopen(fullfile(out,'survival.csv'),'w');
fprintf(fid,'case,scheme,largest_loss_survived_MW,largest_loss_percent\n');
for c = cases
  for s = schemes
    best = 0;
    for L = losses
      r = simulate(c, L, s{1});
      if r.ok, best = L; else, break; end
    end
    fprintf(fid,'%s,%s,%d,%.1f\n', c.name, s{1}, best, 100*best/c.load);
    fprintf('%-8s %-13s survives %5d MW\n', c.name, s{1}, best);
  end
end
fclose(fid);
% one event: 2000 MW lost at peak
L = 2000; fig = figure('Visible','off','Position',[100 100 900 500],'Color','w'); hold on
sty = {'k:','k--','k-','r-'};
fid = fopen(fullfile(out,'event_2000MW.csv'),'w');
fprintf(fid,'scheme,min_frequency_Hz,final_frequency_Hz,load_shed_MW,survived\n');
for k = 1:numel(schemes)
  r = simulate(cases(1), L, schemes{k});
  plot(r.t, r.f, sty{k}, 'LineWidth', 1.6);
  fprintf(fid,'%s,%.2f,%.2f,%.0f,%d\n', schemes{k}, r.fmin, r.fend, r.shed, r.ok);
end
fclose(fid);
yline(48,'r:','48 Hz: collapse'); ylim([47 51]); xlim([0 30]); grid on; box on
xlabel('time after the loss (s)'); ylabel('frequency (Hz)')
legend({'no shedding','2014 three stages','five stages','five stages + rate of change'},'Location','southeast')
title('2000 MW lost at 13 000 MW load')
exportgraphics(fig, fullfile(out,'frequency_2000MW.png'), 'Resolution', 200); close(fig)
end

function r = simulate(c, lossMW, scheme)
f0 = 50; D = 1; R = 0.05; Tg = 8; reserve = 0.03;   % assumed values
dt = 0.01; T = 60; delay = 0.2; n = round(T/dt);
switch scheme
  case 'none',         th = [];                         sh = [];
  case 'recorded2014', th = [48.9 48.8 48.7];           sh = [69 356 576]/c.load;
  otherwise,           th = [49.2 49.0 48.8 48.6 48.4]; sh = [0.05 0.05 0.07 0.08 0.10];
end
m = numel(th); timer = inf(1,m); done = false(1,m);
loss = lossMW/c.load; df = 0; pg = 0; shed = 0; armed = false; tFast = inf; fast = 0;
t = (0:n)*dt; f = f0*ones(1,n+1); collapsed = false;
for k = 1:n
  dfdt = f0/(2*c.H) * (-loss + pg + shed - D*(1-shed)*df/f0);
  df = df + dt*dfdt;
  target = min(max(-df/f0/R, 0), reserve);
  pg = pg + dt*(target - pg)/Tg;
  f(k+1) = f0 + df; now = t(k+1);
  for j = 1:m
    if ~done(j) && isinf(timer(j)) && f(k+1) <= th(j), timer(j) = now + delay; end
    if ~done(j) && now >= timer(j), shed = shed + sh(j); done(j) = true; end
  end
  if strcmp(scheme,'adaptive') && ~armed && f(k+1) <= th(1)
    armed = true;
    w = min(k, round(0.1/dt)); rocof = (f(k+1) - f(k+1-w))/(w*dt);
    deficit = -2*c.H*rocof/f0;
    if deficit > 0.10, fast = 0.6*(deficit - reserve); tFast = now + delay; end
  end
  if now >= tFast, shed = shed + fast; tFast = inf; end
  if f(k+1) < 48 || f(k+1) > 52
    collapsed = true; f(k+2:end) = NaN; break
  end
end
r.t = t; r.f = f; r.fmin = min(f); r.fend = f(find(~isnan(f),1,'last'));
r.shed = shed*c.load; r.ok = ~collapsed;
end
