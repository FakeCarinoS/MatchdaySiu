import { AppStore, store } from '../model/Store';
import { McMatch, McWeatherInfo } from '../model/Types';
import { McPalette } from './Theme';
import { fetchMatchWeather, weatherCodeLabel } from '../service/Weather';
import { t } from './I18n';

@ComponentV2
export struct MatchWeather {
  @Param match: McMatch | undefined = undefined;
  @Local s: AppStore = store();
  @Local info: McWeatherInfo | undefined = undefined;
  private signature: string = '';
  private alive: boolean = true;

  aboutToAppear(): void {
    this.refresh();
  }

  aboutToDisappear(): void {
    this.alive = false;
  }

  @Monitor('match')
  onMatchChanged(): void {
    this.refresh();
  }

  @Monitor('s.dataVersion')
  onDataChanged(): void {
    this.refresh();
  }

  private refresh(): void {
    const m = this.match;
    if (m === undefined) {
      this.info = undefined;
      this.signature = '';
      return;
    }
    const key = `${m.competition ?? ''}|${m.event_id ?? ''}|${m.start_utc ?? ''}|${m.home?.id ?? ''}`;
    if (key === this.signature && this.info !== undefined) {
      return;
    }
    this.signature = key;
    this.info = undefined;
    fetchMatchWeather(this.s, m).then((w: McWeatherInfo | undefined) => {
      if (this.alive && this.signature === key) {
        this.info = w;
      }
    }).catch(() => {
    });
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private summary(): string {
    const w = this.info;
    if (w === undefined) {
      return '';
    }
    const en = this.s.resolvedLang() === 'en';
    const label = weatherCodeLabel(w.code, en);
    if (en) {
      return `${label} · ${Math.round(w.temp)}°C · rain ${Math.round(w.rain)}% · wind ${Math.round(w.wind)} km/h`;
    }
    return `${label} · ${Math.round(w.temp)}°C · 降水 ${Math.round(w.rain)}% · 风 ${Math.round(w.wind)} km/h`;
  }

  build() {
    if (this.info !== undefined) {
      Row({ space: 6 }) {
        Text(t('比赛天气', 'Match weather'))
          .fontSize(9.5)
          .fontColor(this.p().muted)
        Text(this.summary())
          .fontSize(10)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().inkSoft)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 8, right: 8, top: 5, bottom: 5 })
      .backgroundColor(this.s.surfaceSoft())
      .borderRadius(8)
      .border({ width: 1, color: this.p().line })
    }
  }
}
