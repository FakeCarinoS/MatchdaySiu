import { common } from '@kit.AbilityKit';
import { mediaquery } from '@kit.ArkUI';
import { AppStore, store } from '../model/Store';
import { MODULES } from '../model/StoreConfig';
import { compLabel, moduleLabel, moduleShort, t } from '../common/I18n';
import { APP_VERSION } from '../common/AppInfo';
import { McPalette, withAlpha, MOTION_FAST, pageSwap, blobSecond, blobThird } from '../common/Theme';
import { McBgResolution, resolveBackground } from '../common/Backgrounds';
import { CONTENT_MAX, LAYOUT_COMPACT, isExpanded, isRail, layoutOf, railWidth } from '../common/Responsive';
import { McMetrics, applyImmersive, watchWindow } from '../common/Window';

import lazy { FixturesPage } from '../view/FixturesPage';
import { HomePage } from '../view/HomePage';
import lazy { StandingsPage } from '../view/StandingsPage';
import lazy { SquadPage } from '../view/SquadPage';
import lazy { TeamDataPage } from '../view/TeamDataPage';
import lazy { ClubPage } from '../view/ClubPage';
import lazy { NewsPage } from '../view/NewsPage';
import lazy { ExplorePage } from '../view/ExplorePage';
import lazy { ProfilePage } from '../view/ProfilePage';
import { refreshLive } from '../service/Live';
import { checkDailyFeed } from '../service/DataFeed';
import { refreshFxRate } from '../service/Fx';
import { startLiveCenter, stopLiveCenter } from '../service/LiveCenter';
import { DataFlashOverlay } from '../common/DataFlashOverlay';
import { syncMatchReminders } from '../service/Reminder';
import { syncLiveView } from '../service/LiveView';
import lazy { TeamPicker } from '../view/TeamPicker';
import { FloatingDock } from '../view/FloatingDock';
import { StreamImportSheet, StreamPlayerOverlay } from '../view/StreamPanel';
import { immersiveMaterial } from '../common/Immersive';
import { SpinKit, SpinType } from '@pura/spinkit';
import { ConfettiOverlay } from '../common/ConfettiOverlay';

@Entry
@ComponentV2
struct Index {
  @Local s: AppStore = store();
  @Local layout: string = LAYOUT_COMPACT;
  @Local insetTop: number = 0;
  @Local insetBottom: number = 0;
  @Local insetLeft: number = 0;
  @Local insetRight: number = 0;

  private listenerMd?: mediaquery.MediaQueryListener;
  private listenerLg?: mediaquery.MediaQueryListener;
  private listenerDark?: mediaquery.MediaQueryListener;
  private lastDark: boolean = false;
  private ctx?: common.UIAbilityContext;

  onPageHide(): void {
    stopLiveCenter();
    this.s.saveSettingsNow();
  }

  onPageShow(): void {
    if (this.s.ready) {
      if (this.s.netRefresh) {
        refreshFxRate();
      }
      checkDailyFeed(true);
      startLiveCenter();
    }
  }

  aboutToAppear(): void {
    this.startInit();
    this.bindBreakpoints();
    this.bindAutoTheme();
    this.s.syncAppearance();
    setTimeout(() => {
      this.s.applyFontScale();
    }, 200);
  }

  onBackPress(): boolean {
    if (this.s.playingStreamUrl.length > 0) {
      this.s.stopStream();
      return true;
    }
    if (this.s.pendingStreamUrl.length > 0) {
      this.s.clearPendingStream();
      return true;
    }
    if (this.s.newsReaderOpen) {
      this.s.newsReaderOpen = false;
      return true;
    }
    if (this.s.exploreRowMenuOpen || this.s.exploreSheetOpen || this.s.fixturesSheetOpen) {
      this.s.closeSheetToken += 1;
      return true;
    }
    if (this.s.navStack.size() > 0) {
      this.s.navStack.pop();
      return true;
    }
    if (this.s.module !== 'home') {
      this.s.module = 'home';
      return true;
    }
    return false;
  }

  private bindAutoTheme(): void {
    this.listenerDark = this.getUIContext().getMediaQuery().matchMediaSync('(prefers-color-scheme: dark)');
    this.lastDark = this.listenerDark.matches;
    this.s.systemDark = this.lastDark;
    this.listenerDark.on('change', (result: mediaquery.MediaQueryResult) => {
      this.lastDark = result.matches;
      this.s.systemDark = result.matches;
      this.s.invalidatePalette();
      this.s.syncAppearance();
    });
  }

  private bindBreakpoints(): void {
    const mq = this.getUIContext().getMediaQuery();
    this.listenerMd = mq.matchMediaSync('(width >= 600vp)');
    this.listenerLg = mq.matchMediaSync('(width >= 1000vp)');
    this.applyBreakpoints();
    this.listenerMd.on('change', () => {
      this.applyBreakpoints();
    });
    this.listenerLg.on('change', () => {
      this.applyBreakpoints();
    });
  }

  private applyBreakpoints(): void {
    const md = this.listenerMd !== undefined && this.listenerMd.matches;
    const lg = this.listenerLg !== undefined && this.listenerLg.matches;
    const width = lg ? 1200 : (md ? 800 : 380);
    this.setLayout(layoutOf(width));
  }

  private setLayout(next: string): void {
    if (this.layout === next && this.s.layout === next) {
      return;
    }
    this.layout = next;
    this.s.layout = next;
  }

  private startInit(): void {
    const host = this.getUIContext().getHostContext();
    if (host === undefined) {
      this.s.failed = t('无法获取应用上下文：预览器不支持读取内嵌数据，请在模拟器或真机上运行',
        'No app context: the previewer cannot read bundled data. Run on an emulator or device.');
      return;
    }
    const ctx = host as common.UIAbilityContext;
    this.ctx = ctx;
    this.syncSystemBars();
    watchWindow(ctx, (metrics) => {
      this.insetTop = metrics.insets.top;
      this.insetBottom = metrics.insets.bottom;
      this.insetLeft = metrics.insets.left;
      this.insetRight = metrics.insets.right;
      this.syncContentInsets(metrics.insets.top, metrics.insets.bottom);
      if (metrics.widthVp > 0) {
        this.s.widthVp = metrics.widthVp;
        this.s.heightVp = metrics.heightVp;
        this.setLayout(layoutOf(metrics.widthVp));
      }
    });
    this.s.init(ctx).then(() => {
      if (this.s.netRefresh) {
        refreshLive();
        refreshFxRate();
        setTimeout(() => {
          checkDailyFeed(true);
        }, 700);
      }
      startLiveCenter();
      syncMatchReminders();
      syncLiveView(this.s).catch(() => {
      });
    }).catch((error: Error) => {
      this.s.failed = error.message;
    });
  }

  private syncContentInsets(top: number, bottom: number): void {
    this.s.contentTop = top + 6;
    this.s.contentBottom = 92 + bottom;
  }

  private syncSystemBars(): void {
    if (this.ctx === undefined) {
      return;
    }
    const ctx = this.ctx;
    applyImmersive(ctx, this.s.resolvedDark()).then((metrics: McMetrics) => {
      this.insetTop = metrics.insets.top;
      this.insetBottom = metrics.insets.bottom;
      this.insetLeft = metrics.insets.left;
      this.insetRight = metrics.insets.right;
      this.syncContentInsets(metrics.insets.top, metrics.insets.bottom);
      if (metrics.widthVp > 0) {
        this.s.widthVp = metrics.widthVp;
        this.s.heightVp = metrics.heightVp;
        this.setLayout(layoutOf(metrics.widthVp));
      }
    });
    setTimeout(() => {
      applyImmersive(ctx, this.s.resolvedDark());
    }, 600);
  }

  @Monitor('s.theme', 's.appearanceMode', 's.systemDark')
  onThemeChanged(): void {
    this.syncSystemBars();
  }

  aboutToDisappear(): void {
    stopLiveCenter();
    this.s.saveSettingsNow();
    if (this.listenerMd !== undefined) {
      this.listenerMd.off('change');
    }
    if (this.listenerLg !== undefined) {
      this.listenerLg.off('change');
    }
    if (this.listenerDark !== undefined) {
      this.listenerDark.off('change');
    }
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private freshnessText(): string {
    return this.s.feedStampText();
  }

  private frostedOn(): boolean {
    return this.s.frosted && this.s.glass > 0;
  }

  private rail(): boolean {
    return isRail(this.layout);
  }

  @Builder
  railItem(key: string, full: boolean) {
    Row({ space: 10 }) {
      Text(moduleShort(key))
        .fontSize(11)
        .fontColor(this.s.module === key ? Color.White : this.p().inkSoft)
        .width(full ? 30 : 44)
        .textAlign(TextAlign.Center)
      if (full) {
        Text(moduleLabel(key))
          .fontSize(13)
          .fontWeight(this.s.module === key ? FontWeight.Medium : FontWeight.Normal)
          .fontColor(this.s.module === key ? Color.White : this.p().ink)
          .maxLines(1)
        Blank()
        if (key === 'news' && this.s.unreadCount() > 0) {
          Text(`${this.s.unreadCount()}`)
            .fontSize(9)
            .fontColor(Color.White)
            .padding({ left: 6, right: 6, top: 1, bottom: 1 })
            .backgroundColor(this.p().accent)
            .borderRadius(8)
        }
      }
    }
    .width('100%')
    .height(isExpanded(this.layout) ? 40 : 40)
    .padding({ left: 4, right: 4 })
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.s.module === key ? this.p().accent : Color.Transparent)
    .borderRadius(10)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
    .hoverEffect(HoverEffect.Auto)
    .animation({ duration: MOTION_FAST, curve: Curve.EaseOut })
    .accessibilityGroup(true)
    .accessibilityText(moduleLabel(key))
    .accessibilityLevel('yes')
    .onClick(() => {
      if (this.s.module !== key) {
        this.s.module = key;
      }
    })
  }

  @Builder
  sideRail() {
    Column({ space: 4 }) {
      if (isExpanded(this.layout)) {
        Row({ space: 10 }) {
          Image($rawfile(this.s.logoPath(this.s.homeId)))
          .sourceSize({ width: 96, height: 96 })
            .width(38)
            .height(38)
            .objectFit(ImageFit.Contain)
          Column({ space: 2 }) {
            Text(this.s.displayName(this.s.homeId))
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.p().heroInk)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(`${compLabel(this.s.leagueOfHome())} · ${t('第', 'Rank ')}${this.s.homeTeam()?.rank ?? 0}`)
              .fontSize(10)
              .fontColor(withAlpha(this.p().heroInk, 0.75))
              .maxLines(1)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')
        .padding(12)
        .backgroundColor(withAlpha(this.p().heroBg, this.frostedOn() ? 0.84 : 1))
        .borderRadius(14)
      } else {
        Image($rawfile(this.s.logoPath(this.s.homeId)))
        .sourceSize({ width: 96, height: 96 })
          .width(34)
          .height(34)
          .objectFit(ImageFit.Contain)
          .margin({ top: 6, bottom: 6 })
      }

      ForEach(this.s.dockList(), (key: string) => {
        this.railItem(key, isExpanded(this.layout))
      }, (key: string) => key)
      Blank()
      if (isExpanded(this.layout)) {
        Text(`v${APP_VERSION}-harmony`)
          .fontSize(9)
          .fontColor(this.p().muted)
          .padding({ bottom: 8 })
      }
    }
    .width(railWidth(this.layout))
    .height('100%')
    .padding({ left: isExpanded(this.layout) ? 10 : 8, right: isExpanded(this.layout) ? 10 : 8, top: 10 + this.insetTop })
    .backgroundColor(withAlpha(this.p().navBg, this.frostedOn() ? 0.8 : 0.96))
  }

  @Builder
  navItem(key: string) {
    Column({ space: 3 }) {
      Text(moduleShort(key))
        .fontSize(11)
        .fontWeight(this.s.module === key ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.s.module === key ? this.p().accent : this.p().muted)
      Rect()
        .width(this.s.module === key ? 14 : 4)
        .height(3)
        .radius(2)
        .fill(this.s.module === key ? this.p().accent : Color.Transparent)
        .animation({ duration: MOTION_FAST, curve: Curve.EaseOut })
    }
    .layoutWeight(1)
    .height(48)
    .justifyContent(FlexAlign.Center)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.9 })
    .animation({ duration: MOTION_FAST, curve: Curve.EaseOut })
    .accessibilityGroup(true)
    .accessibilityText(moduleLabel(key))
    .accessibilityLevel('yes')
    .onClick(() => {
      if (this.s.module !== key) {
        this.s.module = key;
      }
    })
  }

  @Builder
  bottomBar() {
    Row() {
      ForEach(this.s.dockList(), (key: string) => {
        this.navItem(key)
      }, (key: string) => key)
    }
    .width('100%')
    .padding({ bottom: this.insetBottom, left: this.insetLeft, right: this.insetRight })
    .backgroundColor(withAlpha(this.p().navBg, this.frostedOn() ? 0.8 : 0.97))
    .border({ width: { top: 1 }, color: this.p().line })
  }

  @Builder
  pageHost() {
    if (this.s.module === 'home') {
      Column() {
        HomePage()
      }
      .width('100%')
      .height('100%')
      .transition(pageSwap())
    } else if (this.s.module === 'fixtures') {
      Column() {
        FixturesPage()
      }
      .width('100%')
      .height('100%')
      .transition(pageSwap())
    } else if (this.s.module === 'standings') {
      Column() {
        StandingsPage()
      }
      .width('100%')
      .height('100%')
      .transition(pageSwap())
    } else if (this.s.module === 'squad') {
      Column() {
        SquadPage()
      }
      .width('100%')
      .height('100%')
      .transition(pageSwap())
    } else if (this.s.module === 'teamdata') {
      Column() {
        TeamDataPage()
      }
      .width('100%')
      .height('100%')
      .transition(pageSwap())
    } else if (this.s.module === 'club') {
      Column() {
        ClubPage()
      }
      .width('100%')
      .height('100%')
      .transition(pageSwap())
    } else if (this.s.module === 'news') {
      Column() {
        NewsPage()
      }
      .width('100%')
      .height('100%')
      .transition(pageSwap())
    } else if (this.s.module === 'explore') {
      Column() {
        ExplorePage()
      }
      .width('100%')
      .height('100%')
      .transition(pageSwap())
    } else {
      Column() {
        ProfilePage()
      }
      .width('100%')
      .height('100%')
      .transition(pageSwap())
    }
  }

  @Builder
  pageBody() {
    this.pageHost()
  }

  @Builder
  contentArea() {
    Column() {
      this.pageBody()
    }
    .width('100%')
    .height('100%')
    .constraintSize({ maxWidth: CONTENT_MAX })
  }

  private blobAlpha(gain: number, base: number): number {
    const dim = this.s.bgUri.length > 0 ? 0.45 : 1;
    return (gain * this.s.strengthRatio() + base) * dim;
  }

  @Builder
  ambientBlob(color: string, size: number, x: string, y: number, opacity: number) {
    Column()
      .width(size)
      .height(size)
      .borderRadius(size / 2)
      .radialGradient({
        center: ['50%', '50%'],
        radius: '50%',
        colors: [[withAlpha(color, opacity), 0.0], [withAlpha(color, opacity * 0.55), 0.55], [withAlpha(color, 0.0), 1.0]],
      })
      .position({ x: x, y: y })
      .blur(36)
      .hitTestBehavior(HitTestMode.None)
  }

  private bgResolved(): McBgResolution {
    return resolveBackground(this.s.bgSource, this.s.bgPreset, this.s.bgUri, this.s.bgFileAvailable());
  }

  private presetColor(index: number): string {
    const colors = this.bgResolved().preset.colors;
    if (colors.length === 0) {
      return this.p().bg;
    }
    const safe = Math.min(colors.length - 1, Math.max(0, index));
    return colors[safe];
  }

  @Builder
  backgroundLayer() {
    if (this.bgResolved().source === 'custom') {
      Image(`file://${this.bgResolved().customUri}`)
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
    } else if (this.bgResolved().source === 'preset') {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(this.bgResolved().preset.preview)
        .linearGradient({
          angle: this.bgResolved().preset.angle,
          colors: [
            [withAlpha(this.presetColor(0), 0.92), 0.0],
            [withAlpha(this.presetColor(1), 0.82), 0.52],
            [withAlpha(this.presetColor(2), 0.72), 1.0],
          ],
        })
    } else {
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 165,
          colors: [[withAlpha(this.p().heroBg, 0.2), 0.0], [this.p().bg, 0.5], [this.p().bg, 1.0]],
        })
    }
    if (this.s.frosted && this.s.glass > 0 && this.bgResolved().source !== 'theme') {
      Column()
        .width('100%')
        .height('100%')
        .backgroundBlurStyle(this.s.bgBlur())
        .backgroundColor(withAlpha(this.p().bg, this.s.bgVeil()))
    }
    if (this.frostedOn() && (this.bgResolved().source === 'theme' || this.s.glow)) {
      this.ambientBlob(this.p().accent, 520, '-18%', -150, this.blobAlpha(0.42, 0.14))
      this.ambientBlob(blobSecond(this.s.theme, this.s.wallAccent), 460, '52%', 380, this.blobAlpha(0.34, 0.1))
      this.ambientBlob(blobThird(this.s.theme), 420, '-12%', 760, this.blobAlpha(0.3, 0.08))
      this.ambientBlob(this.p().accent, 380, '58%', 1240, this.blobAlpha(0.26, 0.07))
    }
  }

  @Builder
  statusScrim() {
    Column()
      .width('100%')
      .height(this.s.contentTop + 26)
      .linearGradient({
        angle: 180,
        colors: [
          [withAlpha(this.p().bg, 1.0), 0.0],
          [withAlpha(this.p().bg, 0.96), 0.58],
          [withAlpha(this.p().bg, 0.55), 0.82],
          [withAlpha(this.p().bg, 0.0), 1.0],
        ],
      })
      .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  bottomScrim() {
    Column() {
      Blank()
      Column()
        .width('100%')
        .height(this.insetBottom + 116)
        .linearGradient({
          angle: 0,
          colors: [
            [withAlpha(this.p().bg, 0.0), 0.0],
            [withAlpha(this.p().bg, 0.52), 0.3],
            [withAlpha(this.p().bg, 0.92), 0.7],
            [withAlpha(this.p().bg, 1.0), 1.0],
          ],
        })
        .hitTestBehavior(HitTestMode.None)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.End)
    .hitTestBehavior(HitTestMode.None)
  }

  private sheetOptions(): SheetOptions {
    const rail = this.rail();
    const options: SheetOptions = {
      height: SheetSize.MEDIUM,
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      dragBar: true,
      showClose: true,
      backgroundColor: Color.Transparent,
      preferType: SheetType.BOTTOM,
      systemMaterial: immersiveMaterial(4, false, false),
    };
    if (rail) {
      options.width = 560;
    }
    return options;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      this.backgroundLayer()

      Column() {
        if (!this.s.ready) {
          Column({ space: 10 }) {
            if (this.s.failed.length > 0) {
              Text(t('数据加载失败', 'Failed to load data'))
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.p().ink);
              Text(this.s.failed)
                .fontSize(12)
                .fontColor(this.p().muted)
                .textAlign(TextAlign.Center)
                .padding({ left: 24, right: 24 })
                .constraintSize({ maxWidth: 560 });
              Button(t('重试', 'Retry'))
                .fontSize(12)
                .height(32)
                .padding({ left: 18, right: 18 })
                .backgroundColor(this.p().accent)
                .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.92 })
                .onClick(() => {
                  this.startInit();
                });
            } else {
              SpinKit({ spinType: SpinType.spinB, spinSize: 34, spinColor: this.p().accent })
              Text(t('正在加载内嵌数据…', 'Loading bundled data…'))
                .fontSize(12)
                .fontColor(this.p().muted);
            }
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.rail()) {
          Row() {
            this.sideRail()
            Column() {
              this.contentArea()
            }
            .layoutWeight(1)
            .height('100%')
            .alignItems(HorizontalAlign.Center)
          }
          .layoutWeight(1)
          .width('100%')
        } else {
          Column() {
            this.contentArea()
          }
          .width('100%')
          .height('100%')
        }
      }
      .width('100%')
      .height('100%')

      this.statusScrim()

      if (this.s.ready && !this.rail()) {
        Column() {
          FloatingDock()
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.End)
        .hitTestBehavior(HitTestMode.Transparent)
        .opacity(this.s.overlayDepth > 0 || this.s.newsReaderOpen ? 0 : 1)
        .visibility(this.s.overlayDepth > 0 || this.s.newsReaderOpen ? Visibility.Hidden : Visibility.Visible)
        .animation({ duration: 180, curve: Curve.FastOutSlowIn })
      }

      if (this.s.ready && this.s.pendingStreamUrl.length > 0 && this.s.playingStreamUrl.length === 0) {
        StreamImportSheet()
      }

      if (this.s.playingStreamUrl.length > 0) {
        StreamPlayerOverlay()
      }

      if (this.s.celebration > 0) {
        ConfettiOverlay({ trigger: this.s.celebration })
      }

      if (this.s.feedFlash) {
        DataFlashOverlay()
      }
    }
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .bindSheet($$this.s.teamPicker, this.teamSheet(), this.sheetOptions())
  }

  @Builder
  teamSheet() {
    TeamPicker({
      close: () => {
        this.s.teamPicker = false;
      },
    })
  }
}
