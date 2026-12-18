% Regression checks for the archived dataset. Run from the project root.
[stats,pairs] = analyse_temperature();
assert(isequal(stats.Samples,[1440;1440;1441;4321]))
ref = readtable(fullfile(fileparts(mfilename('fullpath')),'reference_means.csv'));
assert(max(abs(stats.Indoor_C-ref.Indoor_C)) < 1e-6)
assert(max(abs(stats.Weather_C-ref.Weather_C)) < 1e-6)
assert(max(abs(stats.MeanGap_C-ref.Gap_C)) < 1e-6)
assert(abs(stats.MinGap_C(4)-6.62) < 1e-8 && abs(stats.MaxGap_C(4)-15.53) < 1e-8)
assert(height(pairs)==288 && all(pairs.MatchedGap_C>0))
assert(abs(mean(pairs.MatchedGap_C)-9.766805556)<1e-8)
assert(abs(max(abs(pairs.Change_C))-0.59)<1e-8)
disp('All study checks passed.')
