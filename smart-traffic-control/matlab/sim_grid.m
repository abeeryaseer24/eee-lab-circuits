function r = sim_grid(mode, demand, seed, opt)
%SIM_GRID Queue simulation of a 4-by-4 signalised street grid, 1 s steps.
%  mode   'fixed' | 'actuated' | 'pressure'
%  demand arrival rate at each boundary entry, vehicles per hour
%  opt    fields: greenFixed, ambulance (true/false), preempt (true/false)
N = 4; T = 3600; warm = 600;
sat = 0.5;      % saturation flow, veh/s per approach
lost = 4;       % yellow plus all-red, s
travel = 15;    % link travel time, s
minG = 10; maxG = 60;
pTurn = 0.15;   % probability of turning left, and of turning right
rng(seed);
% approach index = direction of travel: 1 east, 2 south, 3 west, 4 north
dr = [0 1 0 -1]; dc = [1 0 -1 0];
q = zeros(N,N,4); credit = zeros(N,N,4);
pipe = zeros(N,N,4,travel+1);
phase = ones(N,N);          % 1 = east-west green, 2 = north-south green
age = zeros(N,N); clearT = zeros(N,N);
waitSum = 0; entered = 0;
amb = struct('r',2,'c',1,'t',900,'timer',travel,'active',false,'done',false,'time',NaN);
for t = 1:T
    slot = mod(t, travel+1) + 1;
    q = q + pipe(:,:,:,slot); pipe(:,:,:,slot) = 0;
    % boundary arrivals (same random stream for every controller)
    a = rand(N,4) < demand/3600;
    for k = 1:N
        q(k,1,1) = q(k,1,1) + a(k,1);  q(1,k,2) = q(1,k,2) + a(k,2);
        q(k,N,3) = q(k,N,3) + a(k,3);  q(N,k,4) = q(N,k,4) + a(k,4);
    end
    if t > warm, entered = entered + sum(a(:)); end
    u = rand(N,N,4,2);
    if opt.ambulance && t == amb.t, amb.active = true; end
    for i = 1:N
        for j = 1:N
            age(i,j) = age(i,j) + 1;
            qEW = q(i,j,1) + q(i,j,3); qNS = q(i,j,2) + q(i,j,4);
            cur = phase(i,j); want = cur;
            switch mode
                case 'fixed'
                    if age(i,j) >= opt.greenFixed + lost, want = 3 - cur; end
                case 'actuated'
                    on = qEW; off = qNS; if cur == 2, on = qNS; off = qEW; end
                    if age(i,j) >= minG + lost && off > 0 && (on == 0 || age(i,j) >= maxG)
                        want = 3 - cur;
                    end
                case 'pressure'
                    if age(i,j) >= minG + lost && mod(age(i,j), 5) == 0
                        P = zeros(1,2);
                        for d = 1:4
                            ni = i + dr(d); nj = j + dc(d); down = 0;
                            if ni >= 1 && ni <= N && nj >= 1 && nj <= N, down = q(ni,nj,d); end
                            g = 1 + (d == 2 || d == 4);
                            if q(i,j,d) > 0, P(g) = P(g) + q(i,j,d) - down; end
                        end
                        if P(3-cur) > P(cur), want = 3 - cur; end
                    end
            end
            if opt.preempt && amb.active && i == amb.r && j == amb.c, want = 1; end
            if want ~= cur
                phase(i,j) = want; age(i,j) = 0; clearT(i,j) = lost;
            end
            if clearT(i,j) > 0
                clearT(i,j) = clearT(i,j) - 1;
                continue
            end
            for d = 1:4
                if (1 + (d == 2 || d == 4)) ~= phase(i,j), credit(i,j,d) = 0; continue, end
                credit(i,j,d) = min(credit(i,j,d) + sat, 1);
                if credit(i,j,d) >= 1 && q(i,j,d) > 0
                    q(i,j,d) = q(i,j,d) - 1; credit(i,j,d) = 0;
                    nd = d;
                    if u(i,j,d,1) < pTurn, nd = mod(d,4) + 1;
                    elseif u(i,j,d,1) < 2*pTurn, nd = mod(d+2,4) + 1; end
                    ni = i + dr(nd); nj = j + dc(nd);
                    if ni >= 1 && ni <= N && nj >= 1 && nj <= N
                        s = mod(t + travel, travel+1) + 1;
                        pipe(ni,nj,nd,s) = pipe(ni,nj,nd,s) + 1;
                    end
                end
            end
        end
    end
    % ambulance drives east along row 2 and waits behind any queue on red
    if amb.active
        if amb.timer > 0
            amb.timer = amb.timer - 1;
        elseif phase(amb.r,amb.c) == 1 && clearT(amb.r,amb.c) == 0 && q(amb.r,amb.c,1) <= 1
            amb.c = amb.c + 1; amb.timer = travel;
            if amb.c > N, amb.active = false; amb.done = true; amb.time = t - amb.t; end
        end
    end
    if t > warm, waitSum = waitSum + sum(q(:)); end
end
r.delay = waitSum / max(entered,1);   % mean queueing time per entering vehicle, s
r.leftover = sum(q(:));
r.ambTime = amb.time;
end
