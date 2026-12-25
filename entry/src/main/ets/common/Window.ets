import { common } from '@kit.AbilityKit';
import { display, window } from '@kit.ArkUI';
import { deviceInfo } from '@kit.BasicServicesKit';

export interface McInsets {
  top: number;
  bottom: number;
  left: number;
  right: number;
}

export interface McMetrics {
  insets: McInsets;
  widthVp: number;
  heightVp: number;
}

function emptyInsets(): McInsets {
  return { top: 0, bottom: 0, left: 0, right: 0 };
}

function toVp(win: window.Window, px: number): number {
  try {
    return win.getUIContext().px2vp(px);
  } catch (error) {
    const density = display.getDefaultDisplaySync().densityPixels;
    return density > 0 ? px / density : px;
  }
}

export function isPcDevice(): boolean {
  try {
    const type = deviceInfo.deviceType;
    return type === '2in1' || type === 'pc';
  } catch (error) {
    return false;
  }
}

export function applyBarStyle(win: window.Window, darkNav: boolean): void {
  win.setWindowLayoutFullScreen(true).catch(() => {
  });
  if (isPcDevice()) {
    return;
  }
  const props: window.SystemBarProperties = {
    statusBarColor: '#00000000',
    statusBarContentColor: darkNav ? '#FFFFFF' : '#1E2B24',
    isStatusBarLightIcon: darkNav,
    navigationBarColor: '#00000000',
    navigationBarContentColor: darkNav ? '#FFFFFF' : '#1E2B24',
    isNavigationBarLightIcon: darkNav,
  };
  win.setWindowSystemBarProperties(props).catch(() => {
  });
}

function readInsets(win: window.Window): McInsets {
  const insets = emptyInsets();
  try {
    const sys = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
    insets.top = toVp(win, sys.topRect.height);
    insets.left = toVp(win, sys.leftRect.width);
    insets.right = toVp(win, sys.rightRect.width);
    let bottom = toVp(win, sys.bottomRect.height);
    if (!isPcDevice()) {
      const nav = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
      bottom = Math.max(toVp(win, nav.bottomRect.height), bottom);
    }
    insets.bottom = bottom;
  } catch (error) {
    return emptyInsets();
  }
  return insets;
}

function readSize(win: window.Window): number[] {
  try {
    const rect = win.getWindowProperties().windowRect;
    return [toVp(win, rect.width), toVp(win, rect.height)];
  } catch (error) {
    return [0, 0];
  }
}

export async function applyImmersive(context: common.UIAbilityContext, darkNav: boolean): Promise<McMetrics> {
  const metrics: McMetrics = { insets: emptyInsets(), widthVp: 0, heightVp: 0 };
  try {
    const win = await window.getLastWindow(context);
    await win.setWindowLayoutFullScreen(true);
    applyBarStyle(win, darkNav);
    metrics.insets = readInsets(win);
    const size = readSize(win);
    metrics.widthVp = size[0];
    metrics.heightVp = size[1];
  } catch (error) {
    metrics.insets = emptyInsets();
  }
  return metrics;
}

export function watchWindow(context: common.UIAbilityContext, onMetrics: (metrics: McMetrics) => void): void {
  window.getLastWindow(context).then((win: window.Window) => {
    win.on('windowSizeChange', () => {
      const size = readSize(win);
      onMetrics({ insets: readInsets(win), widthVp: size[0], heightVp: size[1] });
    });
    win.on('avoidAreaChange', () => {
      const size = readSize(win);
      onMetrics({ insets: readInsets(win), widthVp: size[0], heightVp: size[1] });
    });
  }).catch(() => {
  });
}
