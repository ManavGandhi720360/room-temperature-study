# Temperature sensor design log

[Back to the study](README.md) · [Download the presentation](Room_Temperature_Study.pptx?raw=true)

## Initial ideas

Could I turn a temperature logger into two or three mini projects? I wanted to try filtering a noisy signal in LTspice, simulate a logger in Wokwi and then collect real readings. I had Arduino C and Python in mind at the start. I ended up using MATLAB for the plots and the room test.

## Aim

I’m building a simulated temperature logger for a bench test. I want to see how much a small electronics enclosure warms up and when its temperature levels off. The logger will record timestamped readings so I can plot the warm-up and see how filtering affects what I can read from the graph.

## How much smoothing is useful?

I started with a 10 kΩ resistor and a capacitor in LTspice. I stepped the input from 1 V to 2 V and timed how long the output took to get to 1.9 V. That’s 90% of the way through the change.

The 1 µF capacitor took about 23 ms. The 4.7 µF capacitor took about 108 ms. I expected the second one to take 4.7 times as long because I kept the resistance the same.

![LTspice cursors at about 23 and 108 milliseconds](tests/filter.png)

Then I added a sine wave to the input to see how much ripple came through. I tried 2.2 µF as a middle ground. I read the peaks and troughs near 480 ms, once the output had settled.

| Capacitor | Peak | Trough | Peak-to-peak ripple | Calculated time to 90% |
|---|---:|---:|---:|---:|
| 1.0 µF | 2.0078 V | 1.9922 V | 15.6 mV | 23 ms |
| 2.2 µF | 2.0036 V | 1.9964 V | 7.2 mV | 51 ms |
| 4.7 µF | 2.0016 V | 1.9984 V | 3.2 mV | 108 ms |

I used about 2.3 × R × C for the last column. Going from 1 to 2.2 µF cut the ripple by about 54%. Going up to 4.7 µF smoothed it further, but more than doubled the wait compared with 2.2 µF.

## Trying the same idea in MATLAB

I recorded simulated readings in Wokwi and plotted them in MATLAB. The temperature went from about 24 °C to 28 °C. I tried a moving average using the latest three readings and an exponential average that gave half the weight to the newest reading.

![Simulated readings with the two averages following the warm-up](tests/smoothing.png)

Both curves smoothed out the jumps. At the sharp peak around 40 seconds, both were still catching up. What I liked about trying this in MATLAB was that I could change the filter and use the same readings again.

## The first hour in my room

My room gets quite hot. I already had a Xiaomi sensor, so I connected it to MATLAB over Bluetooth. I took a few readings a minute apart, then let it run for an hour while I worked on my laptop. I saved temperature, humidity and timestamps to a CSV file. I used Open-Meteo for the outdoor estimate.

![First hour, with the room just above 23 degrees and the weather estimate close to 16](tests/first-hour.png)

The room stayed between 23.17 and 23.39 °C and the outdoor estimate ranged from 15.7 to 15.9 °C. The setup worked. I still wanted to see what happened overnight.

## A separate 24-hour test

I left a spare laptop running within Bluetooth range. My room averaged 24.20 °C and the weather feed averaged 16.14 °C. This was a trial before the three-day log.

![The 24-hour trial, showing the evening rise in red and overnight drop](tests/first-day.png)

I was mostly gaming that evening. My room stayed near 26 °C even as it cooled outside. I went for dinner around 8 pm and the room cooled by about half a degree. It warmed up again when I came back.

Overnight, the room cooled quickly at first and then levelled off. By morning it was warming up outside while my room was still near its lowest temperature.

## Why I ran it for three days

One day showed me what happened that day. I wanted to see if the same things happened on the next two. Three days seemed manageable. A week meant leaving the laptop on, keeping Bluetooth connected and hoping the sensor battery would last. I’d rather repeat a three-day test if I need more data.

All three mornings followed the same order. The outdoor estimate reached its low first and my room reached its low later. The time between the two varied.

| Morning | First outdoor low | First room low | Time apart |
|---|---:|---:|---:|
| 12 Dec | 4:30 am | 7:14 am | 2 h 44 min |
| 13 Dec | 3:15 am | 6:23 am | 3 h 8 min |
| 14 Dec | 5:45 am | 6:57 am | 1 h 12 min |

I used the first occurrence of each low between midnight and noon, using the weather feed’s own timestamps. It updates every 15 minutes, so I wouldn’t use these gaps as a fixed delay for the room.

I think the PC and the closed windows could explain some of the evening heat. I didn’t log either, so next time I’d record when I was gaming and when I opened a window. I’d also put a second sensor in the living room to see if the same pattern shows up there.

[See the three-day results and MATLAB instructions](README.md)
