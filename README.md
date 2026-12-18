# Room temperature and local weather over 72 hours

How much warmer was my room than the local weather report? I logged a Bluetooth Low Energy sensor once a minute for three days and compared each reading with the latest weather value in the log.

**The room averaged 24.66°C and the local weather feed averaged 14.90°C.** The room was warmer in all 4,321 rows. The gap ranged from 6.62°C to 15.53°C.

[Download the four-slide PowerPoint](Room_Temperature_Study.pptx) · [Read the MATLAB analysis](analyse_temperature.m) · [Inspect the raw log](temperature-log-20261211_132400.csv)

![Room temperature in orange and local weather in teal across 72 hours. The largest separation occurred during the second night.](temperature_preview.png)

## Why the gap changed

| Time since start | Samples | Mean room | Mean weather | Mean gap |
|---|---:|---:|---:|---:|
| First 24 hours | 1,440 | 25.47°C | 16.12°C | 9.35°C |
| Second 24 hours | 1,440 | 24.64°C | 13.48°C | 11.16°C |
| Third 24 hours | 1,441 | 23.88°C | 15.10°C | 8.78°C |
| **Overall** | **4,321** | **24.66°C** | **14.90°C** | **9.76°C** |

The second period had the widest average gap even though the room had cooled. Compared with the first 24 hours, the outdoor average fell by 2.64°C and the indoor average fell by just 0.83°C.

The experiment ran from 13:24:00 on 11 December to 13:24:04 on 14 December 2026, New Zealand daylight time. The windows start at 13:24 each day. The third includes the final sample. All calculations use the unrounded values.

## What happens when the timestamps line up?

The sensor recorded a reading every 59–61 seconds. The weather feed supplied only 289 distinct timestamps, each 15 minutes apart. The logger carried each weather value forward until the next update. That left a difference of 9 to 23 minutes between timestamps in the same row.

For example, the logger first used the 13:30 weather value at 13:39 on 11 December. The room cooled from 27.12°C to 26.53°C in those nine minutes. Compared with the same 17.5°C weather value, the gap changed from **9.62°C to 9.03°C**.

I compared two ways of calculating the mean gap.

- **As logged** · Subtract the weather value in each row from the room reading, then average all 4,321 differences. The result is 9.765°C.
- **Same clock minute** · Match each distinct weather timestamp to one indoor sample in the same minute. The first weather timestamp precedes the indoor log, leaving 288 matches. The result is 9.767°C.

The two averages differ by about 0.002°C. This comparison changes both timing and weighting. The extra digits show how closely the calculations agree. They say nothing about the sensor’s accuracy.

## Run the study

Download or clone the repository, open its root folder in a recent version of MATLAB and run the following command. The analysis uses the saved CSV, so it requires no live sensor or weather API connection.

```matlab
check_study
```

This runs [analyse_temperature.m](analyse_temperature.m) and checks the results against [reference_means.csv](reference_means.csv), the expected sample counts, the extreme gaps and the matched average. The reference values come from a separate calculation on the raw CSV. The preview above is a static chart of the recorded values.

The function writes three files into `generated/`.

| File | Contents |
|---|---|
| `summary.csv` | Sample counts, means and extreme differences by period |
| `timing.csv` | The first logged gap and same-minute gap for each matched weather timestamp |
| `temperature.png` | Full-resolution plots of both temperature series and the gap over time |

To inspect the row with the biggest timing effect, run this after the checks.

```matlab
[~, k] = max(abs(pairs.Change_C));
disp(pairs(k,:))
```

## Limits and next experiment

The weather feed describes local conditions. It cannot establish the temperature right outside the room. Three days of data also cannot isolate the effects of sunlight, ventilation or equipment heat.

For a repeat experiment, I would compare two sensors side by side to measure their offset, put one outside in a shaded, ventilated position and log both on a shared clock. I would record window openings so I could compare cooling rates before and after each event.

The [original CSV](temperature-log-20261211_132400.csv) includes indoor and outdoor relative humidity in percent. This analysis uses only the two timestamps and the temperature columns in degrees Celsius.
