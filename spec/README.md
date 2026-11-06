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
- the colour (green, yellow, red), based on the wave (see 2.4)
- in how many minutes I can have my next drink, counting down live
- a small version of the wave, with a "just right" line and a "now" marker
- how many calories I had and how much money I spent (denars), BIG
- how many drinks I had, just for reference
- one "Add drink" button

THE CALORIES AND MONEY MUST BE ON THE LIVE ACTIVITY, and they must stand out. This will discourage me from drinking more.

The pictures are not on the Live Activity all the time. They come with the check-in (see 2.5).

How it refreshes: the countdown ticks live by itself. Everything else (colour, wave, calories, money, count) only changes when the app sends an update. That happens when I add a drink, when the app is open, and when I tap a button on the check-in. Without new drinks the wave only goes down, so between updates the colour can only be too strict, never too relaxed.

A large home-screen widget with the same info would be nice too.

#### 2.2 Adding drinks

There must be an easy way for me to add drinks:
- On the Live Activity, one "Add drink" button. It opens the app (after Face ID), where I pick what I had.
- The check-in notification has a +1 button right in it (see 2.5).

In the app, adding a drink means: pick the drink type, how many, and when (now, 15 min ago or 30 min ago, for drinks I forgot to log). Before I confirm, it shows what this adds: calories, money, and when my next drink would be.

#### 2.3 The reference number

If a human had a fixed number of drinks, let's say 4, and that always got him just right, it would be easy. But that is not what happens. Sometimes 4 drinks are enough, sometimes you barely feel them, and sometimes they are too much. So we cannot simply go like that. We must be flexible, and this is what this app helps with.

We will USE a number as a reference point, but it's not a blocker. The app shows my count against the number, e.g. "4 / 6 beers". But this does not block me or anything, and it does not decide the colour. The wave does (see 2.4).

The number is set in settings, one per drink type. For example: 6 beers, 5 wines, 4 shots.

The numbers also say how drinks convert into each other. 6 beers = 4 shots, so with beer as my default, 1 shot counts as 1.5 beers.

#### 2.4 The wave

Now there is another theory. When you drink you feel good, and with each next drink you feel better and better, but eventually there is a turning point. By the time you hit it, it is too late.

So this app also needs to show me some sort of "graph" or "wave" that tells me how big of a wave will hit me. For example, if I drink 3 drinks in 3 seconds, there needs to be a HUGE wave coming towards me in the next hour or two. Something that tells me: "Hey, I know you want another drink, but wait 30 minutes, because a huge wave will hit you then and you will be JUST RIGHT. SO COOL OFF."

The wave decides the colour. Green while the wave stays low, yellow as it gets close to my "just right" level, RED when it is heading above it. This catches the case where I drink fast and feel fine, but the wave is still coming.

My "just right" level is the top of the wave after 5 beers in 3 hours. That's a perfect night for me. Yellow starts a bit below it.

The wave also tells me when I can have my next drink: "Next drink in 25 min". That is the time until one more drink would not push the wave above my "just right" level.

This is only an estimate, not exact science. It's a reference point, nothing more. It is never used to decide if I can drive.

For the estimate we hardcode my body: male, 174 cm, 68 kg.

#### 2.5 Check-in

Every 20 minutes during the Night Shift I get one notification, the check-in. I can change the 20 minutes in settings.

It has:
- one of my pictures and a quote, like "Hey, remember this."
- the question "Had a drink?"
- two buttons: "+1" (my default drink) and "No"

Long-pressing it shows the picture big. Tapping either button also refreshes the Live Activity, without opening the app.

### 3. Drink types

In settings I configure each drink type once:
- calories
- price in denars
- size and alcohol %, for the wave (my beer: 0.5 L, 5%)
- my reference number (see 2.3)

The app adds them up.

I usually drink only beers or only shots in one night. So I pick a default drink, and the app counts everything in that drink. If my default is beer and I have a shot, the shot counts as 1.5 beers (see 2.3).

### 4. Pictures and quotes

The pictures of me and the quotes are put into the project in Xcode. I write the quotes myself. To change them, I reinstall from my Mac.

## Screens

The mockups are here: https://claude.ai/artifact/MoWyX8Qyca3GxoVAqoXkHK

1. Home: "Today I will drink" and "Start Night Shift now". While the Day Phase is on, it shows that instead.
2. Night Shift: the countdown, the big wave, calories and money, tonight's drinks, "Add drink" and "End".
3. Add drink: drink type, how many, when, and what it adds.
4. Settings: drink types, default drink, check-in interval, "just right", day reminder times, my body (fixed).
5. Edit drink type: name, size, alcohol %, calories, price, limit, default drink.

On the lock screen: the Live Activity (design B), the Dynamic Island, and the check-in notification.
