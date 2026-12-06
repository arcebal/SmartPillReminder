<p align="center">
  <img src="images/brand_logo.jpg" alt="Pill o'Clock logo" width="220">
</p>

<h1 align="center">Pill o'Clock</h1>

<p align="center">
  A simple Android companion for an ESP32 pill box.<br>
  Set daily reminders, check the box, and review dose history.
</p>

<p align="center">
  <a href="releases/Pill-o-Clock.apk"><strong>Download the Android APK</strong></a>
</p>

---

## About

Pill o'Clock connects to a Wi-Fi pill box over the local network. The Home screen shows the connection, lid, and each compartment's reminder status. The Dashboard summarizes adherence, and History lists recorded events.

The app supports three compartments. Each compartment can have its own name, reminder time, and enabled state.

## Install the APK

1. Download [Pill-o-Clock.apk](releases/Pill-o-Clock.apk) to your Android phone.
2. Open the downloaded file. If Android asks, allow your browser or file manager to install apps.
3. Open **Pill o'Clock**.

## Connect your pill box

1. Connect your phone and the ESP32 pill box to the same Wi-Fi network. If the box is using its own Wi-Fi access point, connect your phone to that network instead.
2. Open **Settings** in the app.
3. Enter the IP address shown by the pill box. In its own access point mode, the address is typically `192.168.4.1`.
4. Tap **Save**, then **Test connection**. The Home screen should show **Connected**.

## Set and confirm a reminder

1. On **Home**, tap a compartment card to expand it.
2. Edit the compartment title if you want, tap the displayed time to choose a reminder time, and turn on **Reminder**.
3. Tap **Save**. The selected time remains visible until the box confirms the change.
4. Use **Test alarm** to check the box's light and sound.
5. At reminder time, follow the prompt. After taking the medicine, tap **I took it** on that compartment card.

Use **Dashboard** to review adherence and **History** to see recorded events. Test alarm events are excluded from History.

## Account and connectivity

The owner's account uses Supabase authentication. Supabase also syncs event history; the app keeps a local history copy on the phone. Internet access is needed for account actions and cloud sync. Communication between the app and the pill box stays on the local Wi-Fi network.

The ESP32 connection uses plain HTTP. Keep the box on a trusted local network and do not expose its API directly to the public internet.

## Run from source

Install the [Flutter SDK](https://docs.flutter.dev/get-started/install), then from the project folder run:

```sh
flutter pub get
flutter run
```

To build a new installable APK:

```sh
flutter build apk --release
```

The generated file is `build/app/outputs/flutter-apk/app-release.apk`.

## Project at a glance

| Area | Details |
| --- | --- |
| App | Pill o'Clock for Android |
| Hardware | ESP32 pill box with three compartments |
| Network | Local Wi-Fi, plain HTTP |
| Account and cloud history | Supabase |
| UI | Flutter, Dart, Material 3 |

