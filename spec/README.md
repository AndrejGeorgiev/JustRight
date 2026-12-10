# Antidrink

A personal iPhone app that helps me keep my drinking under control.

When I go out, I start a session. The app counts every drink I have and shows me, at a glance, how many I've had, roughly how many calories they add up to, and how much I've spent. It nudges me throughout the night to log what I drink, and reminds me during the day not to overdo it.

The point is to stay aware. A number I can see on my lock screen, which gets harder to ignore as it climbs, should make it easier to stop in time.

The app is for me only. It runs on my own phone and is not meant for the App Store.

## Features

The app is kind of split into 2 parts: the Day Phase and the Night Shift.

### 1. Day Phase

When I know I will drink some day, I can start a "session", even during the day. I go to the app and click "Today I will drink". This starts the Day Phase.

During the day it sends me a few reminders that I should be careful not to overdrink tonight. Not every hour, that's too much. A few, getting stronger towards the evening: 12, 16, 19 and 21 h. I can change the times in settings. Maybe it even sends me pictures I have of myself in bad positions after drinking.

While the Day Phase is on, the home screen shows it, with the next reminder time. From there I start the Night Shift, or tap "Not drinking today" to stop the reminders.

This is simply to get me in the mood to not go overboard, and it is the least important part of the app.

### 2. Night Shift

Then comes the Night Shift. I start it manually from the app. iOS ends a Live Activity after 8 hours, so if the night goes longer, I open the app and restart it. The session ends only when I tap End, and the app asks "End the night?" first, so I can't end it by mistake.

Nights are not saved. When I end the night, it's gone. No history.

#### 2.1 Live Activity

In the Night Shift we must have those large Live Activities, like when Wolt delivers. It must be as big as iOS allows, on the lock screen and in the Dynamic Island.

I picked design B (the wave). It shows:
- the colour (blue, green, yellow, red), based on the wave (see 2.4)
- first line: when I will be "just right", counting down live (see 2.4)
- second line: in how many minutes I can have my next drink, counting down live
- a small version of the wave, with the green "just right" band and a "now" marker
- how many calories I had and how much money I spent (denars), BIG
- how many drinks I had, just for reference
- one "Add drink" button

THE CALORIES AND MONEY MUST BE ON THE LIVE ACTIVITY, and they must stand out. This will discourage me from drinking more.

The pictures are not on the Live Activity all the time. They come with the photo reminders (see 2.5).

How it refreshes: the countdown ticks live by itself. Everything else (colour, wave, calories, money, count) only changes when the app sends an update. That happens when I add a drink and when the app is open (tapping a drink reminder opens it). Without new drinks the wave only goes down, so between updates the colour can only be too strict, never too relaxed.

A large home-screen widget with the same info would be nice too.

#### 2.2 Adding drinks

There must be an easy way for me to add drinks:
- On the Live Activity, one "Add drink" button. It opens the app (after Face ID), where I pick what I had.
- The drink reminder opens Add drink when I tap it (see 2.5).

Beer, wine and shot (my drink types) are the quick adds, each with an icon. Next to them is "All": a big screen with a search bar and every drink, my own types plus a catalog of cocktails, beers, wines and spirits (Mojito, Aperol Spritz, Negroni, rakija, mastika...). Catalog drinks come with a typical size, alcohol, calories and price, and count by their alcohol (a Mojito counts as 0.8 beers).

In the app, adding a drink means: pick the drink type, the size (its normal size, a common size around it, or any size in litres for a custom drink), how many, and when (now, 15 min ago or 30 min ago, for drinks I forgot to log). Before I confirm, it shows what this adds: calories, money, and when my next drink would be.

#### 2.3 The reference number

If a human had a fixed number of drinks, let's say 4, and that always got him just right, it would be easy. But that is not what happens. Sometimes 4 drinks are enough, sometimes you barely feel them, and sometimes they are too much. So we cannot simply go like that. We must be flexible, and this is what this app helps with.

We will USE a number as a reference point, but it's not a blocker. The app shows my count against the number, e.g. "4 / 6 beers". But this does not block me or anything, and it does not decide the colour. The wave does (see 2.4).

The number is set in settings, one per drink type. For example: 6 beers, 5 wines, 4 shots.

The numbers also say how drinks convert into each other. 6 beers = 4 shots, so with beer as my default, 1 shot counts as 1.5 beers.

#### 2.4 The wave

Now there is another theory. When you drink you feel good, and with each next drink you feel better and better, but eventually there is a turning point. By the time you hit it, it is too late.

So this app also needs to show me some sort of "graph" or "wave" that tells me how big of a wave will hit me. For example, if I drink 3 drinks in 3 seconds, there needs to be a HUGE wave coming towards me in the next hour or two. Something that tells me: "Hey, I know you want another drink, but wait 30 minutes, because a huge wave will hit you then and you will be JUST RIGHT. SO COOL OFF."

"Just right" is a range, not a line: a little below or above is fine. The middle is the top of the wave after 5 beers in 3 hours, my perfect night. The range goes 15% below and above it (changeable in settings). On the chart it is a green band.

"Just right" has its own drink type in settings (5 beers). Changing my default drink to shots does not change it, so the wave and the colours stay the same.

The wave decides the colour, by where it is heading:
- Blue, "Warming up": below the range, and what I drank won't get me into it.
- Green, "Just right": in the range, or on the way into it.
- Yellow, "Slow down": heading above the range.
- RED, "Overboard": above the range.

This catches the case where I drink fast and feel fine, but the wave is still coming.

The wave also tells me when I can have my next drink: "Next drink in 25 min". That is the time until one more drink would not push the wave above the range.

This is only an estimate, not exact science. It's a reference point, nothing more. It is never used to decide if I can drive.

For the estimate we hardcode my body: male, 174 cm, 68 kg.

The app also tells me when I will be "just right" with what I already had. This is the most important number, so it comes first, above the next drink, just as big and in the same colour. It shows "Just right in 20 min" while the wave is still coming, "Now" when I'm in the range, or "Not yet" (the drinks so far won't get me there). If the wave is heading above the range, that matters more: it shows "Overboard in 19 min" with a warning sign. Once I'm above it, it shows only "OVERBOARD" in extra bold red, never a countdown. It is everywhere: the app, the lock screen (first line), the Dynamic Island and the home-screen widget.

#### 2.4.1 Food

Food in the stomach slows the alcohol down, so the wave comes later and peaks lower. Water does not change the wave, so there is no water tracking.

On the Night Shift screen I tap "Food", pick the meal and the time I ate (it can be before the night started, like dinner before going out):
- Snack (sandwich, chips, burek): about 40% slower, effect for 1.5 hours
- Normal meal: about 60% slower, effect for 3 hours
- Big meal (heavy, fatty, a lot): about 70% slower, effect for 4 hours

A small part of the alcohol also never reaches the blood after a meal. The effect fades over the time above. Meals show on the wave as a fork and knife.

My "just right" night includes a normal meal an hour before (changeable in settings, also to "empty stomach"). So if I forget to log dinner, the app is stricter, not looser.

#### 2.5 Reminders during the Night Shift

There are three kinds, each separate:

- Drink reminder: "Did you add your drinks?" Every 15 minutes (changeable, or off). No buttons: tapping it opens the app on Add drink.
- Photo reminder: one of my photos with its own quote. Every 30 minutes (changeable, or off). The photos take turns.
- Quote reminder: a quote from the list for the colour I'm in, and where the wave is ("Just right. Stay here.", "OVERBOARD. Stop for now."). The higher the wave, the more often: blue 20, green 15, yellow 10, red 10 minutes (all changeable).

If two would arrive at the same minute, one moves a few minutes later.

### 3. Drink types

In settings I configure each drink type once:
- calories
- price in denars
- size and alcohol %, for the wave (my beer: 0.5 L, 5%)
- my reference number (see 2.3)

The app adds them up.

I usually drink only beers or only shots in one night. So I pick a default drink, and the app counts everything in that drink. If my default is beer and I have a shot, the shot counts as 1.5 beers (see 2.3).

### 4. Pictures and quotes

Each photo has its own quote, written under it in Settings › Photos. My photos come built into the app (not in git, they are private).

For the quote reminders there is one list of quotes per category: Day (the day reminders), Blue, Green, Yellow and Red (the quote reminders in that colour). So a red one gets a "stop" quote, a green one a "stay here" quote.

I manage the pictures and the quotes inside the app, in Settings. I can add and delete them any time, no reinstall needed. Pictures come from my photo library. The app starts with a few sample pictures and quotes, which I replace with my own.

### 5. Testing

In settings there is a Testing section:
- Clock speed: normal, 10×, 30× or 60× faster. Everything in the app runs faster: the wave, the countdown and all reminders. Ending the night puts the clock back on real time.
- "Send a drink / photo / quote / day reminder now": they arrive after 5 seconds, so I can see how they look.

## Screens

The mockups are here: https://claude.ai/artifact/MoWyX8Qyca3GxoVAqoXkHK

1. Home: "Today I will drink" and "Start Night Shift now". While the Day Phase is on, it shows that instead.
2. Night Shift: the countdown, the big wave, calories and money, tonight's drinks, "Add drink", settings and "End". Long-pressing a drink deletes it, for mistakes.
3. Add drink: drink type, how many, when, and what it adds.
4. Settings: drink types, default drink, reminder intervals, "just right", day reminder times, photos, quotes, my body (fixed).
5. Edit drink type: name, size, alcohol %, calories, price, limit, default drink.

On the lock screen: the Live Activity (design B), the Dynamic Island, and the reminders.
