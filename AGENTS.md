# How to Build TrackingGo on HarmonyOS

HarmonyOS smart watch codelab for route tracking on a map. A Lottie splash runs for 3 seconds, then a full-screen Map Kit map follows the user's location. Start resets the route, places a "Start" marker and runs a chronometer; while tracking, the app polls the current location every second, appends points that moved at least 1 m and redraws a polyline. Finish places a "Finish" marker and shows a toast with elapsed time and distance (haversine). A continuous task (`backgroundTaskManager`) keeps the page running in the background. Part of the [Explore-In-HMOS sample catalog](https://github.com/Explore-In-HMOS/hmos-index).

## Project

| | |
|---|---|
| Platform | Smart wearable (HarmonyOS watch), `deviceTypes: ["wearable"]` |
| Language | ArkTS with ArkUI, Stage model, `Navigation` (`@Provide('NavPathStack')`) with a `navDestination` page map |
| SDK | HarmonyOS 5.0.5(17) compatible; no `targetSdkVersion` in `build-profile.json5` |
| Kits | Map Kit (`MapComponent`, `map`, `mapCommon`), Location Kit (`geoLocationManager.getCurrentLocation`), Background Tasks Kit (`@ohos.resourceschedule.backgroundTaskManager`), Ability Kit (`wantAgent`), ArkUI (`promptAction`), ArkData (`relationalStore`, unused code only) |
| Permissions | `ohos.permission.INTERNET`, `ohos.permission.LOCATION`, `ohos.permission.APPROXIMATELY_LOCATION` (both user_grant, reason `location_permission`), `ohos.permission.KEEP_BACKGROUND_RUNNING` |
| Background mode | `EntryAbility` declares `backgroundModes: ["dataTransfer"]`; the code starts `BackgroundMode.DATA_TRANSFER` |
| Dependencies | `@ohos/lottie` ^2.0.0 (root and `entry` `oh-package.json5`) |
| Tested on | Huawei Watch 5 |

## Layout

| Path | Role |
|---|---|
| `entry/src/main/ets/pages/SplashPage.ets` | Entry page (`main_pages.json`): `Navigation` host, Lottie splash, `replacePathByName('Index')` after `SPLASH_DELAY_MS` |
| `entry/src/main/ets/pages/Index.ets` | Map page (`IndexPageBuilder`): location polling, route polyline, markers, chronometer, background running |
| `entry/src/main/ets/animation/LottieAnimation.ets` | `lottie.loadAnimation` wrapper |
| `entry/src/main/ets/util/GeoUtils.ets` | `distanceMeters` (haversine), `formatDuration` |
| `entry/src/main/ets/util/ConstantUI.ets` | Sizes, `SPLASH_DELAY_MS` (3000), Lottie path `resources/rawfile/draw_route.json` |
| `entry/src/main/resources/rawfile/` | `draw_route.json`, `pin_location.json` (Lottie), `images/pin.png` (marker icon) |
| `entry/src/main/ets/util/LocationUtil.ets`, `util/Constants.ets` | Runtime permission helper for the two location permissions; not imported anywhere |
| `entry/src/main/ets/service/Rdb.ets`, `service/LocationTable.ets`, `constants/CommonConstantsDb.ets`, `model/FavoriteLocation.ets` | RDB favorites table; not used by any page |

## Before it runs

- Map Kit needs the app signed with a profile from AppGallery Connect whose bundle name matches `com.hmosdemos.wearable.how_to_build_traking_go` (`AppScope/app.json5`), with Map Kit enabled for the project; otherwise the map stays white. See [Map Kit configuration](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/map-config-agc).
- Location permissions are user_grant, but no page calls `requestPermissionsFromUser`; grant them in Settings, or wire `LocationUtil` into `Index.aboutToAppear` before the first `getCurrentLocation`.
- If the first fix fails, the map opens at 0,0 zoom 2 and shows "Location unavailable".

## Build and run

1. Open the repository root in DevEco Studio 5.0.5 or later (API 17 SDK); the first sync runs `ohpm install` for `@ohos/lottie`.
2. Signing: `build-profile.json5` has no `signingConfigs` block (the product refers to `signingConfig: "default"`). Add a manual signing config with the AppGallery Connect certificate and profile; automatic signing does not enable Map Kit.
3. Build: Build > Build Hap(s), or `hvigorw assembleHap --mode module -p product=default`.
4. Run on a watch with GPS and network. Device setup: [Run on a Smart Wearable](https://github.com/Explore-In-HMOS/hmos-index/blob/main/docs/GETTING_STARTED.md#5-run-on-a-smart-wearable).

## Conventions

- Write "HarmonyOS", never "HarmonyOS NEXT" or "Harmony OS", in code, strings and docs.
- The first line of `README.md` is the catalog index note; keep it first. README titles use "How To ..." with every word capitalized.
- `aboutToDisappear` stops polling, the chronometer and background running; keep that teardown when adding timers.
- Never commit signing material (`*.p12`, `*.cer`, `*.p7b`) or `agconnect-services.json` credentials.
- License: MIT, `Copyright (c) <year> Explore-In-HMOS`.
