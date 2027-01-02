import { AppStore, store } from '../model/Store';
import { McPalette, withAlpha } from '../common/Theme';
import { SpinKit, SpinType } from '@pura/spinkit';
import { dismissFeedFlash } from '../service/DataFeed';
import { motionDuration } from './MotionPrefs';

const FLASH_MS: number = 3600;

@ComponentV2
export struct DataFlashOverlay {
  @Local s: AppStore = store();
  private timer: number = -1;

  aboutToDisappear(): void {
    this.clearTimer();
  }

  @Monitor('s.feedFlash')
  onFlashChanged(): void {
    if (this.s.feedFlash) {
      this.armTimer();
    } else {
      this.clearTimer();
    }
  }

  aboutToAppear(): void {
    if (this.s.feedFlash) {
      this.armTimer();
    }
  }

  private clearTimer(): void {
    if (this.timer !== -1) {
      clearTimeout(this.timer);
      this.timer = -1;
    }
  }

  private armTimer(): void {
    this.clearTimer();
    this.timer = setTimeout(() => {
      this.timer = -1;
      dismissFeedFlash();
    }, FLASH_MS);
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private iconText(): string {
    if (this.s.feedState === 'updated') {
      return '✓';
    }
    if (this.s.feedState === 'latest') {
      return '✓';
    }
    if (this.s.feedState === 'failed') {
      return '!';
    }
    return '';
  }

  private titleText(): string {
    if (this.s.feedState === 'updated') {
      return this.s.text('feed_updated_body', '今日数据已更新', 'Today\'s data updated');
    }
    if (this.s.feedState === 'latest') {
      return this.s.text('feed_latest_body', '今日数据已是最新', 'Today\'s data is up to date');
    }
    if (this.s.feedState === 'failed') {
      return this.s.text('feed_failed_title', '今日数据更新失败', 'Today\'s data update failed');
    }
    return this.s.text('feed_checking_title', '正在检查每日数据…', 'Checking daily data…');
  }

  private iconTint(): string {
    if (this.s.feedState === 'failed') {
      return this.p().danger;
    }
    return this.p().success;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(this.p().scrim)
        .onClick(() => {
          dismissFeedFlash();
        })
      Column({ space: 10 }) {
        if (this.s.feedState === 'checking') {
          SpinKit({ spinType: SpinType.spinB, spinSize: 28, spinColor: this.p().accent })
        } else {
          Text(this.iconText())
            .width(32)
            .height(32)
            .borderRadius(16)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().onAccent)
            .backgroundColor(this.iconTint())
            .textAlign(TextAlign.Center)
        }
        Text(this.titleText())
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
          .textAlign(TextAlign.Center)
        if (this.s.feedMessage.length > 0) {
          Text(this.s.feedMessage)
            .fontSize(10.5)
            .fontColor(this.p().muted)
            .textAlign(TextAlign.Center)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        Text(this.s.text('feed_tap_skip', '点击任意位置关闭', 'Tap anywhere to dismiss'))
          .fontSize(9)
          .fontColor(this.p().muted)
      }
      .width(236)
      .padding({ left: 18, right: 18, top: 18, bottom: 14 })
      .backgroundColor(this.s.surfaceStrong())
      .backgroundEffect(this.s.cardEffect())
      .backgroundBlurStyle(this.s.cardBlur())
      .borderRadius(18)
      .border({ width: 1, color: this.s.edgeColor() })
      .shadow({ radius: 24, color: this.p().shadow, offsetY: 8 })
      .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
      .onClick(() => {
        dismissFeedFlash();
      })
    }
    .width('100%')
    .height('100%')
    .transition(TransitionEffect.OPACITY.animation({ duration: motionDuration(180), curve: Curve.FastOutSlowIn }))
    .zIndex(50)
  }
}
