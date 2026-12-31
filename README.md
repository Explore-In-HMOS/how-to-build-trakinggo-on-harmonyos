> **Note:** To access all shared projects, get information about environment setup, and view other guides, please visit [Explore-In-HMOS Index](https://github.com/Explore-In-HMOS/hmos-index).
>
> **Catalog:** See this project with related samples on the [catalog website](https://explore-in-hmos.github.io/projects/how-to-build-trakinggo-on-harmonyos/), or [browse all samples](https://explore-in-hmos.github.io/). New here? Read the [introduction article](https://medium.com/huawei-developers/600-open-source-samples-for-building-harmonyos-apps-24bbb370caf6).

# How to Build TrackingGo on HarmonyOS

This codelab demonstrates how to create a HarmonyOS wearable application using **MapKit, LocationKit, and BackgroundTaskKit**.  
The project allows users to track their routes in real-time, place markers for start and stop points, and measure both elapsed time and distance traveled.

# Preview
<p align="left">
  <img src="./screenshots/1.png" width="24%"/> 
  <img src="./screenshots/2.png" width="24%"/>
  <img src="./screenshots/3.png" width="24%"/>
  <img src="./screenshots/4.png" width="24%"/>
</p>


# Use Cases
**TrackingGo** demonstrates how to implement background location tracking and real-time route monitoring on Huawei Watch 5 devices.

Practical scenarios include:

- **Route Tracking** – Start tracking with a button and automatically place a marker at the start point.

- **Background Updates** – Keep receiving location updates during the session even when app is in background.

- **Journey Analytics** – Stop tracking to place a stop marker and calculate total elapsed time and distance traveled.

- **Real-time Monitoring** – Display live journey data with markers showing start and stop points on the map.

# Technology

## Stack
- Languages: ArkTS, ArkUI
- Frameworks: HarmonyOS SDK 5.1.0(18)
- Tools: DevEco Studio Vers 5.1.0.823
- Libraries
    - `@kit.MapKit`: map display and marker management
    - `@kit.LocationKit`: real-time location tracking
    - `@kit.BackgroundTaskManager`: background location updates
    - `@kit.AbilityKit`: permission check and request
    - 
## Required Permissions
The following permissions must be declared in `module.json5`:

- "ohos.permission.INTERNET"
- "ohos.permission.LOCATION"
- "ohos.permission.APPROXIMATELY_LOCATION"
- "ohos.permission.KEEP_BACKGROUND_RUNNING"
- 
# Directory Structure
```
entry/src/main/ets/
|---animation
|   |---LottieAnimation.ets
|---entryability
|   |---EntryAbility.ets
|---entrybackupability
|   |---EntryBackupAbility.ets
|---pages
|   |---Index.ets
|   |---SplashPage.ets
|---service
|   |---LocationTable.ets
|   |---Rdb.ets
|---util
|   |---Constants.ets
|   |---ConstantUI.ets
|   |---GeoUtils.ets
|   |---LocationUtil.ets
|---resources
|---module.json5
```



# Constraints and Restrictions

## Supported Device
- Huawei Watch 5

## Preparations Before Run
- You must **manually sign the application** before running it.
- Otherwise, the map will appear as a **white screen** with no information.
- [🔗 Learn how to sign your application](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/map-config-agc)

- [🔗 Map kit supported countries/regions](https://developer.huawei.com/consumer/en/doc/harmonyos-guides/map-supported)

## Additional Notes
- Background location permissions are required for continuous tracking.
- Distance calculation accuracy depends on device GPS quality and update frequency.
- Ensure MapKit, LocationKit, and BackgroundTaskKit are properly configured in DevEco Studio.

# License (MIT)
TrackingGo is distributed under the terms of the MIT License. See the [LICENSE](/LICENSE) for more information.