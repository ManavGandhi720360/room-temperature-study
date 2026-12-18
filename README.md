# Room temperature and local weather over 72 hours

How much warmer was my room than the local weather report? I logged a Bluetooth Low Energy sensor once a minute for three days and compared each reading with the latest weather value in the log.

**The room averaged 24.66°C and the local weather feed averaged 14.90°C.** The room was warmer in all 4,321 rows. The gap ranged from 6.62°C to 15.53°C.

[Download the nine-slide PowerPoint](Room_Temperature_Study.pptx?raw=true) · [Read my design log](design-log.md) · [Open the MATLAB code](analyse_temperature.m) · [View the CSV](temperature-log-20261211_132400.csv)

![Room and weather readings, with dotted lines at 24.66°C and 14.90°C. The lower plot shows the gap and its 9.76°C average.](temperature_preview.png)

The dotted lines show the three-day averages. The vertical lines mark 24 and 48 hours. The weather line has steps because the logger kept the last value between updates.

## Why the gap changed

| Time since start | Samples | Mean room | Mean weather | Mean gap |
|---|---:|---:|---:|---:|
| First 24 hours | 1,440 | 25.47°C | 16.12°C | 9.35°C |
| Second 24 hours | 1,440 | 24.64°C | 13.48°C | 11.16°C |
| Third 24 hours | 1,441 | 23.88°C | 15.10°C | 8.78°C |
| **Overall** | **4,321** | **24.66°C** | **14.90°C** | **9.76°C** |

The second period had the widest average gap even though the room had cooled. Compared with the first 24 hours, the outdoor average fell by 2.64°C and the indoor average fell by just 0.83°C.

The experiment ran from 13:24:00 on 11 December to 13:24:04 on 14 December 2026, New Zealand daylight time. Each 24-hour period starts at 13:24. The third includes the final sample. All calculations use the unrounded values.

## What happens when the timestamps line up?

The sensor recorded a reading every 59–61 seconds. The weather feed supplied only 289 distinct timestamps, each 15 minutes apart. The logger carried each weather value forward until the next update. That left a difference of 9 to 23 minutes between timestamps in the same row.

For example, the logger first used the 13:30 weather value at 13:39 on 11 December. The room cooled from 27.12°C to 26.53°C in those nine minutes. Compared with the same 17.5°C weather value, the gap changed from **9.62°C to 9.03°C**.

I compared two ways of calculating the mean gap.

- **As logged** · Subtract the weather value in each row from the room reading, then average all 4,321 differences. The result is 9.765°C.
- **Same clock minute** · Match each distinct weather timestamp to one indoor sample in the same minute. The first weather timestamp precedes the indoor log, leaving 288 matches. The result is 9.767°C.

The two averages differ by about 0.002°C. This comparison changes both timing and weighting. The extra digits show how closely the calculations agree. They say nothing about the sensor’s accuracy.

## Run the study

Download and unzip the repo or clone it. Open the folder containing the CSV in MATLAB and run this in the Command Window. The saved data is all you need.

```matlab
[summary, timing] = analyse_temperature();
```

Open `generated/temperature.png` to see the plot. MATLAB draws it in the background. Running the analysis again replaces the three files in `generated/` and leaves the original CSV alone.

| File | What it shows |
|---|---|
| `summary.csv` | Three 24-hour periods and the overall result |
| `timing.csv` | How each gap changed when I matched the two clocks |
| `temperature.png` | Both temperatures and the gap, with their averages |

The preview above is a separate rendering of the same data for GitHub.

### What does check_study do?

I use [check_study.m](check_study.m) after changing the code. It runs the analysis for me, so I can also start here.

```matlab
check_study
```

The analysis checks for missing readings, unexpected time gaps and weather values that changed without a new timestamp. The optional check then compares the answers with [averages calculated separately from the original log](reference_means.csv). It checks the sample counts, smallest and largest gaps, 288 matching minutes and saved files too.

If the checks pass, MATLAB prints `All study checks passed.` The expected numbers are specific to this log. They can catch a mistake in the code, but they can’t tell me whether the sensor itself was accurate.

### Try one small change

To see where matching the clocks made the biggest difference, run these lines after running `analyse_temperature` as shown above.

```matlab
% Look at the size of each change, ignoring the plus or minus sign.
changes = abs(timing.Change_C);

% Keep the row number of the largest change.
[biggestChange, row] = max(changes);

% The colon means show every column in that row.
disp(timing(row, :))
```

## What I’d try next

On all three mornings, the room reached its lowest temperature after the weather feed did. I’d repeat the test with a second sensor in another room and record when the windows were open or the PC was running. That would help me see which changes were specific to this room.

The weather feed is a local estimate. It can’t tell me exactly how warm it was outside the window. I also logged humidity, but I only used the two temperatures and timestamps here.
