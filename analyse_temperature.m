function [summary, timing] = analyse_temperature()
% Compare the room sensor with the local weather over three days.
% Run [summary, timing] = analyse_temperature() to keep both tables.
% This only reads the saved log. It does not need a Bluetooth connection.

%% 1. Read the CSV file

% Find the folder this file is in, even if MATLAB is open somewhere else.
folder = fileparts(mfilename('fullpath'));
file = fullfile(folder, 'temperature-log-20261211_132400.csv');

% Read the times as text first. The two clocks use different formats.
options = detectImportOptions(file);
options = setvartype(options, {'sampleTime', 'weatherTime'}, 'string');
data = readtable(file, options);

% The weather time has a T between the date and time. Both clocks use NZDT.
roomTime = datetime(data.sampleTime, 'InputFormat', 'yyyy-MM-dd HH:mm:ss');
weatherTime = datetime(data.weatherTime, 'InputFormat', "yyyy-MM-dd'T'HH:mm");

room = data.indoorC;
weather = data.outdoorC;

%% 2. Check the readings and work out the gap

% A positive gap means the room was warmer than the weather estimate.
gap = room - weather;
weatherAge = seconds(roomTime - weatherTime);

% Subtract the start time so the graph starts at hour zero.
elapsed = hours(roomTime - roomTime(1));
checkLog(roomTime, weatherTime, room, weather, weatherAge);

%% 3. Make the two results tables

% The first table uses every row, even if a weather value repeats.
summary = summariseDays(elapsed, room, weather, gap);

% The second table uses each weather time once. This lets us check
% how much the delay in getting the weather updates affected the gap.
timing = matchTimes(roomTime, weatherTime, room, weather, gap);

disp(summary)
fprintf('Room warmer in %d of %d rows.\n', sum(gap > 0), numel(gap));
fprintf('Weather age: %.0f to %.0f seconds.\n', min(weatherAge), max(weatherAge));
fprintf('Mean gap using every row: %.6f C\n', mean(gap));
fprintf('Mean gap using %d matching minutes: %.6f C\n', ...
    height(timing), mean(timing.MatchedGap_C));

%% 4. Save the tables and plot

% Keep the original file separate from everything MATLAB creates.
output = fullfile(folder, 'generated');
if ~isfolder(output)
    mkdir(output);
end

writetable(summary, fullfile(output, 'summary.csv'));
writetable(timing, fullfile(output, 'timing.csv'));
plotStudy(elapsed, room, weather, gap, output);
end


function checkLog(roomTime, weatherTime, room, weather, weatherAge)
% Each assert stops here with a message if something looks wrong.

% We took one reading at the start and one each minute for 72 hours.
expectedRows = 72 * 60 + 1;
assert(numel(roomTime) == expectedRows, 'Expected 4,321 readings.');

% diff compares each time with the one before it. Allow a second either way.
interval = seconds(diff(roomTime));
assert(all(abs(interval - 60) <= 1), 'Check the spacing of the room readings.');
assert(abs(hours(roomTime(end) - roomTime(1)) - 72) < 1/60, ...
    'The log should cover about 72 hours.');

% Missing temperatures would make the averages unreliable.
assert(all(isfinite(room)), 'Check for missing room temperatures.');
assert(all(isfinite(weather)), 'Check for missing weather temperatures.');
assert(all(weatherAge >= 0), 'Check the two clocks.');

% The logger keeps the last weather value until a new update arrives.
% A repeated time is fine, but its temperature should stay the same.
minutesApart = minutes(diff(weatherTime));
sameUpdate = minutesApart == 0;
assert(all(sameUpdate | minutesApart == 15), 'Expected 15-minute weather updates.');

weatherChange = diff(weather);
assert(all(weatherChange(sameUpdate) == 0), ...
    'The weather value changed without a new timestamp.');
end


function summary = summariseDays(elapsed, room, weather, gap)
% The first three rows are 24-hour periods. Row 4 covers the whole test.
labels = ["First 24 h"; "Second 24 h"; "Third 24 h"; "Overall"];

% Make space for the six numbers we will calculate for each row.
summary = table(labels, 'VariableNames', {'Window'});
summary.Samples = zeros(4, 1);
summary.Indoor_C = zeros(4, 1);
summary.Weather_C = zeros(4, 1);
summary.MeanGap_C = zeros(4, 1);
summary.MinGap_C = zeros(4, 1);
summary.MaxGap_C = zeros(4, 1);

for row = 1:4
    % 'keep' has one true or false value for each reading.
    % For example, room(keep) picks just the readings marked true.
    if row == 1
        keep = elapsed < 24;
    elseif row == 2
        keep = elapsed >= 24 & elapsed < 48;
    elseif row == 3
        keep = elapsed >= 48;  % Include the final reading at 72 hours.
    else
        keep = true(size(elapsed));  % Use every reading for the overall mean.
    end

    summary.Samples(row) = sum(keep);
    summary.Indoor_C(row) = mean(room(keep));
    summary.Weather_C(row) = mean(weather(keep));
    summary.MeanGap_C(row) = mean(gap(keep));
    summary.MinGap_C(row) = min(gap(keep));
    summary.MaxGap_C(row) = max(gap(keep));
end
end


function timing = matchTimes(roomTime, weatherTime, room, weather, gap)
% Keep the first row where each new weather time appeared in the log.
% 'stable' keeps those times in the order we received them.
[updates, firstRow] = unique(weatherTime, 'stable');

% Ignore the seconds. For example, 13:30:02 belongs to the 13:30 minute.
roomMinute = dateshift(roomTime, 'start', 'minute');
assert(numel(unique(roomMinute)) == numel(roomMinute), ...
    'Two room readings fall in the same minute.');

% found says whether we have a room reading for each weather time.
% roomRow tells us where to find that reading. Zero means no match.
[found, roomRow] = ismember(updates, roomMinute);

% The first weather update came before we started logging. Skip it
% in both lists so we always compare readings for the same minute.
firstRow = firstRow(found);
roomRow = roomRow(found);

% Compare the gap when the update arrived with the gap at its own time.
firstGap = gap(firstRow);
matchedGap = room(roomRow) - weather(firstRow);
change = matchedGap - firstGap;

timing = table(weatherTime(firstRow), roomTime(firstRow), firstGap, ...
    matchedGap, change, 'VariableNames', ...
    {'WeatherTime', 'FirstLoggedAt', 'FirstGap_C', 'MatchedGap_C', 'Change_C'});
end


function plotStudy(elapsed, room, weather, gap, output)
% Use the same colours for each line and its average.
orange = [0.76 0.28 0.08];
teal = [0.00 0.43 0.47];
blue = [0.08 0.27 0.39];
ink = [0.08 0.19 0.25];

% Draw in the background so the checks can also run without a screen.
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [50 50 1200 800]);
% Close just this figure when the function finishes, even if saving fails.
cleanup = onCleanup(@() close(fig));
layout = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

% Top plot. Steps show that the weather value stays put between updates.
top = nexttile(layout);
plot(top, elapsed, room, 'Color', orange, 'LineWidth', 1.6);
hold(top, 'on')
stairs(top, elapsed, weather, 'Color', teal, 'LineWidth', 1.6);
ylim(top, [6 30])
yticks(top, 6:4:30)
ylabel(top, 'Temperature (^{\circ}C)', 'Color', ink)
title(top, 'Room sensor and local weather, 11–14 December 2026', 'Color', ink)
addAverage(top, room, orange, 'Room');
addAverage(top, weather, teal, 'Weather');

% Bottom plot. The gap uses the two temperatures saved in each row.
bottom = nexttile(layout);
plot(bottom, elapsed, gap, 'Color', blue, 'LineWidth', 1.6);
hold(bottom, 'on')
ylim(bottom, [6 16])
yticks(bottom, 6:2:16)
ylabel(bottom, 'Difference (^{\circ}C)', 'Color', ink)
xlabel(bottom, 'Hours since 1:24 pm NZDT on 11 December', 'Color', ink)
title(bottom, 'How much warmer was the room?', 'Color', ink)
addAverage(bottom, gap, blue, 'Gap');

% Leave space to the right of hour 72 for the average labels.
% The two vertical lines mark the start of the second and third days.
for ax = [top bottom]
    xlim(ax, [0 84])
    xticks(ax, 0:6:72)
    ax.Color = 'white';
    ax.XColor = ink;
    ax.YColor = ink;
    ax.FontSize = 12;
    ax.Box = 'off';
    ax.YGrid = 'on';
    ax.GridColor = ink;
    ax.GridAlpha = 0.14;
    xline(ax, 24, ':', 'Color', [0.55 0.62 0.66]);
    xline(ax, 48, ':', 'Color', [0.55 0.62 0.66]);
end

exportgraphics(layout, fullfile(output, 'temperature.png'), ...
    'Resolution', 200, 'BackgroundColor', 'white');
end


function addAverage(ax, values, colour, name)
% Draw a dotted line at one height from hour 0 to hour 72.
average = mean(values);
plot(ax, [0 72], [average average], ':', 'Color', colour, 'LineWidth', 2);

% Put the label beside the line so it never covers a reading.
% %.2f prints the average to two decimal places.
label = sprintf('%s mean\n%.2f °C', name, average);
text(ax, 73, average, label, 'Color', colour, 'FontSize', 12, ...
    'FontWeight', 'bold', 'VerticalAlignment', 'middle');
end
