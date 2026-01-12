import { geoLocationManager } from '@kit.LocationKit';
import { MapComponent, mapCommon, map } from '@kit.MapKit';
import { AsyncCallback, BusinessError } from '@kit.BasicServicesKit';
import { common, wantAgent } from '@kit.AbilityKit';
import backgroundTaskManager from '@ohos.resourceschedule.backgroundTaskManager';
import promptAction from '@ohos.promptAction';
import ConstantUI from '../util/ConstantUI';
import GeoUtils from '../util/GeoUtils';
import { PromptAction } from '@kit.ArkUI';

@Component
struct Index {
  @State message: string = '';
  @Consume('NavPathStack') pageStack: NavPathStack
  private TAG: string = 'HuaweiMapDemo';
  @State private mapOptions: mapCommon.MapOptions | null = null;
  @State private lastLocation: LocationModel | null = null;
  private callback?: AsyncCallback<map.MapComponentController>;
  private mapController?: map.MapComponentController;
  private mapEventManager?: map.MapEventManager;
  private context?: common.UIAbilityContext;
  private bgIntervalId?: number;
  @State private tracking: boolean = false;
  private routePoints: mapCommon.LatLng[] = [];
  private routeLine?: map.MapPolyline;
  private readonly MIN_ROUTE_STEP_METERS: number = 1.0;
  private readonly POLYLINE_WIDTH: number = 10;
  private markers: map.Marker[] = [];
  @State private elapsedMs: number = 0;
  private chronoIntervalId?: number;
  private chronoStartEpochMs: number = 0;
  async aboutToAppear(): Promise<void> {
    const host = this.getUIContext()?.getHostContext();
    if (!host) {
      console.error(this.TAG, '[CTX] Failed to obtain host context.');
      return;
    }
    this.context = host as common.UIAbilityContext;

    this.callback = (err: BusinessError | null, mapController: map.MapComponentController): void => {
      if (err) {
        console.error(this.TAG, `map init error: ${JSON.stringify(err)}`);
        return;
      }
      this.mapController = mapController;
      this.mapEventManager = this.mapController.getEventManager();

      this.mapEventManager.on('mapLoad', (): void => {
        console.info(this.TAG, 'on-mapLoad');
      });
      try {
        this.mapController.setMyLocationEnabled(true);
        this.mapController.setMyLocationStyle({
          displayType: mapCommon.MyLocationDisplayType.FOLLOW
        });
      } catch (e) {
        console.error(this.TAG, `setMyLocation error: ${JSON.stringify(e)}`);
      }
    };
    await this.startBackgroundRunning();
    await this.showUserLocation();
    this.startBackgroundLocationPolling();
  }
  aboutToDisappear(): void {
    this.stopBackgroundLocationPolling();
    this.stopBackgroundRunning();
    this.stopChronometer();
  }
  private getCurrentLocation(): Promise<LocationModel> {
    const request: geoLocationManager.SingleLocationRequest = {
      locatingPriority: geoLocationManager.LocatingPriority.PRIORITY_LOCATING_SPEED,
      locatingTimeoutMs: 10000
    };
    return geoLocationManager.getCurrentLocation(request)
      .then((result: geoLocationManager.Location): LocationModel => {
        return { lat: result.latitude, lon: result.longitude };
      })
      .catch((error: BusinessError) => {
        throw (error instanceof Error ? error : new Error(JSON.stringify(error)));
      });
  }
  private getTotalDistanceMeters(): number {
    let sum = 0;
    for (let i = 1; i < this.routePoints.length; i++) {
      const a = this.routePoints[i - 1];
      const b = this.routePoints[i];
      sum += GeoUtils.distanceMeters(a.latitude, a.longitude, b.latitude, b.longitude);
    }
    return sum;
  }
  private async showUserLocation(): Promise<void> {
    try {
      const location = await this.getCurrentLocation();
      this.lastLocation = location;
      this.message = `Lat: ${location.lat.toFixed(5)}\nLon: ${location.lon.toFixed(5)}`;

      if (!this.mapOptions) {
        this.mapOptions = {
          position: { target: { latitude: location.lat, longitude: location.lon }, zoom: 14 },
          myLocationControlsEnabled: true
        };
      }
      if (this.tracking) {
        this.maybeAppendRoutePoint({ latitude: location.lat, longitude: location.lon });
        await this.drawRoutePolyline();
      }
    } catch (e) {
      console.error(this.TAG, `getCurrentLocation error: ${JSON.stringify(e)}`);
      if (!this.mapOptions) {
        this.mapOptions = {
          position: { target: { latitude: 0, longitude: 0 }, zoom: 2 },
          myLocationControlsEnabled: true
        };
      }
      this.message = 'Location unavailable';
    }
  }
  private startBackgroundLocationPolling(): void {
    if (this.bgIntervalId !== undefined) {
      return;
    }
    this.showUserLocation();
    this.bgIntervalId = setInterval((): void => {
      this.showUserLocation();
    }, 1000);
  }
  private stopBackgroundLocationPolling(): void {
    if (this.bgIntervalId !== undefined) {
      clearInterval(this.bgIntervalId);
      this.bgIntervalId = undefined;
    }
  }
  private async startBackgroundRunning(): Promise<void> {
    if (!this.context) {
      console.error(this.TAG, '[BG] UIAbilityContext not ready.');
      return;
    }
    const info: wantAgent.WantAgentInfo = {
      wants: [{
        bundleName: this.context.abilityInfo.bundleName,
        abilityName: this.context.abilityInfo.name
      }],
      actionType: wantAgent.OperationType.START_ABILITY,
      requestCode: 0,
      wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    };
    try {
      const agent = await wantAgent.getWantAgent(info);
      await backgroundTaskManager.startBackgroundRunning(
        this.context,
        backgroundTaskManager.BackgroundMode.DATA_TRANSFER,
        agent
      );
    } catch (e) {
      const err = e as BusinessError;
      console.error(this.TAG, `Failed to start background running: ${err.code} - ${err.message}`);
    }
  }
  private async stopBackgroundRunning(): Promise<void> {
    if (!this.context) {
      return;
    }
    try {
      await backgroundTaskManager.stopBackgroundRunning(this.context);
    } catch (e) {
      const err = e as BusinessError;
      console.error(this.TAG, `Failed to stop background running: ${err.code} - ${err.message}`);
    }
  }
  private async addMarkerAt(loc: LocationModel, title: string): Promise<void> {
    if (!this.mapController) {
      return;
    }
    const pos: mapCommon.LatLng = { latitude: loc.lat, longitude: loc.lon };
    const markerOptions: mapCommon.MarkerOptions = {
      position: pos,
      title,
      snippet: '',
      draggable: false,
      clickable: true,
      icon: 'images/pin.png',
      anchorU: 0.5,
      anchorV: 1.0
    };
    try {
      const marker = await this.mapController.addMarker(markerOptions);
      this.markers.push(marker);
    } catch (e) {
      console.error(this.TAG, `addMarker error: ${JSON.stringify(e)}`);
    }
  }
  private resetRoute(): void {
    this.routePoints = [];

    if (this.routeLine) {
      try { this.routeLine.remove(); } catch (_) {}
      this.routeLine = undefined;
    }

    if (this.markers.length) {
      for (const m of this.markers) {
        try { m.remove(); } catch (_) {}
      }
      this.markers = [];
    }
  }
  private maybeAppendRoutePoint(p: mapCommon.LatLng): void {
    const n = this.routePoints.length;
    if (n === 0) {
      this.routePoints.push(p);
      return;
    }
    const last = this.routePoints[n - 1];
    const dist = GeoUtils.distanceMeters(last.latitude, last.longitude, p.latitude, p.longitude);

    if (n === 1 && dist > 0.2) {
      this.routePoints.push(p);
      return;
    }
    if (dist >= this.MIN_ROUTE_STEP_METERS) {
      this.routePoints.push(p);
    }
  }
  private async drawRoutePolyline(): Promise<void> {
    if (!this.mapController) {
      return;
    }
    if (this.routePoints.length < 2) {
      return;
    }
    if (this.routeLine) {
      try { this.routeLine.remove(); } catch (_) {}
      this.routeLine = undefined;
    }
    const poly: mapCommon.MapPolylineOptions = {
      points: this.routePoints,
      width: this.POLYLINE_WIDTH,
      jointType: mapCommon.JointType.ROUND,
      color: 0xFF1E90FF,
      clickable: false,
      zIndex: 10
    };
    try {
      this.routeLine = await this.mapController.addPolyline(poly);
    } catch (e) {
      console.error(this.TAG, `addPolyline error: ${JSON.stringify(e)}`);
    }
  }
  private async moveCameraTo(lat: number, lon: number, zoom: number = 16): Promise<void> {
    if (!this.mapController) {
      return;
    }
    const target: mapCommon.LatLng = { latitude: lat, longitude: lon };
    const camPos: mapCommon.CameraPosition = { target, zoom };
    try {
      this.mapController.moveCamera(camPos);
    } catch (e) {
      console.error(this.TAG, `moveCamera error: ${JSON.stringify(e)}`);
    }
  }
  private startChronometer(): void {
    this.elapsedMs = 0;
    this.chronoStartEpochMs = Date.now();
    if (this.chronoIntervalId !== undefined) {
      clearInterval(this.chronoIntervalId);
      this.chronoIntervalId = undefined;
    }
    this.chronoIntervalId = setInterval((): void => {
      this.elapsedMs = Date.now() - this.chronoStartEpochMs;
    }, 1000);
  }
  private stopChronometer(): void {
    if (this.chronoIntervalId !== undefined) {
      clearInterval(this.chronoIntervalId);
      this.chronoIntervalId = undefined;
    }
  }
  private async onStartPressed(): Promise<void> {
    const loc: LocationModel | null =
      this.lastLocation ??
        (this.mapOptions
          ?
          {
            lat: this.mapOptions.position.target.latitude,
            lon: this.mapOptions.position.target.longitude
          }
          :
          null);
    if (!loc) {
      let uiContext = this.getUIContext();
      let prompt: PromptAction = uiContext.getPromptAction();
      prompt.showToast({
        message: 'Location is not ready.',
        duration: 2000
      });      return;
    }
    this.resetRoute();
    this.tracking = true;
    this.startChronometer();
    await this.addMarkerAt(loc, 'Start');
    this.maybeAppendRoutePoint({ latitude: loc.lat, longitude: loc.lon });
    await this.drawRoutePolyline();
    setTimeout(async () => {
      await this.showUserLocation();
    }, 300);
    let uiContext = this.getUIContext();
    let prompt: PromptAction = uiContext.getPromptAction();
    prompt.showToast({
      message: 'Follow started',
      duration: 2000
    });      return;
  }
  private async onFinishPressed(): Promise<void> {
    if (!this.tracking) {
      return;
    }
    this.tracking = false;
    this.stopChronometer();
    const loc: LocationModel | null =
      this.lastLocation ??
        (this.mapOptions
          ?
          {
            lat: this.mapOptions.position.target.latitude,
            lon: this.mapOptions.position.target.longitude
          }
          :
          null);
    if (loc) {
      this.maybeAppendRoutePoint({ latitude: loc.lat, longitude: loc.lon });
      await this.addMarkerAt(loc, 'Finish');
      await this.drawRoutePolyline();
      await this.moveCameraTo(loc.lat, loc.lon, 16);
    }
    const distM = this.getTotalDistanceMeters();
    const distKm = (distM / 1000).toFixed(2);
    const timeStr = GeoUtils.formatDuration(this.elapsedMs);
    let uiContext = this.getUIContext();
    let prompt: PromptAction = uiContext.getPromptAction();
    prompt.showToast({
      message: `Following Finished • ${timeStr} • ${distKm} km`,
      duration: 2000
    });      return;
  }
  build(): void {
    NavDestination() {
      Stack({ alignContent: Alignment.Bottom }) {
        if (this.mapOptions) {
          MapComponent({ mapOptions: this.mapOptions, mapCallback: this.callback })
            .width(ConstantUI.FULL_WIDTH)
            .height(ConstantUI.FULL_HEIGHT);
        } else {
          Text(this.message).fontSize(16).fontWeight(FontWeight.Medium);
        }
        if (this.tracking || this.elapsedMs > 0) {
          Text(GeoUtils.formatDuration(this.elapsedMs))
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(Color.White)
            .fontColor(Color.Black)
            .borderRadius(12)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .margin({ bottom: 64 });
        }
        Button(this.tracking ? $r('app.string.finish') : $r('app.string.start'))
          .fontColor(Color.Black)
          .onClick(async (): Promise<void> => {
            if (this.tracking) {
              await this.onFinishPressed();
            } else {
              await this.onStartPressed();
            }
          })
          .fontSize(14)
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ radius: 6, color: '#00000020', offsetX: 0, offsetY: 2 })
          .margin({ bottom: 20 });
      }
      .width(ConstantUI.FULL_WIDTH)
      .height(ConstantUI.FULL_HEIGHT)
    }
    .hideTitleBar(true)
    .width(ConstantUI.FULL_WIDTH)
    .height(ConstantUI.FULL_HEIGHT)
  }
}
export interface LocationModel {
  lat: number;
  lon: number;
}
@Builder
export function IndexPageBuilder() {
  Index()
}
