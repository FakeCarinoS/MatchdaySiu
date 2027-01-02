import { AppStore, store } from '../model/Store';
import { McCareerSeason, McExplorePlayer, McRadarData } from '../model/Types';
import { McPalette, withAlpha } from '../common/Theme';
import { RadarChart } from '../common/RadarChart';
import { ValueChart } from '../common/ValueChart';
import { euroText } from '../common/CareerFormat';
import { playerRadar } from '../model/Radar';
import { t } from '../common/I18n';

interface McCareerBuild {
  rows: McCareerSeason[];
  history: boolean;
}

@ComponentV2
export struct PlayerInsight {
  @Param player: McExplorePlayer = {
    id: '', rawName: '', name: '', subName: '', clubId: '', clubName: '', league: '',
    position: '', positionGroup: '', value: 0, image: '', photoId: '', hasSeason: false,
    jersey: '', age: 0, foot: '', appearances: 0, goals: 0, assists: 0, starts: 0, slotName: '',
  };
  @Local s: AppStore = store();
  @Local radar: McRadarData = { axes: [], note: '', accent: '' };
  @Local radarSig: string = '';
  @Local rows: McCareerSeason[] = [];
  @Local chartRows: McCareerSeason[] = [];
  @Local chartSig: string = '';
  @Local hasHistory: boolean = false;

  aboutToAppear(): void {
    this.refresh();
  }

  @Monitor('player')
  onPlayerChanged(): void {
    this.refresh();
  }

  @Monitor('s.dataVersion')
  onDataChanged(): void {
    this.refresh();
  }

  private refresh(): void {
    if (this.player.hasSeason) {
      const data = playerRadar(this.s, this.player);
      this.radar = data;
      this.radarSig = `${this.player.id}|${this.player.goals}|${this.player.assists}|${this.player.appearances}|${this.player.starts}|${this.player.value}`;
    } else {
      this.radar = { axes: [], note: '', accent: '' };
      this.radarSig = `${this.player.id}-none`;
    }
    const built = this.buildRows();
    this.rows = built.rows;
    this.hasHistory = built.history;
    const chartMap: Record<string, McCareerSeason> = {};
    for (let i = 0; i < this.rows.length; i++) {
      const row = this.rows[i];
      if ((row.value ?? 0) > 0 && (row.season ?? '').length > 0) {
        chartMap[row.season ?? ''] = row;
      }
    }
    const keys = Object.keys(chartMap).sort();
    const chart: McCareerSeason[] = [];
    for (let i = 0; i < keys.length; i++) {
      chart.push(chartMap[keys[i]]);
    }
    this.chartRows = chart;
    let sig = this.player.id;
    for (let i = 0; i < chart.length; i++) {
      sig += `|${chart[i].season ?? ''}:${chart[i].value ?? 0}`;
    }
    this.chartSig = sig;
  }

  private buildRows(): McCareerBuild {
    const out: McCareerSeason[] = [];
    const history = this.s.careerSeasons(this.player.id);
    const seasonNow = this.currentSeason();
    const card = this.s.cardOf(this.player.id);
    const currentValue = this.s.playerValue(this.player.id) > 0 ? this.s.playerValue(this.player.id) : this.player.value;
    let pastCount = 0;
    for (let i = 0; i < history.length; i++) {
      const src = history[i];
      const isCurrent = src.is_current === true || (src.season ?? '') === seasonNow;
      if (isCurrent) {
        continue;
      }
      const row: McCareerSeason = {
        season: src.season ?? '',
        club: src.club ?? '',
        club_id: src.club_id ?? '',
        appearances: src.appearances ?? 0,
        goals: src.goals ?? 0,
        assists: src.assists ?? 0,
        yellow: src.yellow ?? 0,
        red: src.red ?? 0,
        value: src.value ?? 0,
        value_date: src.value_date ?? '',
        is_current: false,
      };
      out.push(row);
      pastCount += 1;
    }
    out.push({
      season: seasonNow,
      club: this.player.clubName,
      club_id: this.player.clubId,
      appearances: this.player.appearances,
      goals: this.player.goals,
      assists: this.player.assists,
      yellow: card === undefined ? 0 : (card.yellow ?? 0),
      red: card === undefined ? 0 : (card.red ?? 0),
      value: currentValue,
      value_date: '',
      is_current: true,
    });
    out.sort((a: McCareerSeason, b: McCareerSeason): number => {
      return (a.season ?? '').localeCompare(b.season ?? '');
    });
    return { rows: out, history: pastCount > 0 };
  }

  private currentSeason(): string {
    return this.s.snapshot.season ?? '2026/27';
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private rowKey(item: McCareerSeason, index: number): string {
    return `${item.season ?? ''}-${item.club ?? ''}-${item.club_id ?? ''}-${index}`;
  }

  private clubInitial(name: string): string {
    const clean = name.trim();
    return clean.length > 0 ? clean.substring(0, 1) : '·';
  }

  private currentEuro(): number {
    const value = this.s.playerValue(this.player.id);
    return value > 0 ? value : this.player.value;
  }

  private sourceLabel(): string {
    const raw = this.s.careers.source ?? '';
    if (raw.indexOf('Transfermarkt') >= 0 || raw.indexOf('Kaggle') >= 0) {
      return 'Transfermarkt / Kaggle';
    }
    return raw;
  }

  build() {
    Column({ space: 10 }) {
      Column({ space: 8 }) {
        Row() {
          Text(t('赛季表现雷达', 'Season radar'))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().ink)
          Blank()
          Text(t('六维 · 同位置百分位', '6 axes · position percentile'))
            .fontSize(9)
            .fontColor(this.p().muted)
        }
        .width('100%')
        if (this.player.hasSeason) {
          RadarChart({ radar: this.radar, signature: this.radarSig })
        } else {
          Text(t('暂无本赛季数据，无法生成雷达画像。', 'No season stats available for a radar profile.'))
            .fontSize(10)
            .fontColor(this.p().muted)
            .width('100%')
            .padding({ top: 8, bottom: 8 })
        }
      }
      .width('100%')
      .padding(12)
      .backgroundColor(this.s.surfaceSoft())
      .borderRadius(14)
      .border({ width: 1, color: this.p().line })

      Column({ space: 8 }) {
        Row() {
          Text(t('生涯与身价', 'Career & market value'))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().ink)
          Blank()
          Text(this.sourceLabel().length > 0 ? this.sourceLabel() : t('内置快照', 'Bundled snapshot'))
            .fontSize(8.5)
            .fontColor(this.p().muted)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .constraintSize({ maxWidth: 190 })
            .textAlign(TextAlign.End)
        }
        .width('100%')

        if (this.chartRows.length >= 2) {
          ValueChart({ seasons: this.chartRows, signature: this.chartSig })
        } else {
          Text(t('暂无多赛季身价数据，当前赛季身价见下方。', 'No multi-season valuation history; see current value below.'))
            .fontSize(9.5)
            .fontColor(this.p().muted)
            .width('100%')
        }

        if (this.currentEuro() > 0) {
          Row({ space: 6 }) {
            Text(t('当前身价', 'Current value'))
              .fontSize(9.5)
              .fontColor(this.p().muted)
            Blank()
            Text(euroText(this.currentEuro(), this.s.resolvedLang() === 'en'))
              .fontSize(10.5)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().ink)
            Text(this.s.cnyText(this.currentEuro()))
              .fontSize(9.5)
              .fontColor(this.p().accent)
          }
          .width('100%')
          .padding({ top: 2, bottom: 2 })
        }

        Row({ space: 6 }) {
          Text(t('赛季', 'Season'))
            .fontSize(9)
            .fontColor(this.p().muted)
            .width(48)
          Text(t('俱乐部', 'Club'))
            .fontSize(9)
            .fontColor(this.p().muted)
            .layoutWeight(1)
          Text(t('出场/进球/助攻', 'Apps/G/A'))
            .fontSize(9)
            .fontColor(this.p().muted)
            .width(76)
            .textAlign(TextAlign.End)
          Text(t('身价', 'Value'))
            .fontSize(9)
            .fontColor(this.p().muted)
            .width(64)
            .textAlign(TextAlign.End)
        }
        .width('100%')
        .padding({ top: 2, bottom: 4 })
        .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.7) })

        ForEach(this.rows, (item: McCareerSeason, index: number) => {
          Row({ space: 6 }) {
            Text(item.season ?? '')
              .fontSize(10)
              .fontWeight(item.is_current === true ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(item.is_current === true ? this.p().accent : this.p().inkSoft)
              .width(48)
            Row({ space: 4 }) {
              if ((item.club_id ?? '').length > 0 && this.s.team(item.club_id ?? '') !== undefined) {
                Image($rawfile(this.s.logoPath(item.club_id ?? '')))
                  .sourceSize({ width: 48, height: 48 })
                  .width(16)
                  .height(16)
                  .objectFit(ImageFit.Contain)
              } else {
                Text(this.clubInitial(item.club ?? ''))
                  .width(16)
                  .height(16)
                  .borderRadius(8)
                  .fontSize(8)
                  .fontColor(this.p().onAccent)
                  .backgroundColor(this.p().accent)
                  .textAlign(TextAlign.Center)
              }
              Text(item.club ?? '—')
                .fontSize(10)
                .fontColor(this.p().ink)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
            }
            .layoutWeight(1)
            .alignItems(VerticalAlign.Center)
            Text(`${item.appearances ?? 0}/${item.goals ?? 0}/${item.assists ?? 0}`)
              .fontSize(10)
              .fontColor(this.p().inkSoft)
              .width(76)
              .textAlign(TextAlign.End)
            Text(euroText(item.value ?? 0, this.s.resolvedLang() === 'en'))
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().ink)
              .width(64)
              .textAlign(TextAlign.End)
          }
          .width('100%')
          .padding({ top: 5, bottom: 5 })
          .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.45) })
        }, (item: McCareerSeason, index: number) => this.rowKey(item, index))

        if (!this.hasHistory) {
          Text(t('暂无历史生涯数据，当前仅展示本赛季与当前身价。',
            'No historical career data yet; showing the current season and current value only.'))
            .fontSize(8.5)
            .fontColor(this.p().muted)
            .width('100%')
            .padding({ top: 2 })
        }
        Text(this.s.fxNote())
          .fontSize(8)
          .fontColor(this.p().muted)
          .width('100%')
          .textAlign(TextAlign.End)
      }
      .width('100%')
      .padding(12)
      .backgroundColor(this.s.surfaceSoft())
      .borderRadius(14)
      .border({ width: 1, color: this.p().line })
    }
    .width('100%')
  }
}
