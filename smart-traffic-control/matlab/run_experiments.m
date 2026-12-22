% Run every experiment in the report and save tables and figures.
here = fileparts(mfilename('fullpath'));
out = fullfile(here, 'results'); if ~exist(out,'dir'), mkdir(out); end
demands = 150:75:600; seeds = 1:10; greens = [15 20 30 45];
base = struct('greenFixed',30,'ambulance',false,'preempt',false);
D = zeros(numel(demands), 3); bestG = zeros(numel(demands),1);
for k = 1:numel(demands)
    % the fixed-time baseline is tuned per demand, so it is not a straw man
    f = zeros(numel(greens),1);
    for g = 1:numel(greens)
        o = base; o.greenFixed = greens(g);
        f(g) = mean(arrayfun(@(s) getfield(sim_grid('fixed',demands(k),100+s,o),'delay'), seeds));
    end
    [~, ib] = min(f); bestG(k) = greens(ib); o = base; o.greenFixed = bestG(k);
    % seeds 1-10 are held out from the tuning seeds 101-110
    modes = {'fixed','actuated','pressure'};
    for m = 1:3
        D(k,m) = mean(arrayfun(@(s) getfield(sim_grid(modes{m},demands(k),s,o),'delay'), seeds));
    end
    fprintf('demand %d done\n', demands(k));
end
T = table(demands', bestG, D(:,1), D(:,2), D(:,3), 'VariableNames', ...
    {'demand_vph','fixed_green_s','fixed_delay_s','actuated_delay_s','pressure_delay_s'});
writetable(T, fullfile(out,'delay_vs_demand.csv')); disp(T)

A = zeros(numel(seeds), 2);
for s = seeds
    for p = 0:1
        o = base; o.ambulance = true; o.preempt = logical(p);
        r = sim_grid('actuated', 450, s, o); A(s,p+1) = r.ambTime;
    end
end
writetable(table(seeds', A(:,1), A(:,2), 'VariableNames', {'seed','no_preempt_s','preempt_s'}), ...
    fullfile(out,'ambulance.csv'));
fprintf('ambulance mean: %.1f s without, %.1f s with preemption\n', mean(A(:,1)), mean(A(:,2)));

fig = figure('Color','w','Position',[100 100 900 520]);
plot(demands, D(:,1), 'k-o', demands, D(:,2), 'r-s', demands, D(:,3), 'k--^', 'LineWidth', 1.6);
grid on; xlabel('Arrival rate per entry road (vehicles/hour)');
ylabel('Mean queueing delay per vehicle (s)');
legend('Fixed time (tuned)','Actuated','Max pressure','Location','northwest');
set(gca,'FontSize',13,'Color','w','XColor','k','YColor','k');
exportgraphics(fig, fullfile(out,'delay_vs_demand.png'), 'Resolution', 200);

fig = figure('Color','w','Position',[100 100 900 450]);
b = bar(seeds, A, 'grouped'); b(1).FaceColor = [0.25 0.25 0.25]; b(2).FaceColor = [0.75 0.1 0.1];
xlabel('Run (random seed)'); ylabel('Ambulance crossing time (s)');
legend('Without preemption','With preemption','Location','northoutside','Orientation','horizontal');
set(gca,'FontSize',13,'Color','w','XColor','k','YColor','k');
exportgraphics(fig, fullfile(out,'ambulance.png'), 'Resolution', 200);
disp('ALL DONE')
