function [summary, timing] = analyse_temperature()
% ANALYSE_TEMPERATURE Reproduce the 11-14 December 2026 room study.
% Run [summary,timing] = analyse_temperature from the repository root.
% All timestamps are local NZDT. This study spans no clock changes.
root = fileparts(mfilename('fullpath'));
file = fullfile(root,'temperature-log-20261211_132400.csv');
opts = detectImportOptions(file);
opts = setvartype(opts,{'sampleTime','weatherTime'},'string');
logData = readtable(file,opts);
t = datetime(logData.sampleTime,'InputFormat','yyyy-MM-dd HH:mm:ss');
w = datetime(logData.weatherTime,'InputFormat','yyyy-MM-dd''T''HH:mm');
room = logData.indoorC;
weather = logData.outdoorC;
gap = room - weather;
age = seconds(t - w);

% Verify the minute clock and the weather feed separately.
dt = seconds(diff(t));
assert(numel(t)==4321 && all(dt>=59 & dt<=61),'Check the indoor sampling interval.');
assert(all(isfinite(room) & isfinite(weather)) && all(age>=0),'Check input readings.');
update = [true;diff(w)~=seconds(0)];
assert(all(minutes(diff(w(update)))==15),'Unexpected weather timestamp interval.');
assert(all(diff(weather)==0 | update(2:end)),'Weather value changed within a timestamp.');
elapsed = hours(t - t(1));
assert(abs(elapsed(end)-72) < 1/60,'Expected about 72 hours.');

% Use each row once. Keep the last sample in the third 24-hour window.
window = 1 + (elapsed>=24) + (elapsed>=48);
labels = ["First 24 h";"Second 24 h";"Third 24 h";"Overall"];
v = zeros(4,6);
for k = 1:4
    keep = (window==k) | (k==4);
    v(k,:) = [nnz(keep),mean(room(keep)),mean(weather(keep)), ...
        mean(gap(keep)),min(gap(keep)),max(gap(keep))];
end
summary = array2table(v,'VariableNames',{'Samples','Indoor_C','Weather_C', ...
    'MeanGap_C','MinGap_C','MaxGap_C'});
summary = addvars(summary,labels,'Before',1,'NewVariableNames','Window');

% Match each distinct weather timestamp to the indoor sample in that minute.
% The first weather value predates the experiment. Do not extrapolate.
first = find(update);
minute = dateshift(t,'start','minute');
assert(numel(unique(minute))==numel(t),'Duplicate indoor minute.');
[found,loc] = ismember(w(first),minute);
idx = first(found);
matched = loc(found);
sameMinute = room(matched)-weather(idx);
firstLogged = gap(idx);
timing = table(w(idx),t(idx),firstLogged,sameMinute,sameMinute-firstLogged, ...
    'VariableNames',{'WeatherTime','FirstLoggedAt','FirstGap_C','MatchedGap_C','Change_C'});
disp(summary)
fprintf('Indoor %.2f to %.2f C, weather %.1f to %.1f C.\n', ...
    min(room),max(room),min(weather),max(weather));
fprintf('Room warmer in %d of %d rows. Weather age %.0f to %.0f seconds.\n', ...
    nnz(gap>0),numel(t),min(age),max(age));
fprintf('%d distinct weather times, %d matches. Mean gap by row %.6f C, matched %.6f C.\n', ...
    numel(first),height(timing),mean(gap),mean(sameMinute));
fprintf('Largest change from first logged to matched gap %.2f C.\n',max(abs(timing.Change_C)));

out = fullfile(root,'generated');
if ~isfolder(out)
    mkdir(out);
end
writetable(summary,fullfile(out,'summary.csv'));
writetable(timing,fullfile(out,'timing.csv'));

fig = figure('Visible','off','Color','white','Position',[50 50 1120 800]);
cleanup = onCleanup(@() close(fig));
tiles = tiledlayout(fig,2,1,'TileSpacing','compact','Padding','compact');
ax1 = nexttile(tiles);
plot(ax1,elapsed,room,'LineWidth',1.6,'Color',[0.81 0.29 0.08]);
hold(ax1,'on')
stairs(ax1,elapsed,weather,'LineWidth',1.6,'Color',[0 0.45 0.50]);
ylabel(ax1,'Temperature (^{\circ}C)')
title(ax1,'Room sensor and local weather, 11-14 December 2026')
legend(ax1,{'Indoor sensor','Weather feed'},'Location','southwest','Box','off')
ylim(ax1,[6 30])
ax2 = nexttile(tiles);
plot(ax2,elapsed,gap,'LineWidth',1.5,'Color',[0.08 0.27 0.39])
hold(ax2,'on')
yline(ax2,mean(gap),'--',sprintf('Mean %.2f C',mean(gap)),'LineWidth',1.2);
ylabel(ax2,'Difference (^{\circ}C)')
title(ax2,'Room temperature minus the weather value in each row')
xlabel(ax2,'Hours since 1:24 pm NZDT on 11 December')
for ax = [ax1 ax2]
    set(ax,'XLim',[0 elapsed(end)],'XTick',0:6:72,'YGrid','on','Box','off', ...
        'Color','white','XColor',[0.08 0.19 0.25],'YColor',[0.08 0.19 0.25],'FontSize',12)
    ax.Title.Color = ax.XColor;
    xline(ax,24,':')
    xline(ax,48,':')
end
exportgraphics(tiles,fullfile(out,'temperature.png'),'Resolution',160,'BackgroundColor','white')
end
