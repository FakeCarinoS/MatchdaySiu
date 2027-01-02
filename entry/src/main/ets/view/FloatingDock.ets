import { motion } from '@kit.MultimodalAwarenessKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppStore, store } from '../model/Store';
import { moduleLabel, moduleShort, t } from '../common/I18n';
import { McPalette, withAlpha, motionCurve } from '../common/Theme';
import { McVisualTokens, visualTokens } from '../common/VisualTokens';
import { moduleIcon } from '../common/Icons';
import { tapFeedback, confirmFeedback } from '../common/Haptic';
import { motionDuration } from '../common/MotionPrefs';

@ComponentV2
export struct FloatingDock {
  @Local s: AppStore = store();
  @Local orbOpen: boolean = false;
  @Local orbRight: boolean = true;
  @Local orbX: number = -1;
  @Local orbY: number = -1;
  @Local orbDragging: boolean = false;
  private orbDragStartX: number = 0;
  private orbDragStartY: number = 0;
  private lastDragEnd: number = 0;
  private gripBound: boolean = false;
  private onOperatingHand: (status: motion.OperatingHandStatus) => void =
    (status: motion.OperatingHandStatus): void => {
      if (!this.s.dockGrip) {
        return;
      }
      if (status === motion.OperatingHandStatus.LEFT_HAND_OPERATED) {
        this.orbRight = false;
      } else if (status === motion.OperatingHandStatus.RIGHT_HAND_OPERATED) {
        this.orbRight = true;
      }
    };

  aboutToAppear(): void {
    this.bindGrip();
    this.resetOrbPosition();
  }

  aboutToDisappear(): void {
    this.unbindGrip();
  }

  @Monitor('s.dockGrip')
  onGripSettingChanged(): void {
    if (this.s.dockGrip) {
      this.bindGrip();
    } else {
      this.unbindGrip();
      this.orbRight = true;
    }
    this.resetOrbPosition();
  }

  @Monitor('s.dockMode')
  onDockModeChanged(): void {
    this.orbOpen = false;
    this.s.dockCollapsed = false;
    this.resetOrbPosition();
  }

  @Monitor('s.widthVp', 's.heightVp', 's.contentTop', 's.contentBottom')
  onViewportChanged(): void {
    if (this.orbX >= 0 || this.orbY >= 0) {
      this.orbX = this.clampOrbX(this.orbCenterX());
      this.orbY = this.clampOrbY(this.orbCenterY());
    }
  }

  @Monitor('s.module')
  onModuleChanged(): void {
    if (this.s.dockMode === 'smart' && !this.s.dockCollapsed) {
      this.s.guardDock();
    }
  }

  private bindGrip(): void {
    if (this.gripBound || !this.s.dockGrip) {
      return;
    }
    try {
      if (!canIUse('SystemCapability.MultimodalAwareness.Motion')) {
        return;
      }
      motion.on('operatingHandChanged', this.onOperatingHand);
      this.gripBound = true;
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(0xA0000, 'dock', 'grip bind failed %{public}d %{public}s', err.code, err.message);
    }
  }

  private unbindGrip(): void {
    if (!this.gripBound) {
      return;
    }
    try {
      motion.off('operatingHandChanged', this.onOperatingHand);
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(0xA0000, 'dock', 'grip unbind failed %{public}d %{public}s', err.code, err.message);
    }
    this.gripBound = false;
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private items(): string[] {
    return this.s.dockList();
  }

  private satellites(): string[] {
    const all = this.items();
    const out: string[] = [];
    for (let i = 0; i < all.length; i++) {
      if (all[i] !== this.s.module) {
        out.push(all[i]);
      }
    }
    return out;
  }

  private slotWidth(): number {
    return 58;
  }

  private dockWidth(): number {
    return this.slotWidth() * this.items().length + 16;
  }

  private bottomInset(): number {
    return Math.max(0, this.s.contentBottom - 92);
  }

  private dockVisible(): boolean {
    if (this.s.dockMode === 'dock') {
      return true;
    }
    if (this.s.dockMode === 'orb') {
      return false;
    }
    return !this.s.dockCollapsed;
  }

  private orbVisible(): boolean {
    if (this.s.dockMode === 'orb') {
      return true;
    }
    if (this.s.dockMode === 'dock') {
      return false;
    }
    return this.s.dockCollapsed;
  }

  private resetOrbPosition(): void {
    this.orbX = -1;
    this.orbY = -1;
    this.orbDragging = false;
  }

  private orbDefaultX(): number {
    const width = this.s.widthVp > 0 ? this.s.widthVp : 420;
    return this.orbRight ? width - 40 : 40;
  }

  private orbDefaultY(): number {
    const height = this.s.heightVp > 0 ? this.s.heightVp : 906;
    return height - this.bottomInset() - 138;
  }

  private orbCenterX(): number {
    return this.orbX >= 0 ? this.orbX : this.orbDefaultX();
  }

  private orbCenterY(): number {
    return this.orbY >= 0 ? this.orbY : this.orbDefaultY();
  }

  private orbOnRight(): boolean {
    if (this.orbX >= 0) {
      const width = this.s.widthVp > 0 ? this.s.widthVp : 420;
      return this.orbX >= width / 2;
    }
    return this.orbRight;
  }

  private orbInTopHalf(): boolean {
    const height = this.s.heightVp > 0 ? this.s.heightVp : 906;
    return this.orbCenterY() < height * 0.46;
  }

  private clampOrbX(value: number): number {
    const width = this.s.widthVp > 0 ? this.s.widthVp : 420;
    const min = 34;
    const max = Math.max(min, width - 34);
    return Math.min(max, Math.max(min, value));
  }

  private clampOrbY(value: number): number {
    const height = this.s.heightVp > 0 ? this.s.heightVp : 906;
    const min = Math.max(this.s.contentTop, 0) + 48;
    const max = Math.max(min, height - Math.max(this.s.contentBottom, 0) - 48);
    return Math.min(max, Math.max(min, value));
  }

  private onOrbPanStart(): void {
    this.orbDragStartX = this.orbCenterX();
    this.orbDragStartY = this.orbCenterY();
    this.orbDragging = true;
    confirmFeedback();
  }

  private onOrbPanUpdate(event: GestureEvent): void {
    this.orbX = this.clampOrbX(this.orbDragStartX + event.offsetX);
    this.orbY = this.clampOrbY(this.orbDragStartY + event.offsetY);
  }

  private onOrbPanEnd(event: GestureEvent): void {
    this.orbDragging = false;
    this.lastDragEnd = Date.now();
    const moved = Math.abs(event.offsetX) + Math.abs(event.offsetY) > 8;
    if (!moved) {
      return;
    }
    tapFeedback();
    const targetX = this.clampOrbX(this.orbCenterX() + event.velocityX * 0.12);
    const targetY = this.clampOrbY(this.orbCenterY() + event.velocityY * 0.1);
    const width = this.s.widthVp > 0 ? this.s.widthVp : 420;
    this.orbRight = targetX >= width / 2;
    this.getUIContext().animateTo({ duration: motionDuration(360), curve: motionCurve() }, () => {
      this.orbX = targetX;
      this.orbY = targetY;
    });
  }

  private arcRadius(count: number): number {
    return count >= 5 ? 104 : 90;
  }

  private arcAngle(index: number, count: number): number {
    return count <= 1 ? 45 : 6 + (84 - 6) * index / (count - 1);
  }

  private arcItemX(index: number, count: number): number {
    const rad = this.arcAngle(index, count) * Math.PI / 180;
    const radius = this.arcRadius(count);
    const dir = this.orbOnRight() ? -1 : 1;
    return this.orbCenterX() + dir * Math.cos(rad) * radius - 27;
  }

  private arcItemY(index: number, count: number): number {
    const rad = this.arcAngle(index, count) * Math.PI / 180;
    const radius = this.arcRadius(count);
    const dir = this.orbInTopHalf() ? 1 : -1;
    return this.orbCenterY() + dir * Math.sin(rad) * radius - 29;
  }

  private orbTap(): void {
    if (Date.now() - this.lastDragEnd < 260) {
      return;
    }
    tapFeedback();
    if (this.s.dockMode === 'orb') {
      this.orbOpen = !this.orbOpen;
      return;
    }
    if (this.s.dockMode === 'smart' && this.s.dockCollapsed) {
      this.orbOpen = false;
      this.s.holdDockOpen();
    }
  }

  private go(key: string): void {
    if (this.s.dockMode === 'smart') {
      this.s.holdDockOpen();
    }
    if (this.s.module !== key) {
      this.s.module = key;
    }
    this.orbOpen = false;
  }

  @Builder
  dockItem(key: string) {
    Column({ space: 2 }) {
      SymbolGlyph(moduleIcon(key, this.s.module === key))
        .fontSize(20)
        .fontColor([this.s.module === key ? this.p().onAccent : this.p().inkSoft])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
        .animation({ duration: motionDuration(240), curve: motionCurve() })
      Text(moduleShort(key))
        .fontSize(10)
        .fontWeight(this.s.module === key ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(this.s.module === key ? this.p().onAccent : this.p().inkSoft)
        .textAlign(TextAlign.Center)
        .maxLines(1)
    }
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .borderRadius(this.tk().cardRadius)
    .backgroundColor(this.s.module === key ? withAlpha(this.p().accent, 0.6) : Color.Transparent)
    .animation({ duration: 280, curve: motionCurve() })
    .accessibilityGroup(true)
    .accessibilityText(moduleLabel(key))
    .accessibilityLevel('yes')
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down && this.s.dockMode === 'smart') {
        this.s.guardDock();
      }
    })
    .onClick(() => {
      this.go(key);
    })
  }

  @Builder
  arcItem(key: string, index: number, count: number) {
    Column({ space: 2 }) {
      Column() {
        SymbolGlyph(moduleIcon(key, false))
          .fontSize(20)
          .fontColor([this.p().accent])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      }
      .width(42)
      .height(42)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .borderRadius(21)
      .backgroundColor(this.s.surface())
      .backgroundBlurStyle(this.s.cardBlur())
      .border({ width: 1, color: this.s.edgeColor() })
      .shadow({ radius: 10, color: this.p().shadow, offsetX: 0, offsetY: 3 })
      Text(moduleShort(key))
        .fontSize(9)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().ink)
        .padding({ left: 5, right: 5, top: 1, bottom: 1 })
        .backgroundColor(this.s.surfaceSoft())
        .borderRadius(6)
        .maxLines(1)
    }
    .width(54)
    .height(58)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .position({ x: this.arcItemX(index, count), y: this.arcItemY(index, count) })
    .transition(TransitionEffect.OPACITY.animation({ duration: 180, delay: index * 35, curve: motionCurve() })
      .combine(TransitionEffect.scale({ x: 0.55, y: 0.55 })
        .animation({ duration: 240, delay: index * 35, curve: motionCurve() })))
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.9 })
    .accessibilityGroup(true)
    .accessibilityText(moduleLabel(key))
    .accessibilityLevel('yes')
    .onClick(() => {
      this.go(key);
    })
  }

  @Builder
  orbHalo() {
    Stack() {
    }
    .width(74)
    .height(74)
    .borderRadius(37)
    .backgroundColor(withAlpha(this.p().accent, 0.08))
    .border({ width: 1.5, color: withAlpha(this.p().accent, 0.45) })
    .shadow({ radius: 24, color: withAlpha(this.p().accent, 0.34), offsetX: 0, offsetY: 0 })
    .position({ x: this.orbCenterX() - 37, y: this.orbCenterY() - 37 })
    .hitTestBehavior(HitTestMode.None)
    .transition(TransitionEffect.OPACITY.animation({ duration: 160, curve: Curve.FastOutSlowIn })
      .combine(TransitionEffect.scale({ x: 0.72, y: 0.72 })
        .animation({ duration: 220, curve: motionCurve() })))
  }

  @Builder
  orbButton() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.orbOpen) {
        Text('×')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().accent)
          .transition(TransitionEffect.OPACITY.animation({ duration: 140, curve: Curve.FastOutSlowIn }))
      } else {
        SymbolGlyph(moduleIcon(this.s.module, true))
          .fontSize(23)
          .fontColor([this.p().accent])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
          .transition(TransitionEffect.OPACITY.animation({ duration: 140, curve: Curve.FastOutSlowIn }))
      }
    }
    .width(52)
    .height(52)
    .borderRadius(26)
    .backgroundColor(this.s.surfaceStrong())
    .backgroundBlurStyle(this.s.cardBlur())
    .border({ width: 1.2, color: withAlpha(this.p().accent, this.orbDragging ? 0.85 : (this.orbOpen ? 0.72 : 0.42)) })
    .shadow({
      radius: this.orbDragging ? 22 : 16,
      color: this.p().shadow,
      offsetX: 0,
      offsetY: this.orbDragging ? 8 : 5,
    })
    .scale({ x: this.orbDragging ? 1.1 : (this.orbOpen ? 1.06 : 1), y: this.orbDragging ? 1.1 : (this.orbOpen ? 1.06 : 1) })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.9 })
    .position({ x: this.orbCenterX() - 26, y: this.orbCenterY() - 26 })
    .accessibilityGroup(true)
    .accessibilityText(this.s.dockMode === 'smart' ? t('恢复底部导航', 'Restore dock')
      : (this.orbOpen ? t('收起导航', 'Collapse navigation') : t('展开导航', 'Open navigation')))
    .accessibilityLevel('yes')
    .gesture(
      PanGesture({ direction: PanDirection.All, distance: 2 })
        .onActionStart(() => {
          this.onOrbPanStart();
        })
        .onActionUpdate((event: GestureEvent) => {
          this.onOrbPanUpdate(event);
        })
        .onActionEnd((event: GestureEvent) => {
          this.onOrbPanEnd(event);
        })
        .onActionCancel(() => {
          this.orbDragging = false;
          this.lastDragEnd = Date.now();
        })
    )
    .onClick(() => {
      this.orbTap();
    })
  }

  @Builder
  orbitBackdrop() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor(this.p().scrim)
      .transition(TransitionEffect.OPACITY.animation({ duration: 160, curve: Curve.FastOutSlowIn }))
      .onClick(() => {
        this.orbOpen = false;
      })
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Row() {
        Row() {
          ForEach(this.items(), (key: string) => {
            this.dockItem(key)
          }, (key: string) => key)
        }
        .width(this.dockWidth())
        .height(62)
        .padding({ left: 4, right: 4, top: 2, bottom: 2 })
        .justifyContent(FlexAlign.SpaceEvenly)
        .alignItems(VerticalAlign.Center)
        .backgroundColor(this.s.surface())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(31)
        .border({ width: 1, color: this.s.edgeColor() })
        .shadow({ radius: 18, color: this.p().shadow, offsetX: 0, offsetY: 6 })
        .hitTestBehavior(this.dockVisible() ? HitTestMode.Default : HitTestMode.None)
      }
      .width('100%')
      .height('100%')
      .padding({ bottom: this.bottomInset() + 4 })
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Bottom)
      .translate({ y: this.dockVisible() ? 0 : 110 })
      .opacity(this.dockVisible() ? 1 : 0)
      .hitTestBehavior(HitTestMode.None)
      .animation({ duration: motionDuration(260), curve: motionCurve() })

      if (this.orbVisible()) {
        if (this.orbOpen) {
          this.orbitBackdrop()
        }
        if (this.orbOpen) {
          ForEach(this.satellites(), (key: string, index: number) => {
            this.arcItem(key, index, this.satellites().length)
          }, (key: string) => key)
        }
        if (this.orbDragging) {
          this.orbHalo()
        }
        this.orbButton()
      }
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
  }
}
