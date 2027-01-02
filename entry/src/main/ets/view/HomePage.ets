import { AppStore, store } from '../model/Store';
import { HOME_CARDS } from '../model/StoreConfig';
import {
  McEvent,
  McLiveDetail,
  McExploreClub,
  McExploreCoach,
  McExplorePlayer,
  McLeader,
  McMatch,
  McPlayer,
  McStandingRow,
} from '../model/Types';
import { McChip } from '../common/McChip';
import { McPalette, withAlpha } from '../common/Theme';
import { McVisualTokens, visualTokens } from '../common/VisualTokens';
import { compLabel, moduleLabel, t, weekLabel } from '../common/I18n';
import { moduleIcon } from '../common/Icons';
import { scrollBarState } from '../common/Responsive';
import { ClubHero } from './ClubHero';
import { MatchWeather } from '../common/MatchWeather';
import { DataStatusBar } from '../common/DataStatusBar';
import { askExportScope, exportHomeIcs } from '../service/IcsExport';
import { refreshEverything } from '../service/RefreshAll';
import { confirmFeedback, tapFeedback } from '../common/Haptic';

@ComponentV2
export struct HomePage {
  @Local s: AppStore = store();
  @Local edit: boolean = false;
  @Local cdText: string = '';
  @Local pulling: boolean = false;
  private timer: number = -1;
  private scroller: Scroller = new Scroller();
  private lastDragStep: number = 0;

  aboutToAppear(): void {
    this.tick();
    this.timer = setInterval(() => {
      this.tick();
    }, 1000);
    if (this.s.homeScroll > 0) {
      setTimeout(() => {
        this.scroller.scrollTo({ xOffset: 0, yOffset: this.s.homeScroll });
      }, 120);
    }
  }

  @Monitor('s.module')
  onModuleChanged(): void {
    if (this.s.module !== 'home') {
      this.edit = false;
      this.s.homeScroll = this.scroller.currentOffset().yOffset;
    }
  }

  private doRefresh(): void {
    refreshEverything().then((message: string) => {
      this.pulling = false;
      this.getUIContext().getPromptAction().showToast({ message: message });
    }).catch(() => {
      this.pulling = false;
    });
  }

  private resetHomeLayout(): void {
    this.s.homeCardReset();
    this.s.quickReset();
    confirmFeedback();
    this.getUIContext().getPromptAction().showToast({ message: t('已恢复默认布局', 'Default layout restored') });
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private followPlayers(): McExplorePlayer[] {
    const all = this.s.explorePlayers();
    const out: McExplorePlayer[] = [];
    for (let i = 0; i < this.s.favPlayers.length; i++) {
      const id = this.s.favPlayers[i];
      for (let j = 0; j < all.length; j++) {
        if (all[j].id === id) {
          out.push(all[j]);
          break;
        }
      }
    }
    return out;
  }

  private followCoaches(): McExploreCoach[] {
    const all = this.s.exploreCoaches();
    const out: McExploreCoach[] = [];
    for (let i = 0; i < this.s.favCoaches.length; i++) {
      const id = this.s.favCoaches[i];
      for (let j = 0; j < all.length; j++) {
        if (all[j].id === id) {
          out.push(all[j]);
          break;
        }
      }
    }
    return out;
  }

  private followClubs(): McExploreClub[] {
    const all = this.s.exploreClubs();
    const ids = this.s.followList();
    const out: McExploreClub[] = [];
    for (let i = 0; i < ids.length; i++) {
      const id = ids[i];
      for (let j = 0; j < all.length; j++) {
        if (all[j].id === id) {
          out.push(all[j]);
          break;
        }
      }
    }
    return out;
  }

  private openFollowEntity(kind: string, id: string): void {
    this.s.pendingExploreKind = kind;
    this.s.pendingExploreId = id;
    this.s.module = 'explore';
  }

  private async exportIcs(): Promise<void> {
    askExportScope(this.getUIContext(), (includePast: boolean) => {
      this.runExport(includePast);
    });
  }

  private async runExport(includePast: boolean): Promise<void> {
    const result = await exportHomeIcs(this.s, includePast);
    const message = result === 'ok' ? t('日历已导出', 'Calendar exported')
      : (result === 'cancel' ? t('导出已取消', 'Export cancelled') : t('导出失败', 'Export failed'));
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private tick(): void {
    const m = this.s.homeUpcoming();
    if (m === undefined) {
      this.cdText = '';
      return;
    }
    const start = Date.parse(m.start_utc ?? '');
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

  private primaryMatch(): McMatch | undefined {
    const detail = this.s.liveCenterDetail;
    if (detail !== undefined && detail.state !== 'pre') {
      const hit = this.s.matchById(detail.event_id);
      if (hit !== undefined) {
        return hit;
      }
    }
    return this.s.homeUpcoming();
  }

  private liveDetail(): McLiveDetail | undefined {
    const detail = this.s.liveCenterDetail;
    if (detail === undefined || detail.state === 'pre') {
      return undefined;
    }
    const match = this.primaryMatch();
    if (match === undefined) {
      return undefined;
    }
    const eventId = (match.event_id ?? '').length > 0 ? (match.event_id ?? '') : (match.id ?? '');
    return eventId === detail.event_id ? detail : undefined;
  }

  private nextCardTitle(): string {
    const detail = this.liveDetail();
    if (detail !== undefined) {
      return detail.state === 'post'
        ? t('已结束 · 主队', 'Full time · Home')
        : t('比赛中 · 主队', 'Live · Home team');
    }
    return t('下一场 · 主队', 'Next match');
  }

  private nextCardTrailing(): string {
    const detail = this.liveDetail();
    if (detail !== undefined && detail.state === 'in') {
      return detail.clock.length > 0 ? detail.clock : t('进行中', 'LIVE');
    }
    if (detail !== undefined && detail.state === 'post') {
      return 'FT';
    }
    return compLabel(this.s.leagueOfHome());
  }

  private nextCardPill(): string {
    const detail = this.liveDetail();
    if (detail !== undefined) {
      if (detail.state === 'post') {
        return t('已结束', 'FT');
      }
      return detail.detail.length > 0 ? detail.detail : t('比赛中', 'LIVE');
    }
    return this.cdText;
  }

  private scoreText(): string {
    const detail = this.liveDetail();
    if (detail !== undefined) {
      return `${detail.home_score}:${detail.away_score}`;
    }
    return 'VS';
  }

  private liveEvents(): McEvent[] {
    const detail = this.liveDetail();
    if (detail === undefined) {
      return [];
    }
    const out: McEvent[] = [];
    for (let i = detail.events.length - 1; i >= 0; i--) {
      out.push(detail.events[i]);
    }
    return out;
  }

  private eventKindLabel(kind: string): string {
    if (kind === 'goal' || kind === 'penalty' || kind === 'own_goal') {
      if (kind === 'own_goal') {
        return t('乌龙', 'OG');
      }
      if (kind === 'penalty') {
        return t('点球', 'Pen');
      }
      return t('进球', 'Goal');
    }
    if (kind === 'yellow') {
      return t('黄牌', 'Yellow');
    }
    if (kind === 'yellow_red') {
      return t('两黄罚下', '2nd yellow');
    }
    if (kind === 'red') {
      return t('红牌', 'Red');
    }
    if (kind === 'sub') {
      return t('换人', 'Sub');
    }
    return kind;
  }

  private eventTint(kind: string): string {
    if (kind === 'goal' || kind === 'penalty' || kind === 'own_goal') {
      return this.p().success;
    }
    if (kind === 'yellow') {
      return this.p().warning;
    }
    if (kind === 'red' || kind === 'yellow_red') {
      return this.p().danger;
    }
    return this.p().accent;
  }

  private eventLine(item: McEvent): string {
    const player = this.s.playerName(item.player_id ?? '', item.player ?? '');
    const assist = (item.assist ?? '').length > 0 ? this.s.playerName(item.assist_id ?? '', item.assist ?? '') : '';
    if (item.kind === 'sub') {
      return `${t('上', 'In')} ${player}  /  ${t('下', 'Out')} ${assist}`;
    }
    if (assist.length > 0) {
      if (item.kind === 'goal' || item.kind === 'penalty') {
        return `${player} (${t('助攻', 'A')} ${assist})`;
      }
      return `${player} · ${assist}`;
    }
    return player;
  }

  private cardTitle(key: string): string {
    if (key === 'next') {
      return t('下一场', 'Next match');
    }
    if (key === 'last') {
      return t('最近战报', 'Last result');
    }
    if (key === 'standing') {
      return t('积分摘要', 'Table');
    }
    if (key === 'scorers') {
      return t('射手 / 助攻', 'Leaders');
    }
    if (key === 'squad') {
      return t('阵容迷你图', 'Mini squad');
    }
    return t('快捷入口', 'Shortcuts');
  }

  private move(key: string, step: number): void {
    const list = this.s.homeCardList();
    const at = list.indexOf(key);
    if (at < 0) {
      return;
    }
    const to = at + step;
    if (to < 0 || to >= list.length) {
      return;
    }
    tapFeedback();
    this.getUIContext().animateTo({ duration: 220, curve: Curve.FastOutSlowIn }, () => {
      this.s.homeCardMove(at, to);
    });
  }

  private leadersOf(category: string): McLeader[] {
    const stats = this.s.teamStats(this.s.homeId);
    if (stats === undefined) {
      return [];
    }
    const map = stats.leaders ?? {};
    return (map[category] ?? []).slice(0, 3);
  }

  private tableRows(): McStandingRow[] {
    const rows = this.s.standings(this.s.leagueOfHome());
    const out: McStandingRow[] = [];
    for (let i = 0; i < rows.length && i < 5; i++) {
      out.push(rows[i]);
    }
    for (let i = 0; i < rows.length; i++) {
      if ((rows[i].team_id ?? '') === this.s.homeId) {
        if (out.indexOf(rows[i]) < 0) {
          out.push(rows[i]);
        }
        break;
      }
    }
    return out;
  }

  private lastLine(): string {
    const m = this.s.homeLastResult();
    if (m === undefined) {
      return '';
    }
    const comp = (m.competition_name ?? '').length > 0
      ? (m.competition_name ?? '')
      : compLabel(m.competition ?? '');
    const venue = m.home?.id === this.s.homeId ? t('主场', 'Home') : t('客场', 'Away');
    return `${m.date_cst ?? ''} · ${comp} · ${venue}`;
  }

  private resultText(): string {
    const m = this.s.homeLastResult();
    if (m === undefined) {
      return '';
    }
    const r = this.resultOf(m);
    return r > 0 ? t('胜', 'W') : (r < 0 ? t('负', 'L') : t('平', 'D'));
  }

  private resultTint(): string {
    const m = this.s.homeLastResult();
    if (m === undefined) {
      return '';
    }
    const r = this.resultOf(m);
    return r > 0 ? this.p().success : (r < 0 ? this.p().danger : this.p().muted);
  }

  private resultOf(m: McMatch): number {
    const mine = m.home?.id === this.s.homeId ? (m.home_score ?? 0) : (m.away_score ?? 0);
    const other = m.home?.id === this.s.homeId ? (m.away_score ?? 0) : (m.home_score ?? 0);
    if (mine > other) {
      return 1;
    }
    return mine < other ? -1 : 0;
  }

  @Builder
  cardHead(icon: string, title: string, trailing: string, tint: string) {
    Row({ space: 6 }) {
      SymbolGlyph(moduleIcon(icon, true))
        .fontSize(14)
        .fontColor([this.p().accent])
      Text(title)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().ink)
        .maxLines(1)
      Blank()
      if (trailing.length > 0) {
        Text(trailing)
          .fontSize(10)
          .fontColor(tint.length > 0 ? this.p().onAccent : this.p().accent)
          .padding({ left: 8, right: 8, top: 2, bottom: 2 })
          .backgroundColor(tint.length > 0 ? tint : this.p().accentSoft)
          .borderRadius(8)
      }
    }
    .width('100%')
  }

  @Builder
  blank(text: string) {
    Column({ space: 6 }) {
      Text(text)
        .fontSize(12)
        .fontColor(this.p().muted)
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding(18)
  }

  @Builder
  nextCardHead() {
    Row({ space: 6 }) {
      SymbolGlyph(moduleIcon('fixtures', true))
        .fontSize(14)
        .fontColor([this.p().accent])
      Text(this.nextCardTitle())
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().ink)
        .maxLines(1)
      Blank()
      if (this.nextCardTrailing().length > 0) {
        Text(this.nextCardTrailing())
          .fontSize(10)
          .fontColor(this.p().accent)
          .padding({ left: 8, right: 8, top: 2, bottom: 2 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(8)
      }
    }
    .width('100%')
  }

  @Builder
  nextCard() {
    Column({ space: 10 }) {
      this.nextCardHead()

      if (this.primaryMatch() !== undefined) {
        Row({ space: 8 }) {
          Column({ space: 2 }) {
            Text(this.primaryMatch()?.date_cst ?? '')
              .fontSize(this.tk().sectionTitle)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.p().ink)
            Text(`${weekLabel(this.primaryMatch()?.weekday_cst ?? 0)} · ${this.primaryMatch()?.time_cst ?? ''}`)
              .fontSize(10)
              .fontColor(this.p().muted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text(this.nextCardPill())
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().onAccent)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            .backgroundColor(this.liveDetail() !== undefined && this.liveDetail()?.state === 'post'
              ? withAlpha(this.p().ink, 0.72) : this.p().accent)
            .borderRadius(10)
        }
        .width('100%')

        Row({ space: 10 }) {
          Column({ space: 4 }) {
            Image($rawfile(this.s.logoPath(this.primaryMatch()?.home?.id ?? '')))
              .sourceSize({ width: 96, height: 96 })
              .width(30)
              .height(30)
              .objectFit(ImageFit.Contain)
            Text(this.s.teamLabel(this.primaryMatch()?.home ?? { id: '', name: '' }))
              .fontSize(11)
              .fontColor(this.p().ink)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)

          Text(this.scoreText())
            .fontSize(this.liveDetail() !== undefined ? 22 : 11)
            .fontWeight(this.liveDetail() !== undefined ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.liveDetail() !== undefined ? this.p().ink : this.p().muted)
            .padding({ left: 8, right: 8 })

          Column({ space: 4 }) {
            Image($rawfile(this.s.logoPath(this.primaryMatch()?.away?.id ?? '')))
              .sourceSize({ width: 96, height: 96 })
              .width(30)
              .height(30)
              .objectFit(ImageFit.Contain)
            Text(this.s.teamLabel(this.primaryMatch()?.away ?? { id: '', name: '' }))
              .fontSize(11)
              .fontColor(this.p().ink)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
        }
        .width('100%')
        .padding({ top: 2, bottom: 2 })

        MatchWeather({ match: this.primaryMatch() })

        if (this.liveDetail() !== undefined) {
          Column({ space: 6 }) {
            if (this.liveDetail()?.retrying === true && (this.liveDetail()?.error ?? '').length > 0) {
              Text(this.liveDetail()?.error ?? '')
                .fontSize(10)
                .fontColor(this.p().muted)
                .width('100%')
            }
            if (this.liveEvents().length > 0) {
              Scroll() {
                Column({ space: 4 }) {
                  ForEach(this.liveEvents(), (ev: McEvent, index: number) => {
                    Row({ space: 6 }) {
                      Text((ev.minute ?? '').length > 0 ? ev.minute ?? '' : '--')
                        .fontSize(10)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(this.p().muted)
                        .width(38)
                      Text(this.eventKindLabel(ev.kind ?? ''))
                        .fontSize(9)
                        .fontColor(this.p().onAccent)
                        .padding({ left: 5, right: 5, top: 1, bottom: 1 })
                        .backgroundColor(this.eventTint(ev.kind ?? ''))
                        .borderRadius(5)
                      Text(this.eventLine(ev))
                        .fontSize(10.5)
                        .fontColor(this.p().ink)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .layoutWeight(1)
                      if ((ev.score_after ?? '').length > 0) {
                        Text(ev.score_after ?? '')
                          .fontSize(10)
                          .fontWeight(FontWeight.Medium)
                          .fontColor(this.p().inkSoft)
                      }
                    }
                    .width('100%')
                    .padding({ top: 4, bottom: 4 })
                    .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.5) })
                  }, (ev: McEvent, index: number) => `${ev.id ?? ''}-${index}`)
                }
                .width('100%')
              }
              .width('100%')
              .constraintSize({ maxHeight: 176 })
              .scrollBar(BarState.Auto)
              .edgeEffect(EdgeEffect.Spring)
            }
          }
          .width('100%')
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor(this.s.surfaceSoft())
          .borderRadius(12)
          .border({ width: 1, color: this.p().line })
        }

        Row({ space: 12 }) {
          Text(t('查看完整赛程 →', 'Open fixtures →'))
            .fontSize(11)
            .fontColor(this.p().accent)
            .onClick(() => {
              this.s.module = 'fixtures';
            })
          Blank()
          Row({ space: 5 }) {
            SymbolGlyph($r('sys.symbol.calendar'))
              .fontSize(12)
              .fontColor([this.p().accent])
            Text(t('导出日历', 'Export .ics'))
              .fontSize(11)
              .fontColor(this.p().accent)
          }
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(10)
          .onClick(() => {
            this.exportIcs();
          })
        }
        .width('100%')
      } else {
        this.blank(t('暂无未开赛的比赛', 'No upcoming matches'))
      }
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  lastCard() {
    Column({ space: 8 }) {
      this.cardHead('standings', t('最近战报', 'Last result'), this.resultText(), this.resultTint())

      if (this.s.homeLastResult() !== undefined) {
        Row({ space: 8 }) {
          Text(this.s.teamLabel(this.s.homeLastResult()?.home ?? { id: '', name: '' }))
            .fontSize(11)
            .fontColor(this.p().inkSoft)
            .layoutWeight(1)
            .textAlign(TextAlign.End)
            .maxLines(1)
          Text(`${this.s.homeLastResult()?.home_score ?? 0} : ${this.s.homeLastResult()?.away_score ?? 0}`)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().ink)
          Text(this.s.teamLabel(this.s.homeLastResult()?.away ?? { id: '', name: '' }))
            .fontSize(11)
            .fontColor(this.p().inkSoft)
            .layoutWeight(1)
            .maxLines(1)
        }
        .width('100%')

        Text(this.lastLine())
          .fontSize(10)
          .fontColor(this.p().muted)
      } else {
        this.blank(t('暂无已结束的比赛', 'No finished matches yet'))
      }
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  standingCard() {
    Column({ space: 6 }) {
      this.cardHead('standings', t('积分摘要', 'Table'), compLabel(this.s.leagueOfHome()), '')

      ForEach(this.tableRows(), (row: McStandingRow) => {
        Row({ space: 8 }) {
          Text(`${row.rank ?? '-'}`)
            .fontSize(11)
            .fontColor((row.team_id ?? '') === this.s.homeId ? this.p().accent : this.p().muted)
            .width(16)
          Text(this.s.displayName(row.team_id ?? ''))
            .fontSize(12)
            .fontWeight((row.team_id ?? '') === this.s.homeId ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.p().ink)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(`${row.pts ?? 0}`)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().ink)
        }
        .width('100%')
        .padding({ top: 3, bottom: 3 })
        .backgroundColor((row.team_id ?? '') === this.s.homeId ? withAlpha(this.p().accent, 0.1) : Color.Transparent)
        .borderRadius(6)
      }, (row: McStandingRow) => `${row.rank ?? ''}-${row.team_id ?? ''}`)

      Text(t('查看完整积分榜 →', 'Open standings →'))
        .fontSize(11)
        .fontColor(this.p().accent)
        .onClick(() => {
          this.s.module = 'standings';
        })
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  leaderList(title: string, rows: McLeader[]) {
    Column({ space: 4 }) {
      Text(title)
        .fontSize(10)
        .fontColor(this.p().muted)
      if (rows.length === 0) {
        Text('-')
          .fontSize(11)
          .fontColor(this.p().muted)
      }
      ForEach(rows, (item: McLeader) => {
        Row({ space: 6 }) {
          Text(`${item.jersey ?? ''}`)
            .fontSize(10)
            .fontColor(this.p().accent)
            .width(18)
          Text(this.s.playerName(item.id ?? '', item.name ?? ''))
            .fontSize(11)
            .fontColor(this.p().ink)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(`${item.value ?? 0}`)
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().accent)
        }
        .width('100%')
      }, (item: McLeader) => `${title}-${item.id ?? ''}`)
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }

  @Builder
  scorersCard() {
    Column({ space: 8 }) {
      this.cardHead('teamdata', t('射手 / 助攻 Top3', 'Goals / assists leaders'), '', '')
      Row({ space: 14 }) {
        this.leaderList(t('进球', 'Goals'), this.leadersOf('goals'))
        Divider().vertical(true).height(56).color(this.s.edgeColor())
        this.leaderList(t('助攻', 'Assists'), this.leadersOf('assists'))
      }
      .width('100%')
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  private photoOf(p: McPlayer): string {
    return this.s.photoUrl(p.photo_id ?? '');
  }

  private pxOf(p: McPlayer): number {
    const x = p.x ?? 50;
    return x < 8 ? 8 : (x > 92 ? 92 : x);
  }

  private pyOf(p: McPlayer): number {
    const y = p.y ?? 50;
    return y < 14 ? 14 : (y > 88 ? 88 : y);
  }

  private starters(): McPlayer[] {
    const squad = this.s.squad(this.s.homeId);
    if (squad === undefined) {
      return [];
    }
    return squad.common_starters ?? [];
  }

  @Builder
  squadCard() {
    Column({ space: 8 }) {
      this.cardHead('squad', t('阵容迷你图', 'Mini squad'), this.s.squad(this.s.homeId)?.common_formation ?? '', '')

      if (this.starters().length === 0) {
        this.blank(t('暂无阵容数据', 'No squad data'))
      } else {
        Stack({ alignContent: Alignment.TopStart }) {
          Column()
            .width('100%')
            .height(176)
            .borderRadius(12)
            .linearGradient({
              angle: 180,
              colors: [[this.p().heroBg, 0.0], [this.p().heroBg, 1.0]],
            })
          Column()
            .width('86%')
            .height(150)
            .border({ width: 1, color: withAlpha(this.p().onAccent, 0.18) })
            .borderRadius(6)
            .position({ x: '7%', y: 13 })
          Column()
            .width('86%')
            .height(1)
            .backgroundColor(withAlpha(this.p().onAccent, 0.16))
            .position({ x: '7%', y: 88 })
          ForEach(this.starters(), (p: McPlayer) => {
            Column({ space: 2 }) {
              Stack({ alignContent: Alignment.BottomEnd }) {
                if (this.photoOf(p).length > 0) {
                  Image(this.photoOf(p))
                    .sourceSize({ width: 96, height: 96 })
                    .width(26)
                    .height(26)
                    .borderRadius(13)
                    .objectFit(ImageFit.Cover)
                    .border({ width: 1.5, color: withAlpha(this.p().onAccent, 0.85) })
                } else {
                  Text(this.s.playerShort(p.id ?? '', p.name ?? '').substring(0, 1))
                    .width(26)
                    .height(26)
                    .fontSize(10)
                    .textAlign(TextAlign.Center)
                    .fontColor(this.p().ink)
                    .backgroundColor(withAlpha(this.p().card, 0.92))
                    .borderRadius(13)
                }
                Text(`${p.jersey ?? ''}`)
                  .fontSize(6)
                  .fontColor(this.p().onAccent)
                  .padding({ left: 2, right: 2 })
                  .backgroundColor(this.p().scrim)
                  .borderRadius(5)
              }
              .width(26)
              .height(26)
            }
            .width(34)
            .alignItems(HorizontalAlign.Center)
            .position({ x: `${this.pxOf(p)}%`, y: `${this.pyOf(p)}%` })
            .markAnchor({ x: '50%', y: '50%' })
          }, (p: McPlayer) => `mini-${p.id ?? ''}`)
        }
        .width('100%')
        .height(176)
        .onClick(() => {
          this.s.module = 'squad';
        })
      }
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  quickItem(key: string) {
    Column({ space: 4 }) {
      SymbolGlyph(moduleIcon(key, true))
        .fontSize(18)
        .fontColor([this.p().accent])

      Text(moduleLabel(key))
        .fontSize(10)
        .fontColor(this.p().inkSoft)
        .maxLines(1)

      if (this.edit) {
        Row({ space: 6 }) {
          Text('↑')
            .fontSize(11)
            .fontColor(this.p().inkSoft)
            .onClick(() => {
              const at = this.s.quickOrderList().indexOf(key);
              this.s.quickMove(at, at - 1);
            })
          Text('↓')
            .fontSize(11)
            .fontColor(this.p().inkSoft)
            .onClick(() => {
              const at = this.s.quickOrderList().indexOf(key);
              this.s.quickMove(at, at + 1);
            })
          Text(t('隐藏', 'Hide'))
            .fontSize(8)
            .fontColor(this.p().muted)
            .onClick(() => {
              this.s.quickToggle(key);
            })
        }
      }
    }
    .layoutWeight(1)
    .padding({ top: 10, bottom: this.edit ? 6 : 10 })
    .borderRadius(12)
    .backgroundColor(withAlpha(this.p().card, 0.5))
    .border({ width: this.edit ? 1 : 0, color: this.p().line })
    .onClick(() => {
      if (this.edit) {
        return;
      }
      this.s.module = key;
    })
  }

  private quickRows(): string[][] {
    const keys = this.s.quickVisible();
    const rows: string[][] = [];
    for (let i = 0; i < keys.length; i += 3) {
      const row: string[] = [];
      for (let j = i; j < i + 3 && j < keys.length; j++) {
        row.push(keys[j]);
      }
      rows.push(row);
    }
    return rows;
  }

  @Builder
  quickCard() {
    Column({ space: 8 }) {
      this.cardHead('home', t('快捷入口', 'Shortcuts'), this.edit ? t('点选可隐藏', 'Tap to hide') : '', '')

      ForEach(this.quickRows(), (row: string[], index: number) => {
        Row({ space: 8 }) {
          ForEach(row, (key: string) => {
            this.quickItem(key)
          }, (key: string) => `q-${key}`)
          if (row.length < 3) {
            Blank().layoutWeight(3 - row.length)
          }
        }
        .width('100%')
      }, (row: string[], index: number) => `qrow-${index}-${row.length}`)

      if (this.edit && this.s.quickHiddenKeys().length > 0) {
        Text(t('已隐藏', 'Hidden'))
          .fontSize(9)
          .fontColor(this.p().muted)
          .width('100%')
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.s.quickHiddenKeys(), (key: string) => {
            Row({ space: 4 }) {
              SymbolGlyph(moduleIcon(key, true))
                .fontSize(11)
                .fontColor([this.p().muted])
              Text(moduleLabel(key))
                .fontSize(9)
                .fontColor(this.p().muted)
            }
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .backgroundColor(this.p().chip)
            .borderRadius(10)
            .margin({ right: 6, bottom: 6 })
            .onClick(() => {
              this.s.quickToggle(key);
            })
          }, (key: string) => `qhid-${key}`)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: this.edit ? 1 : 1, color: this.edit ? withAlpha(this.p().accent, 0.45) : this.s.edgeColor() })
  }

  @Builder
  editBar(key: string) {
    Row({ space: 6 }) {
      Text('☰')
        .fontSize(11)
        .fontColor(this.p().muted)
        .padding({ left: 4, right: 4 })
      Text(t('上下拖动排序', 'Drag to reorder'))
        .fontSize(9)
        .fontColor(this.p().muted)
      Blank().layoutWeight(1)
      Text('↑')
        .fontSize(13)
        .fontColor(this.p().onAccent)
        .textAlign(TextAlign.Center)
        .width(30)
        .height(24)
        .backgroundColor(this.p().scrim)
        .borderRadius(8)
        .onClick(() => {
          this.move(key, -1);
        })
      Text('↓')
        .fontSize(13)
        .fontColor(this.p().onAccent)
        .textAlign(TextAlign.Center)
        .width(30)
        .height(24)
        .backgroundColor(this.p().scrim)
        .borderRadius(8)
        .onClick(() => {
          this.move(key, 1);
        })
      Text(t('移除', 'Remove'))
        .fontSize(10)
        .fontColor(this.p().accent)
        .padding({ left: 8, right: 8, top: 2, bottom: 2 })
        .backgroundColor(this.p().accentSoft)
        .borderRadius(8)
        .onClick(() => {
          this.s.homeCardToggle(key, false);
        })
    }
    .width('100%')
    .gesture(PanGesture({ direction: PanDirection.Vertical })
      .onActionStart(() => {
        this.lastDragStep = 0;
      })
      .onActionUpdate((event: GestureEvent) => {
        const steps = Math.trunc(event.offsetY / 68);
        const delta = steps - this.lastDragStep;
        if (delta !== 0) {
          this.move(key, delta > 0 ? 1 : -1);
          this.lastDragStep = steps;
        }
      })
      .onActionEnd(() => {
        this.lastDragStep = 0;
      }))
  }

  @Builder
  library() {
    Column({ space: 8 }) {
      Row() {
        Text(t('卡片库', 'Card library'))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
        Blank()
          Text(t('恢复默认', 'Reset'))
            .fontSize(11)
            .fontColor(this.p().accent)
            .padding({ left: 10, right: 6, top: 6, bottom: 6 })
            .constraintSize({ minHeight: 32 })
            .onClick(() => {
              this.resetHomeLayout();
            })
      }
      .width('100%')

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(HOME_CARDS, (key: string) => {
          Text(`${this.s.homeCardHas(key) ? '✓ ' : '+ '}${this.cardTitle(key)}`)
            .fontSize(11)
            .fontColor(this.s.homeCardHas(key) ? this.p().muted : this.p().accent)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            .backgroundColor(this.s.homeCardHas(key) ? this.p().chip : this.p().accentSoft)
            .borderRadius(12)
            .margin({ right: 6, bottom: 6 })
            .onClick(() => {
              this.s.homeCardToggle(key, !this.s.homeCardHas(key));
            })
        }, (key: string) => `lib-${key}`)
      }
      .width('100%')
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  followStrip() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text(t('我的关注', 'Following'))
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().ink)
          .layoutWeight(1)
        Text(t('探索', 'Explore'))
          .fontSize(11)
          .fontColor(this.p().accent)
          .padding({ left: 6, right: 6, top: 4, bottom: 4 })
          .accessibilityGroup(true)
          .accessibilityText(t('查看探索关注', 'Open Explore follows'))
          .accessibilityLevel('yes')
          .onClick(() => {
            this.s.exploreTab = 'follow';
            this.s.module = 'explore';
          })
      }
      .width('100%')

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.followPlayers().slice(0, 9), (item: McExplorePlayer) => {
          Row() {
            McChip({
              label: `${t('球员', 'Player')} · ${this.s.playerName(item.id, item.rawName)}`,
              compactMode: true,
              onTap: () => {
                this.openFollowEntity('player', item.id);
              },
            })
          }
          .margin({ right: 6, bottom: 6 })
        }, (item: McExplorePlayer) => `hf-p-${item.id}`)
        ForEach(this.followCoaches().slice(0, Math.max(0, 9 - this.followPlayers().length)), (item: McExploreCoach) => {
          Row() {
            McChip({
              label: `${t('教练', 'Coach')} · ${this.s.coachName(item.id, item.rawName)}`,
              compactMode: true,
              onTap: () => {
                this.openFollowEntity('coach', item.id);
              },
            })
          }
          .margin({ right: 6, bottom: 6 })
        }, (item: McExploreCoach) => `hf-c-${item.id}`)
        ForEach(this.followClubs().slice(0, Math.max(0, 9 - this.followPlayers().length - this.followCoaches().length)), (item: McExploreClub) => {
          Row() {
            McChip({
              label: `${t('俱乐部', 'Club')} · ${item.name}`,
              compactMode: true,
              onTap: () => {
                this.openFollowEntity('club', item.id);
              },
            })
          }
          .margin({ right: 6, bottom: 6 })
        }, (item: McExploreClub) => `hf-cl-${item.id}`)
      }
      .width('100%')
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  build() {
    Refresh({ refreshing: $$this.pulling }) {
    Scroll(this.scroller) {
      Column({ space: 10 }) {
        Row({ space: 8 }) {
          Column() {
            ClubHero()
          }
          .layoutWeight(1)
        }
        .width('100%')

        if (this.s.favPlayers.length > 0 || this.s.favCoaches.length > 0 || this.s.followList().length > 0) {
          this.followStrip()
        }

        DataStatusBar()

        Row() {
          Text(this.edit ? t('编辑主页卡片', 'Editing home cards') : t('定制你的主页', 'Your home'))
            .fontSize(11)
            .fontColor(this.edit ? this.p().accent : this.p().muted)
            .layoutWeight(1)
          if (this.edit) {
            Text(t('恢复默认', 'Reset'))
              .fontSize(10)
              .fontColor(this.p().muted)
              .padding({ left: 8, right: 8, top: 6, bottom: 6 })
              .constraintSize({ minHeight: 32 })
              .onClick(() => {
                this.resetHomeLayout();
              })
          }
          Row({ space: 4 }) {
            SymbolGlyph(this.edit ? $r('sys.symbol.checkmark') : $r('sys.symbol.square_and_pencil'))
              .fontSize(12)
              .fontColor([this.p().accent])
            Text(this.edit ? t('完成', 'Done') : t('编辑', 'Edit'))
              .fontSize(11)
              .fontColor(this.p().accent)
          }
          .padding({ left: 10, right: 12, top: 5, bottom: 5 })
          .constraintSize({ minHeight: 32 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(12)
          .accessibilityGroup(true)
          .accessibilityText(this.edit ? t('完成编辑', 'Done editing') : t('编辑主页', 'Edit home'))
          .accessibilityLevel('yes')
          .onClick(() => {
            this.edit = !this.edit;
          })
        }
        .width('100%')

        ForEach(this.s.homeCardList(), (key: string) => {
          Column({ space: 6 }) {
            if (this.edit) {
              this.editBar(key)
            }
            if (key === 'next') {
              this.nextCard()
            } else if (key === 'last') {
              this.lastCard()
            } else if (key === 'standing') {
              this.standingCard()
            } else if (key === 'scorers') {
              this.scorersCard()
            } else if (key === 'squad') {
              this.squadCard()
            } else {
              this.quickCard()
            }
          }
          .width('100%')
          .padding(this.edit ? 8 : 0)
          .borderRadius(this.tk().cardRadius)
          .border({ width: this.edit ? 1 : 0, color: withAlpha(this.p().accent, 0.45) })
          .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction(() => {
            if (!this.edit) {
              this.edit = true;
              confirmFeedback();
            }
          }))
        }, (key: string) => `home-${key}`)

        if (this.edit) {
          this.library()
        }

        Blank().height(this.edit ? 40 : 12)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12 + this.s.contentTop, bottom: 12 + this.s.contentBottom })
    }
    .scrollBar(scrollBarState(this.s.layout))
    .onDidScroll((xOffset: number, yOffset: number, state: ScrollState) => {
      if (Math.abs(xOffset) + Math.abs(yOffset) > 0.3) {
        this.s.noteScrollStart();
      }
      this.s.homeScroll = this.scroller.currentOffset().yOffset;
    })
    .onScrollStop(() => {
      this.s.noteScrollStop();
    })
    .width('100%')
    .height('100%')
    }
    .onRefreshing(() => {
      this.doRefresh();
    })
    .width('100%')
    .height('100%')
  }
}
