% Run this after editing the MATLAB code.
% It reruns the study and checks that the answers still match this CSV.
% If a check fails, MATLAB stops and tells you which result changed.

[stats, pairs] = analyse_temperature();

%% Count the samples

% Day 3 includes the last reading, taken just after hour 72.
% The fourth row counts the whole log, not a fourth day.
expectedCounts = [1440; 1440; 1441; 4321];
assert(isequal(stats.Samples, expectedCounts), 'Check the 24-hour cutoffs.');

%% Compare the averages with a separate calculation

folder = fileparts(mfilename('fullpath'));
expected = readtable(fullfile(folder, 'reference_means.csv'));

% abs gives the size of the difference, whether it is positive or negative.
% Allow a tiny difference because the reference file rounds to six places.
tolerance = 0.000001;
roomError = abs(stats.Indoor_C - expected.Indoor_C);
weatherError = abs(stats.Weather_C - expected.Weather_C);
gapError = abs(stats.MeanGap_C - expected.Gap_C);

% all means every row has to pass, including the overall average.
assert(all(roomError < tolerance), 'The room averages changed.');
assert(all(weatherError < tolerance), 'The weather averages changed.');
assert(all(gapError < tolerance), 'The average gaps changed.');

% Check the smallest and largest gaps across all three days.
assert(abs(stats.MinGap_C(4) - 6.62) < tolerance, 'Check the smallest gap.');
assert(abs(stats.MaxGap_C(4) - 15.53) < tolerance, 'Check the largest gap.');

%% Check the weather times

% We have 289 updates. One came before the first room reading.
assert(height(pairs) == 288, 'Expected 288 matching minutes.');
assert(all(pairs.MatchedGap_C > 0), 'Check the matched temperatures.');

matchedMean = mean(pairs.MatchedGap_C);
biggestChange = max(abs(pairs.Change_C));
assert(abs(matchedMean - 9.766805556) < 1e-8, 'The matched average changed.');
assert(abs(biggestChange - 0.59) < tolerance, 'Check the timing differences.');

%% Check the saved files

output = fullfile(folder, 'generated');
assert(isfile(fullfile(output, 'summary.csv')), 'Missing summary.csv.');
assert(isfile(fullfile(output, 'timing.csv')), 'Missing timing.csv.');
assert(isfile(fullfile(output, 'temperature.png')), 'Missing temperature.png.');

disp('All study checks passed.')
