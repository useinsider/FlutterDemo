# Insider Flutter SDK Example

[![pub package](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fpub.dev%2Fapi%2Fpackages%2Fflutter_insider&query=%24.versions%5B-2%3A-1%5D.version&label=flutter_insider&color=blue)](https://pub.dev/packages/flutter_insider)

<p align="center">
  <img src="https://github.com/user-attachments/assets/47c3c8d8-9d33-40dd-938f-bc276ea7d560" width="400">
</p>

<p align="center">
  <a href="https://insiderone.com/">Insider</a> &bull;
  <a href="https://academy.insiderone.com/docs/flutter-integration">Documentation</a> &bull;
  <a href="https://pub.dev/packages/flutter_insider">pub.dev</a> &bull;
  <a href="LICENSE">MIT License</a>
</p>

This project demonstrates how to integrate the [Insider Flutter SDK](https://academy.insiderone.com/docs/flutter-integration) into a Flutter application on **iOS** and **Android**. One Dart codebase drives both platforms; the `flutter_insider` plugin brings the native Insider SDKs with it. 

- On iOS, the native SDKs can be resolved with **Swift Package Manager** or **CocoaPods**.
- On Android, they come from the Insider Maven repository through Gradle. 

The app includes working examples of every major SDK feature, the two iOS push notification extensions, and Firebase / Huawei push on Android.

## Contents

- [Requirements](#requirements)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Swift Package Manager (iOS)](#swift-package-manager-ios)
- [iOS App and Scene Delegates](#ios-app-and-scene-delegates)
- [SDK Initialization](#sdk-initialization)
- [App Frames](#app-frames)
- [Push Notifications](#push-notifications)
- [Firebase Messaging alongside Insider](#firebase-messaging-alongside-insider)
- [Runtime Permissions (Android)](#runtime-permissions-android)
- [Common SDK Calls](#common-sdk-calls)
- [License](#license)

## Requirements

| Requirement | Minimum |
|---|---|
| Flutter | 3.38 |
| Dart | The version bundled with Flutter |
| iOS | 15.6, Xcode 26.4 |
| Android | API 24 (Android 7.0), compile SDK 36 |
| Android Gradle Plugin | 8.13 (Gradle 9.1) |
| JDK | 17 |

## Project Structure

```
lib/
├── main.dart                        # SDK initialization & callback handler
├── firebase_options.dart            # Placeholder, replaced by `flutterfire configure`
├── firebase/
│   └── insider_push_bridge.dart     # Routes Firebase messages to Insider or the app
├── components/                      # Shared widgets
├── theme/                           # Colors and theme
└── insider/                         # One page per SDK feature
    ├── user_attribute.dart, user_identifier.dart
    ├── event.dart, product.dart, purchase.dart, wishlist.dart
    ├── smart_recommender.dart, content_optimizer.dart
    ├── page_visit.dart, gdpr.dart, geofence.dart
    ├── in_app_messages.dart
    ├── app_cards.dart, app_cards_page.dart
    └── app_frames_page.dart         # InsiderAppFramesView per placement

ios/
├── Podfile                          # Adds InsiderMobileAdvancedNotification to Runner in CocoaPods mode
├── Runner/                          # AppDelegate, SceneDelegate, Info.plist (App Frames opt-in), entitlements
├── InsiderNotificationService/      # Rich push (Service Extension)
│   └── NotificationService.swift
└── InsiderNotificationContent/      # Interactive push (Content Extension)
    ├── NotificationViewController.swift
    └── InsiderInterface.storyboard

android/
├── build.gradle                     # Insider & Huawei Maven repositories, plugin classpaths
├── settings.gradle                  # AGP / Kotlin plugin versions
└── app/
    ├── build.gradle                 # applicationId, partner placeholder, signing
    ├── google-services.json         # Firebase (git-ignored, you provide it)
    ├── agconnect-services.json      # Huawei (git-ignored, you provide it)
    └── src/main/
        ├── AndroidManifest.xml      # Permissions, launcher activity, App Frames opt-in
        └── kotlin/.../MainActivity.kt
```

> The two iOS notification extensions are shared by both dependency managers. Nothing in them changes when you switch between Swift Package Manager and CocoaPods.

## Getting Started

### 1. Clone the Repository

```bash
git clone git@github.com:useinsider/FlutterDemo.git
cd FlutterDemo
flutter pub get
```

The demo also integrates Firebase Messaging next to Insider (see [Firebase Messaging alongside Insider](#firebase-messaging-alongside-insider)). Point it at your own Firebase project with the FlutterFire CLI; the command overwrites the placeholder `lib/firebase_options.dart` with your project's values, so do not commit the result:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Without this step the app still runs; Firebase is not initialized (the log says `[FCM] Firebase not configured`), but the bridge still forwards Insider pushes to the SDK.

### 2. Configure Your App

The values you must replace in Dart, Swift and Gradle sources are marked with a `FIXME-INSIDER` comment; search for that key to find them. The App Group in the three `.entitlements` files and the bundle identifiers in the Xcode project carry no marker; they are covered in the iOS steps below.

**Partner name.** It is used in three places that must match: `init` in Dart, the iOS URL scheme and the Android manifest placeholder. Set all three at once at build time:

```bash
flutter run --dart-define=INSIDER_PARTNER=your_partner_name
```

or edit the default in [`lib/main.dart`](lib/main.dart), [`ios/Version.xcconfig`](ios/Version.xcconfig) and [`android/app/build.gradle`](android/app/build.gradle).

#### Dart (both platforms)

**Partner Name** and **App Group** in [`lib/main.dart`](lib/main.dart). The app group is only used on iOS, but the same call initializes both platforms:

```dart
await FlutterInsider.Instance.init(
    "YOUR_PARTNER_NAME", "YOUR_APP_GROUP",
    (int type, dynamic data) { /* ... */ });
```

#### iOS

1. **App Group** identifier in all of these files. It must be identical everywhere, and the App Groups capability must be enabled for all three bundle identifiers in your Apple Developer account:
   - `appGroup` in [`ios/InsiderNotificationService/NotificationService.swift`](ios/InsiderNotificationService/NotificationService.swift)
   - `appGroup` in [`ios/InsiderNotificationContent/NotificationViewController.swift`](ios/InsiderNotificationContent/NotificationViewController.swift)
   - `com.apple.security.application-groups` in [`ios/Runner/Runner.entitlements`](ios/Runner/Runner.entitlements), [`ios/InsiderNotificationService/InsiderNotificationService.entitlements`](ios/InsiderNotificationService/InsiderNotificationService.entitlements) and [`ios/InsiderNotificationContent/InsiderNotificationContent.entitlements`](ios/InsiderNotificationContent/InsiderNotificationContent.entitlements)

2. **Signing & Capabilities** for every target (`Runner` + both extensions):
   - Set your bundle identifiers; the extension identifiers must be prefixed with the app identifier
   - Set your development team
   - Enable **Push Notifications**
   - Add an **App Groups** capability with the same identifier used above

   <img width="300" src="assets/readme/ios-app-groups.png" alt="App Groups capability on the Runner target" />

   - Enable **Background Modes**: Remote notifications, Location updates

   <img width="300" src="assets/readme/ios-background-modes.png" alt="Background Modes capability on the Runner target" />

> **Important:** The App Group identifier must be identical across the main app target, both notification extension targets and the `init` call in `lib/main.dart`. A mismatch will prevent the SDK from sharing data between the app and its extensions.

3. **URL Scheme**: `insider` followed by your partner name (e.g., `insideryourpartnername`). This demo builds it from `INSIDER_PARTNER`; in your own app, add it in the app target's **Info** tab under **URL Types**. This is what lets you register a test device from the panel with a QR code or e-mail.

#### Android

Update the following values in [`android/app/build.gradle`](android/app/build.gradle):

- **Partner Name** — the SDK reads it from the manifest placeholder; it must match the name passed to `init` in Dart. This is also what lets you register a test device from the panel with a QR code or e-mail:

```groovy
manifestPlaceholders = [ 'partner': 'YOUR_PARTNER_NAME' ]
```

- **Application ID** — must match the package registered in your `google-services.json`:

```groovy
applicationId "com.your.package.name"
```

- **Firebase** — drop your `google-services.json` into `android/app`. The file is git-ignored.

- **Huawei** — drop your `agconnect-services.json` into `android/app`. The file is git-ignored. The build applies the AppGallery Connect plugin, so the file is required even if you do not ship to Huawei devices; alternatively remove the `com.huawei.agconnect` lines from `android/build.gradle` and `android/app/build.gradle` and depend on the no-Huawei build of the plugin, published on pub.dev as the `+nh` version of each release (for example `flutter_insider: 5.7.0+nh`).

- **Release signing** — `signingConfigs.release` points at `android/app/insider.jks`, which is not in the repository. Point it at your own keystore and credentials before a release build; debug builds are unaffected.

- Optionally change the app label in [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml).

### 3. Install Dependencies

#### iOS

Choose one of the following methods. The choice is a Flutter setting; the Xcode project is the same for both.

<details>
<summary><strong>Swift Package Manager</strong></summary>

```bash
flutter config --enable-swift-package-manager
flutter pub get
```

See [Swift Package Manager](#swift-package-manager-ios) for what changes in your app.

</details>

<details>
<summary><strong>CocoaPods</strong></summary>

```bash
flutter config --no-enable-swift-package-manager
flutter pub get
```

`pod install` runs as part of `flutter build ios`. If you run it by hand, always run `flutter pub get` first. The `Podfile` adds `InsiderMobileAdvancedNotification` to the `Runner` target only in CocoaPods mode; `swift_package_manager_enabled?` is a helper defined in [`ios/Podfile`](ios/Podfile).

```ruby
target 'Runner' do
  use_frameworks!
  use_modular_headers!

  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))
  pod "InsiderMobileAdvancedNotification" unless swift_package_manager_enabled?

  target 'InsiderNotificationContent' do
    inherit! :search_paths
  end

  target 'InsiderNotificationService' do
    inherit! :search_paths
  end
end
```

</details>

> **Note:** Switching between the two changes the `[CP]` build phases in `project.pbxproj`; that is expected. After changing the native Insider SDK version, run `flutter clean` and delete `~/Library/Developer/Xcode/DerivedData/Runner-*`.

#### Android

No extra steps: the `flutter_insider` plugin brings in the native SDKs. The Insider and Huawei Maven repositories are already declared in [`android/build.gradle`](android/build.gradle):

```groovy
allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url "https://mobilesdk.useinsider.com/android" }
        maven { url "https://developer.huawei.com/repo/" }
    }
}
```

> **JDK note:** Gradle 9.1 runs on JDK 17 or newer. If Flutter picks an older JDK, point it at Android Studio's bundled runtime:
> ```bash
> flutter config --jdk-dir "/Applications/Android Studio.app/Contents/jbr/Contents/Home"
> ```

### 4. Build and Run

```bash
flutter run                      # on a connected device, simulator or emulator
flutter build ios --simulator    # iOS, build only
flutter build apk --debug        # Android, build only
```

To work from Xcode, generate the project configuration first, then open the workspace and run the `Runner` scheme:

```bash
flutter build ios --config-only
open ios/Runner.xcworkspace
```

To work from Android Studio, open the project root with the Flutter plugin installed, or open the `android` folder for Gradle-only work.

## Swift Package Manager (iOS)

`flutter_insider` ships both a podspec and a `Package.swift`, so the plugin works with whichever dependency manager Flutter uses. Nothing in the Dart code changes.

**Turning it on.** Swift Package Manager is on by default from Flutter 3.44. On Flutter 3.38–3.43, enable it once:

```bash
flutter config --enable-swift-package-manager
flutter config --list | grep swift   # enable-swift-package-manager: true
```

**What changes.**

- Flutter resolves the plugin's Swift package itself. `pod install` still runs for any remaining CocoaPods dependencies.
- The plugin requires iOS `13.0` or later with either dependency manager.
- The native Insider SDK version can differ between the two: CocoaPods installs the versions pinned by the plugin, while Swift Package Manager resolves the [`Insider-iOS-SDK`](https://github.com/useinsider/Insider-iOS-SDK) package.

**Notification extensions.** The plugin's package embeds `InsiderMobileAdvancedNotification` in the app, so both extensions use it with a plain `import`. Two things need attention when you adopt it in your own app:

- Do not also add the `InsiderMobileAdvancedNotification` pod under Swift Package Manager. If CocoaPods embeds the same framework, the build fails with `Multiple commands produce …InsiderMobileAdvancedNotification.framework`. This demo's [`ios/Podfile`](ios/Podfile) adds the pod only `unless swift_package_manager_enabled?`. When you upgrade an app that already builds with Swift Package Manager, remove the pod from the `Podfile` in the same change.
- The content extension's `InsiderInterface.storyboard` is not part of the Swift package. Copy it into the content extension target, as this demo does with [`ios/InsiderNotificationContent/InsiderInterface.storyboard`](ios/InsiderNotificationContent/InsiderInterface.storyboard).

## iOS App and Scene Delegates

The SDK is initialized in Dart, but three cases need native code in your app. See [`AppDelegate.swift`](ios/Runner/AppDelegate.swift) and [`SceneDelegate.swift`](ios/Runner/SceneDelegate.swift).

### Notification center delegate

Set the app delegate as the `UNUserNotificationCenter` delegate in `didFinishLaunchingWithOptions`, before calling `super`. This runs before the SDK is initialized in Dart, which is required for push open tracking and foreground pushes:

```swift
override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
}
```

- Do not assign another object as the delegate later; Insider would stop receiving notification callbacks.
- If you override a `userNotificationCenter` method in your app delegate, call `super` for the notifications you do not handle yourself, so they still reach the plugins.
- If your app also uses `firebase_messaging`, one more line is needed; see [Firebase Messaging alongside Insider](#firebase-messaging-alongside-insider).

### Plugin registration with UIScene

In an app that uses the UIScene lifecycle, register the plugins in `didInitializeImplicitFlutterEngine` instead of `didFinishLaunchingWithOptions`:

```swift
@main @objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    }
}
```

`Info.plist` must also name the scene delegate under `UIApplicationSceneManifest`, as in [`ios/Runner/Info.plist`](ios/Runner/Info.plist).

### Links that launch the app

**URL scheme.** The SDK handles `insideryourpartnername://` links by itself while the app is running. With UIScene, a link that **launches** the app is delivered only to the scene delegate, so forward it. Without this, registering a test device with a QR code fails when the app is closed:

```swift
import Flutter
import InsiderMobile

class SceneDelegate: FlutterSceneDelegate {
    override func scene(
        _ scene: UIScene, willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        super.scene(scene, willConnectTo: session, options: connectionOptions)
        for urlContext in connectionOptions.urlContexts {
            Insider.handle(urlContext.url)
        }
    }
}
```

An app that has not adopted UIScene does not need a scene delegate for this.

**Universal links.** If your campaigns use universal links, add your domain to the app target's **Associated Domains** capability (`applinks:your.domain`). Pass the link that launched the app to the SDK from Dart, **after** `init` completes:

```dart
await FlutterInsider.Instance.init(/* ... */);

final String? launchUrl = await AppLinks().getInitialLinkString(); // app_links package
if (launchUrl != null) {
  await FlutterInsider.Instance.handleUniversalLink(launchUrl);
}
```

Do not forward universal links from the scene delegate: the SDK is not initialized there yet, so a user's earlier GDPR refusal is not applied. On Android, also pass the App Links that arrive while the app is running. This demo does not use universal links.

## SDK Initialization

The SDK is initialized once, in Dart, for both platforms. See [`lib/main.dart`](lib/main.dart):

```dart
import 'package:flutter_insider/flutter_insider.dart';
import 'package:flutter_insider/enum/InsiderCallbackAction.dart';

Future initInsider() async {
  await FlutterInsider.Instance.init(
      "YOUR_PARTNER_NAME", "YOUR_APP_GROUP",
      (int type, dynamic data) {
    switch (type) {
      case InsiderCallbackAction.NOTIFICATION_OPEN:
        // Handle push notification tap
        break;
      case InsiderCallbackAction.TEMP_STORE_CUSTOM_ACTION:
        // Handle e-commerce events
        break;
      default:
        break;
    }
  });

  // Show push notifications while the app is in the foreground (iOS)
  FlutterInsider.Instance.setActiveForegroundPushView();
  // Request the push permission (iOS only, see Runtime Permissions for Android)
  FlutterInsider.Instance.registerWithQuietPermission(false);
  FlutterInsider.Instance.enableIpCollection(true);
  FlutterInsider.Instance.enableCarrierCollection(true);
  FlutterInsider.Instance.enableLocationCollection(true);
  FlutterInsider.Instance.startTrackingGeofence();
}
```

## App Frames

App Frames render a panel-managed campaign inside a slot of your own screen. Each slot is a **placement**: you choose its id in the app, define the same id in the Insider panel, and target campaigns at it. The demo's App Frames screen (Playground → mini-apps → **App Frames**) hosts one `InsiderAppFramesView` per placement you add, so any placement can be tried without code changes.

### Enable the feature

App Frames are an opt-in on both platforms. Without the flag the view reports `disabled` and renders nothing.

Android, inside `<application>` in [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml):

```xml
<meta-data
    android:name="com.useinsider.insider.APP_FRAMES_ENABLED"
    android:value="true" />
```

iOS, in the top-level `Insider` dictionary of [`ios/Runner/Info.plist`](ios/Runner/Info.plist):

```xml
<key>Insider</key>
<dict>
    <key>App Frames Enabled</key>
    <true/>
</dict>
```

### Use the view

```dart
import 'package:flutter_insider/flutter_insider.dart';

InsiderAppFramesView(
  placementId: 'home_page',
  onStatusChanged: (status, previousStatus) {
    // resolving → downloading → rendering → ready
    debugPrint('App Frames: ${status.name}');
  },
  onLoadFailed: (error) {
    debugPrint('App Frames failed: ${error.code.name}: ${error.message}');
  },
)
```

The view sizes itself from the template's reported height and collapses when there is nothing to show. Mounting it subscribes the placement; removing it from the tree unsubscribes.

### Try it in the demo

1. Create a placement in the panel and an active App Frames campaign that targets it.
2. Open **App Frames**, type the placement id and tap **+ Add Placement**.
3. Watch the card's status chip: it shows the latest `InsiderAppFramesViewStatus` (`resolving`, `downloading`, `rendering`, `ready`, `unavailable`, `disabled`, …). On a load failure it shows the error as `<code>: <message>` instead.
4. **Detach** removes the view from the card; **Attach** mounts a fresh one; **Delete** removes the placement.

## Push Notifications

### iOS: Rich Push (Notification Extensions)

Rich push covers image and video attachments and interactive carousel notifications. The SDK requires two notification extensions on iOS for full support:

- **Notification Service Extension** — Intercepts incoming push notifications to download rich media (images, videos) before display. See [`ios/InsiderNotificationService/NotificationService.swift`](ios/InsiderNotificationService/NotificationService.swift).
- **Notification Content Extension** — Provides an interactive carousel UI for expanded push notifications. See [`ios/InsiderNotificationContent/NotificationViewController.swift`](ios/InsiderNotificationContent/NotificationViewController.swift).

Both extensions must share the same **App Group** identifier as the main app target, and the same value must be passed as the second argument of `FlutterInsider.Instance.init`. Replace the `appGroup` constant marked `FIXME-INSIDER` in both extension sources with your own. Refer to the source files for the complete implementation.

The service extension handles only payloads that carry `"source": "Insider"` and leaves room for other providers in its `else` branch. The texts of the carousel controls are set there and can be customised:

```swift
InsiderPushNotification.showInsiderRichPush(
    bestAttemptContent,
    appGroup: appGroup,
    nextButtonText: ">>",
    goToAppText: "Launch App",
    success: { attachment in
        if let attachment { bestAttemptContent.attachments = [attachment] }
        contentHandler(bestAttemptContent)
    }
)
```

The Notification Content Extension's `Info.plist` must include the following entries:

```xml
<key>NSExtension</key>
<dict>
    <key>NSExtensionAttributes</key>
    <dict>
        <key>UNNotificationExtensionCategory</key>
        <string>insider_int_push</string>
        <key>UNNotificationExtensionDefaultContentHidden</key>
        <true/>
        <key>UNNotificationExtensionInitialContentSizeRatio</key>
        <real>0.5</real>
    </dict>
    <key>NSExtensionMainStoryboard</key>
    <string>InsiderInterface</string>
    <key>NSExtensionPointIdentifier</key>
    <string>com.apple.usernotifications.content-extension</string>
</dict>
```

#### Storyboard Setup

This project keeps [`InsiderInterface.storyboard`](ios/InsiderNotificationContent/InsiderInterface.storyboard) inside the Notification Content Extension target, so the same setup works with both Swift Package Manager and CocoaPods and nothing has to be edited after `pod install`.

The Swift class must be declared with `@objc(NotificationViewController)`, otherwise the storyboard cannot find it. Keep that attribute if you rename or move the class.

### Android: Firebase and Huawei

Rich push needs no extra setup on Android: the Insider SDK builds the notification, including image and carousel content, itself. No messaging service code is needed in the app, unless it also uses `firebase_messaging` (see [Firebase Messaging alongside Insider](#firebase-messaging-alongside-insider)). The `flutter_insider` plugin depends on Firebase Cloud Messaging and Huawei Push and hands Insider messages to the SDK itself; you only supply the configuration files:

- `android/app/google-services.json` — read by the Google Services plugin at build time.
- `android/app/agconnect-services.json` — read by the AppGallery Connect plugin at build time.

Both plugins are applied at the end of [`android/app/build.gradle`](android/app/build.gradle):

```groovy
apply plugin: 'com.google.gms.google-services'
apply plugin: 'com.huawei.agconnect'
```

## Firebase Messaging alongside Insider

Many apps already use `firebase_messaging` for their own pushes. This demo shows both SDKs receiving pushes in the same app; the wiring lives in [`lib/firebase/insider_push_bridge.dart`](lib/firebase/insider_push_bridge.dart).

An Insider push is recognised by `"source": "Insider"` in the message data. Messages that carry it are handed to `FlutterInsider.Instance.handleNotification`; everything else stays with the app:

```dart
Future<void> routeMessage(RemoteMessage message, {required String origin}) async {
  if (message.data['source'] == 'Insider') {
    await FlutterInsider.Instance.handleNotification({'data': message.data});
    return;
  }
  print('[FCM][$origin]: ${message.data}');
}

// Must be a top-level function; it runs in its own isolate on Android.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await routeMessage(message, origin: 'background');
}

// In main(), before runApp()
WidgetsFlutterBinding.ensureInitialized();
FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
FirebaseMessaging.onMessage.listen((m) => routeMessage(m, origin: 'foreground'));
await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
```

Add the listeners before `Firebase.initializeApp`, as above, so Insider pushes are still forwarded if Firebase fails to start; handle that error so it does not stop `runApp`. If your background handler uses other Firebase services, initialize Firebase in it first, and make sure a failure there does not prevent `routeMessage` from running.

On Android, to trigger push open tracking for an Insider message you render yourself in the foreground, use `triggerPushProcessWithNotificationData` instead of `handleNotification`. On iOS the SDK tracks opens through the notification center delegate.

### iOS

Keep the app delegate as the `UNUserNotificationCenter` delegate and let Firebase Messaging configure itself right after it, both before calling `super`:

```swift
import firebase_messaging

UNUserNotificationCenter.current().delegate = self
FLTFirebaseMessagingPlugin.configureNotificationCenterDelegate()
return super.application(application, didFinishLaunchingWithOptions: launchOptions)
```

- Keep the first line: with Firebase as the delegate, Insider does not receive notification callbacks.
- The second line is required in apps that use the UIScene lifecycle, because their plugins register after this method returns.

### Android

Two services listen for `com.google.firebase.MESSAGING_EVENT`: the Insider SDK's own `InsiderFirebaseMessagingService` and `firebase_messaging`'s `FlutterFirebaseMessagingService`. Android delivers each message to a single service, so check `build/app/intermediates/merged_manifest/debug/processDebugMainManifest/AndroidManifest.xml` after the first debug build:

- If `FlutterFirebaseMessagingService` wins, the Dart bridge above forwards Insider messages to the SDK and nothing else is needed.
- If `InsiderFirebaseMessagingService` wins, Insider pushes are handled natively but the SDK drops every other message. Give Firebase's service precedence by re-declaring it in `android/app/src/main/AndroidManifest.xml` with a higher `android:priority` on its intent filter (`tools:node="merge"`), and let the bridge do the routing.

In this demo Firebase's service receives the messages, so no manifest change is needed.

## Runtime Permissions (Android)

Insider features that touch OS-protected resources need both a `<uses-permission>` entry in the manifest **and** a runtime request on Android 6.0+ (API 23+). The manifest entry alone is not sufficient.

| Feature | Permission(s) | Required from |
|---|---|---|
| Push notifications (FCM/HMS) | `POST_NOTIFICATIONS` | Android 13 (API 33) |
| Geofence tracking | `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | Android 6 (API 23) |
| Background geofence | `ACCESS_BACKGROUND_LOCATION` | Android 10 (API 29), separate flow |

The demo declares them in [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml):

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
```

> **Note:** On Android 12 (API 31) and above, an app that requests fine location must request coarse location too. Declare `ACCESS_COARSE_LOCATION` in your own manifest; this demo gets it only through a Huawei dependency, which the `+nh` build of the plugin does not include.

The SDK does not show the Android permission prompts; your app must request each permission itself, for example with the `permission_handler` package. `registerWithQuietPermission` applies to iOS only. Until the user grants `POST_NOTIFICATIONS` on Android 13+, Insider pushes are not shown; this demo requests it in [`MainActivity.kt`](android/app/src/main/kotlin/com/example/flutter_demo/MainActivity.kt). Request the location permissions before calling `startTrackingGeofence()`.

## Common SDK Calls

The calls most integrations need. For everything else, such as smart recommendations, content optimizer, wishlist, message center and App Cards, see the [Flutter SDK documentation](https://academy.insiderone.com/docs/flutter-integration); [`lib/insider/`](lib/insider) has working examples for most of them.

```dart
import 'package:flutter_insider/flutter_insider.dart';
import 'package:flutter_insider/enum/InsiderGender.dart';

final insider = FlutterInsider.Instance;
```

### User attributes and consent

```dart
final user = insider.getCurrentUser()!;

user
  ..setName('Jane')
  ..setSurname('Doe')
  ..setGender(InsiderGender.FEMALE)
  ..setBirthday(DateTime(1995, 4, 12))
  ..setLanguage('en')
  ..setEmailOptin(true)
  ..setSMSOptin(true)
  ..setPushOptin(true)
  ..setCustomAttributeWithString('membership', 'gold');

await insider.setGDPRConsent(true);
```

### Login and logout

```dart
final identifiers = FlutterInsiderIdentifiers()
  ..addEmail('jane@example.com')
  ..addPhoneNumber('+905551112233')
  ..addUserID('user-42');

user.login(identifiers, insiderIDResult: (id) => print(id));
await user.logout();
```

### Events

`build()` sends the event.

```dart
await insider
    .tagEvent('video_watched')
    .addParameterWithString('title', 'Trailer')
    .addParameterWithInt('seconds', 42)
    .build();
```

### Products, page visits and purchases

```dart
// productID, name, taxonomy, imageURL, price, currency
final product = insider.createNewProduct('sku-1', 'Sneaker',
    ['Shoes', 'Running'], 'https://example.com/sneaker.png', 99.9, 'USD')
  ..setSalePrice(79.9)
  ..setStock(10);

await insider.visitHomePage();
await insider.visitListingPage(['Shoes', 'Running']);
await insider.visitProductDetailPage(product);
await insider.visitCartPage([product]);

await insider.itemAddedToCart(product);
await insider.itemRemovedFromCart('sku-1');
await insider.cartCleared();
await insider.itemPurchased('unique-sale-id', product);
```

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
