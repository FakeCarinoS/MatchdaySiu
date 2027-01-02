import { AppStore, store } from '../model/Store';
import { McPalette } from './Theme';
import { t } from './I18n';

@ComponentV2
export struct McCountdown {
  @Param startUtc: string = '';
  @Local s: AppStore = store();
  @Local cdText: string = '';
  private timer: number = -1;

  aboutToAppear(): void {
    this.tick();
    this.timer = setInterval(() => {
      this.tick();
    }, 1000);
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  @Monitor('startUtc', 's.lang')
  onInputsChanged(): void {
    this.tick();
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tick(): void {
    const start = Date.parse(this.startUtc);
    if (Number.isNaN(start)) {
      this.cdText = t('时间待确认', 'TBD');
      return;
    }
    const diff = start - Date.now();
    if (diff <= 0) {
      this.cdText = t('即将开始', 'Starting');
      return;
    }
    const minutes = Math.floor(diff / 60000);
    const days = Math.floor(minutes / 1440);
    const hours = Math.floor((minutes % 1440) / 60);
    if (days >= 1) {
      this.cdText = `${days}${t(' 天 ', 'd ')}${hours}${t(' 小时', 'h')}`;
      return;
    }
    const mins = minutes % 60;
    const secs = Math.floor((diff % 60000) / 1000);
    this.cdText = `${hours.toString().padStart(2, '0')}:${mins.toString().padStart(2, '0')}:${secs.toString().padStart(2, '0')}`;
  }

  build() {
    Text(this.cdText)
      .fontSize(12)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.p().onAccent)
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      .backgroundColor(this.p().accent)
      .borderRadius(10)
  }
}
