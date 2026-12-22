% Battery and solar backup for load-shedding hours, one Dhaka flat
function backup_study
here = fileparts(mfilename('fullpath')); out = fullfile(here,'results'); if ~exist(out,'dir'), mkdir(out); end
p.load = 350;        % W: 3 fans, 4 LED lamps, router, laptop (assumed)
p.days = 365;
bat = 600:300:9000;  % nominal battery energy, Wh
outages = [2 4 6];   % hours of load shedding per day
ghi = 3.0;           % kWh/m2/day, December in Dhaka (design month)
fid = fopen(fullfile(out,'battery_needed.csv'),'w');
fprintf(fid,'outage_h,source,panel_W,battery_type,min_battery_Wh_for_95_percent,served_percent,grid_kWh_per_day\n');
types = {'lead-acid','LiFePO4'};
for h = outages
  for ty = 1:2
    for cfg = {{'grid',0},{'solar',400},{'solar',600},{'solar',800},{'solar',1200}}
      src = cfg{1}{1}; pv = cfg{1}{2}; found = false;
      for B = bat
        [served, gridkWh] = run_year(p, B, types{ty}, src, pv, h, ghi);
        if served >= 95, found = true; break; end
      end
      if ~found, B = NaN; end
      fprintf(fid,'%d,%s,%d,%s,%g,%.1f,%.2f\n', h, src, pv, types{ty}, B, served, gridkWh);
    end
  end
end
fclose(fid);
fig = figure('Visible','off','Position',[100 100 900 500],'Color','w'); hold on
pvs = [400 600 800 1200]; sty = {'k:','k--','k-','r-'};
for k = 1:4
  y = arrayfun(@(B) run_year(p, B, 'LiFePO4', 'solar', pvs(k), 4, ghi), bat);
  plot(bat/1000, y, sty{k}, 'LineWidth', 1.6);
end
yline(95,'r:','95 %'); grid on; box on; ylim([0 100])
xlabel('LiFePO4 battery, nominal (kWh)'); ylabel('outage energy supplied (%)')
legend({'400 W panel','600 W panel','800 W panel','1200 W panel'},'Location','southeast')
title('Solar charging only, 4 h load shedding per day, December sun')
exportgraphics(fig, fullfile(out,'served_vs_battery.png'), 'Resolution', 200); close(fig)
end

function [served, gridkWh] = run_year(p, B, type, src, pv, h, ghi)
rng(7);                                   % same weather and outages for every design
if strcmp(type,'LiFePO4'), dod = 0.9; etaC = 0.95; else, dod = 0.5; etaC = 0.80; end
etaI = 0.85; PR = 0.75; charger = 300;    % inverter, panel losses, grid charger (W)
cap = dod*B; e = cap; need = 0; got = 0; grid = 0;
shape = max(sin(pi*((0:23)+0.5-6)/12), 0); shape = shape/sum(shape);
w = [ones(1,6) 2*ones(1,12) 3*ones(1,6)];  % outages more likely in the evening
for d = 1:p.days
  H = ghi*min(max(1 + 0.3*randn, 0.3), 1.5);
  off = false(1,24); ww = w;
  for i = 1:h
    j = find(cumsum(ww) >= rand*sum(ww), 1); off(j) = true; ww(j) = 0;
  end
  for t = 1:24
    gpv = pv*PR*H*shape(t);                 % Wh from panel this hour
    if off(t)
      need = need + p.load;
      use = min(gpv, p.load);  spare = gpv - use;
      draw = min((p.load-use)/etaI, e); e = e - draw;
      got = got + use + draw*etaI;
      e = min(cap, e + spare*etaC);
    else
      e = min(cap, e + gpv*etaC);
      if strcmp(src,'grid')
        in = min(charger, (cap - e)/etaC); e = e + in*etaC; grid = grid + in;
      end
    end
  end
end
served = 100*got/need; gridkWh = grid/1000/p.days;
end
