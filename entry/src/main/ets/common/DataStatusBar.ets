import { AppStore, store } from '../model/Store';
import { McPalette, withAlpha } from './Theme';
import { t } from './I18n';
import { refreshEverything } from '../service/RefreshAll';

@ComponentV2
export struct DataStatusBar {
  @Local s: AppStore = store();
  @Local busy: boolean = false;

  private p(): McPalette {
    return this.s.themePalette();
  }

  private statusLabel(): string {
    if (this.busy || this.s.refreshing) {
      return t('正在更新数据…', 'Updating data…');
    }
    const note = this.s.liveNote;
    if (note.indexOf('不可用') >= 0 || note.indexOf('unreachable') >= 0 || note.indexOf('失败') >= 0) {
      return `${this.s.feedStampText()} · ${t('离线/源不可用，点击重试', 'Offline/source unavailable · tap to retry')}`;
    }
    return `${this.s.feedStampText()} · ${t('点击刷新', 'Tap to refresh')}`;
  }

  private async run(): Promise<void> {
    if (this.busy || this.s.refreshing) {
      return;
    }
    this.busy = true;
    const message = await refreshEverything();
    this.busy = false;
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  build() {
    Row({ space: 6 }) {
      Column()
        .width(6)
        .height(6)
        .borderRadius(3)
        .backgroundColor(this.busy || this.s.refreshing
          ? this.p().accent
          : (this.s.liveNote.indexOf('不可用') >= 0 || this.s.liveNote.indexOf('unreachable') >= 0
            ? this.p().danger : this.p().success))
      Text(this.statusLabel())
        .fontSize(9)
        .fontColor(this.p().muted)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      if (this.busy || this.s.refreshing) {
        Text(t('更新中', 'Syncing'))
          .fontSize(8.5)
          .fontColor(this.p().accent)
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 34 })
    .padding({ left: 8, right: 8, top: 6, bottom: 6 })
    .backgroundColor(this.s.surfaceSoft())
    .borderRadius(10)
    .border({ width: 1, color: withAlpha(this.p().line, 0.7) })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .accessibilityGroup(true)
    .accessibilityText(this.statusLabel())
    .accessibilityLevel('yes')
    .onClick(() => {
      this.run();
    })
  }
}
