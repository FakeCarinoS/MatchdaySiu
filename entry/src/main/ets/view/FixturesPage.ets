import { McEvent, McMatch, McStreamLink } from '../model/Types';
import { BusinessError, pasteboard } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { addMatchToCalendar, McCalendarEvent } from '../service/Calendar';
import { AppStore, store } from '../model/Store';
import { compLabel, isEn, t, teamName, weekLabel } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { McVisualTokens, visualTokens } from '../common/VisualTokens';
import { isExpanded, isRail, scrollBarState } from '../common/Responsive';
import { McChip } from '../common/McChip';
import { refreshEverything } from '../service/RefreshAll';
import { MatchWeather } from '../common/MatchWeather';
import { DataStatusBar } from '../common/DataStatusBar';
import { FirstHint } from '../common/FirstHint';
import { askExportScope, exportHomeIcs } from '../service/IcsExport';
import { matchShareText, sharePlainText } from '../service/Share';
import { extractHttpUrl, hostOf, streamTitleOf } from '../service/Stream';
import { ClubHero } from '../view/ClubHero';

interface McDateGroup {
  date: string;
  label: string;
  matches: McMatch[];
}

interface McCalCell {
  date: string;
  day: number;
  count: number;
  mine: number;
  outcome: string;
}

interface McFilterStats {
  win: number;
  draw: number;
  loss: number;
  tbd: number;
}

interface McCalRow {
  key: string;
  cells: McCalCell[];
}

const EMPTY_MATCH: McMatch = {
  id: '',
  competition: '',
  home: { id: '', name: '' },
  away: { id: '', name: '' },
};

interface McMonthGroup {
  month: string;
  title: string;
  total: number;
  mineTotal: number;
  rows: McCalRow[];
}

const WEEK_ORDER: number[] = [1, 2, 3, 4, 5, 6, 7];
const MONTH_EN: string[] = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

function monthKeyOf(m: McMatch): string {
  const direct = m.month_cst ?? '';
  if (direct.length >= 7) {
    return direct.substring(0, 7);
  }
  const date = m.date_cst ?? '';
  return date.length >= 7 ? date.substring(0, 7) : '';
}

function monthTitleOf(key: string): string {
  const parts = key.split('-');
  if (parts.length < 2) {
    return key;
  }
  const year = parts[0];
  const month = Number.parseInt(parts[1], 10);
  if (Number.isNaN(month) || month < 1 || month > 12) {
    return key;
  }
  if (isEn()) {
    return `${MONTH_EN[month - 1]} ${year}`;
  }
  return `${year}年${month}月`;
}

function weekdayOffset(year: number, month: number, day: number): number {
  const dt = new Date(year, month - 1, day);
  return (dt.getDay() + 6) % 7;
}

class McDateGroupSource implements IDataSource {
  private groups: McDateGroup[] = [];
  private listeners: DataChangeListener[] = [];

  totalCount(): number {
    return this.groups.length;
  }

  getData(index: number): McDateGroup {
    return this.groups[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const index = this.listeners.indexOf(listener);
    if (index >= 0) {
      this.listeners.splice(index, 1);
    }
  }

  setGroups(next: McDateGroup[]): void {
    this.groups = next;
    for (let i = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataReloaded();
    }
  }
}

@ComponentV2
export struct FixturesPage {
  @Local s: AppStore = store();
  @Local comp: string = 'all';
  @Local status: string = 'all';
  @Local focus: string = 'all';
  @Local monthPicked: string = '';
  @Local confirmedOnly: boolean = false;
  @Local shown: number = 24;
  @Local viewMode: string = 'list';
  @Local pickedDate: string = '';
  @Local detailOpen: boolean = false;
  @Local detailMatch: McMatch | undefined = undefined;
  @Local streamEditOpen: boolean = false;
  @Local streamDraft: string = '';
  @Local streamError: string = '';
  @Local query: string = '';
  @Local searchDraft: string = '';
  private searchTimer: number = -1;
  @Local pulling: boolean = false;
  @Local cdText: string = '';
  @Local filterOpen: boolean = false;
  private stuckTimer: number = -1;
  @Local stuck: boolean = false;
  @Local swipeKey: string = '';
  @Local swipeX: number = 0;
  private cdTimer: number = -1;

  private filterKey: string = '';
  private filterCache: McMatch[] = [];
  private groupKey: string = '';
  private groupCache: McDateGroup[] = [];
  private groupSource: McDateGroupSource = new McDateGroupSource();
  private groupSourceKey: string = '';
  private monthKey: string = '';
  private monthCache: McMonthGroup[] = [];
  private scroller: Scroller = new Scroller();

  private syncGroupSource(): void {
    const next = this.groups();
    const key = `${this.filterKey}|${this.shown}|${this.s.monthsVersion}|${this.s.liveAt}|${this.s.homeId}`;
    if (key !== this.groupSourceKey) {
      this.groupSourceKey = key;
      this.groupSource.setGroups(next);
    }
  }

  @Monitor('query', 'comp', 'status', 'viewMode', 'pickedDate', 'focus', 'monthPicked', 'confirmedOnly', 'shown',
    's.monthsVersion', 's.liveAt', 's.homeId')
  onFilterChanged(): void {
    this.syncGroupSource();
    this.scroller.scrollEdge(Edge.Top);
    setTimeout(() => {
      this.scroller.scrollEdge(Edge.Top);
    }, 120);
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private detailEvents(): McEvent[] {
    const m = this.detailMatch;
    if (m === undefined) {
      return [];
    }
    return this.s.timelineOf(m);
  }

  private hasMoreMonths(): boolean {
    return this.s.months().length > this.s.monthsLoaded();
  }

  private isScored(m: McMatch): boolean {    return this.s.matchIsLive(m) || this.s.matchIsFinal(m);
  }

  private stateLabel(m: McMatch): string {
    if (this.s.matchIsLive(m)) {
      return t('进行中', 'LIVE');
    }
    if (this.s.matchIsFinal(m)) {
      return t('已结束', 'FT');
    }
    return (m.time_confirmed ?? false) ? t('已确认', 'Confirmed') : t('待定', 'TBD');
  }

  private filterSignature(): string {
    return `${this.comp}|${this.status}|${this.focus}|${this.monthPicked}|${this.confirmedOnly}|${this.pickedDate}|${this.query}|${this.s.homeId}|${this.s.matches().length}|${this.s.liveAt}|${this.s.monthsVersion}`;
  }

  private hasActiveFilters(): boolean {
    return this.comp !== 'all' || this.status !== 'all' || this.focus !== 'all' ||
      this.monthPicked.length > 0 || this.confirmedOnly || this.pickedDate.length > 0 || this.query.length > 0;
  }

  private resetFilters(): void {
    this.comp = 'all';
    this.status = 'all';
    this.focus = 'all';
    this.monthPicked = '';
    this.confirmedOnly = false;
    this.pickedDate = '';
    if (this.searchTimer !== -1) {
      clearTimeout(this.searchTimer);
      this.searchTimer = -1;
    }
    this.query = '';
    this.searchDraft = '';
  }

  private focusHit(m: McMatch): boolean {
    if (this.focus === 'home') {
      const h = m.home?.id ?? '';
      const a = m.away?.id ?? '';
      return h === this.s.homeId || a === this.s.homeId;
    }
    if (this.focus === 'big6') {
      return m.is_big6_derby ?? false;
    }
    if (this.focus === 'follow') {
      const h = m.home?.id ?? '';
      const a = m.away?.id ?? '';
      return this.s.followIds.indexOf(h) >= 0 || this.s.followIds.indexOf(a) >= 0;
    }
    return true;
  }

  private outcomeOf(m: McMatch): string {
    if (!this.s.matchIsFinal(m)) {
      return '';
    }
    const h = m.home?.id ?? '';
    const a = m.away?.id ?? '';
    let mine = -1;
    let theirs = -1;
    if (h === this.s.homeId) {
      mine = m.home_score ?? -1;
      theirs = m.away_score ?? -1;
    } else if (a === this.s.homeId) {
      mine = m.away_score ?? -1;
      theirs = m.home_score ?? -1;
    } else {
      return '';
    }
    if (mine < 0 || theirs < 0) {
      return '';
    }
    if (mine > theirs) {
      return 'win';
    }
    return mine === theirs ? 'draw' : 'loss';
  }

  private outcomeColor(kind: string): string {
    if (kind === 'win') {
      return this.p().success;
    }
    if (kind === 'draw') {
      return this.p().muted;
    }
    if (kind === 'loss') {
      return this.p().danger;
    }
    return '';
  }

  private statsKey: string = '';
  private statsCache: McFilterStats = { win: 0, draw: 0, loss: 0, tbd: 0 };

  private stats(): McFilterStats {
    const key = this.filterSignature();
    if (key === this.statsKey) {
      return this.statsCache;
    }
    const list = this.filtered();
    let win = 0;
    let draw = 0;
    let loss = 0;
    let tbd = 0;
    for (let i = 0; i < list.length; i++) {
      const m = list[i];
      const outcome = this.outcomeOf(m);
      if (outcome === 'win') {
        win++;
      } else if (outcome === 'draw') {
        draw++;
      } else if (outcome === 'loss') {
        loss++;
      }
      if (!this.s.matchIsFinal(m) && !(m.time_confirmed ?? false)) {
        tbd++;
      }
    }
    this.statsCache = { win: win, draw: draw, loss: loss, tbd: tbd };
    this.statsKey = key;
    return this.statsCache;
  }

  private outcomeCount(kind: string): number {
    const s = this.stats();
    if (kind === 'win') {
      return s.win;
    }
    return kind === 'draw' ? s.draw : s.loss;
  }

  private tbdCount(): number {
    return this.stats().tbd;
  }

  private matchQuery(m: McMatch, q: string): boolean {
    const home = `${m.home?.name ?? ''} ${m.home?.name_en ?? ''}`.toLowerCase();
    const away = `${m.away?.name ?? ''} ${m.away?.name_en ?? ''}`.toLowerCase();
    return home.indexOf(q) >= 0 || away.indexOf(q) >= 0;
  }

  private filtered(): McMatch[] {
    const key = this.filterSignature();
    if (key === this.filterKey) {
      return this.filterCache;
    }
    const all = this.s.matches();
    const q = this.query.trim().toLowerCase();
    const list: McMatch[] = [];
    for (let i = 0; i < all.length; i++) {
      const m = all[i];
      if (q.length > 0 && !this.matchQuery(m, q)) {
        continue;
      }
      if (this.pickedDate.length > 0 && (m.date_cst ?? '') !== this.pickedDate) {
        continue;
      }
      if (this.monthPicked.length > 0 && monthKeyOf(m) !== this.monthPicked) {
        continue;
      }
      if (this.confirmedOnly && !(m.time_confirmed ?? false)) {
        continue;
      }
      if (!this.focusHit(m)) {
        continue;
      }
      if (this.comp !== 'all' && (m.competition ?? '') !== this.comp) {
        continue;
      }
      if (this.status === 'upcoming' && this.s.matchIsFinal(m)) {
        continue;
      }
      if (this.status === 'past' && !this.s.matchIsFinal(m)) {
        continue;
      }
      if (this.status === 'home') {
        const home = m.home?.id ?? '';
        const away = m.away?.id ?? '';
        if (home !== this.s.homeId && away !== this.s.homeId) {
          continue;
        }
      }
      list.push(m);
    }
    this.filterKey = key;
    this.filterCache = list;
    return list;
  }

  private groups(): McDateGroup[] {
    const all = this.filtered();
    const key = `${this.filterKey}|${this.shown}`;
    if (key === this.groupKey) {
      return this.groupCache;
    }
    const list = all.slice(0, this.shown);
    const result: McDateGroup[] = [];
    let current: McDateGroup | undefined = undefined;
    for (let i = 0; i < list.length; i++) {
      const m = list[i];
      const date = m.date_cst ?? '';
      if (current === undefined || current.date !== date) {
        current = {
          date: date,
          label: `${date} · ${weekLabel(m.weekday_cst ?? 1)}`,
          matches: [],
        };
        result.push(current);
      }
      current.matches.push(m);
    }
    this.groupKey = key;
    this.groupCache = result;
    return result;
  }

  private months(): McMonthGroup[] {
    const list = this.filtered();
    const key = `${this.filterKey}|cal`;
    if (key === this.monthKey) {
      return this.monthCache;
    }
    const byDate: Map<string, McMatch[]> = new Map<string, McMatch[]>();
    const keys: string[] = [];
    for (let i = 0; i < list.length; i++) {
      const m = list[i];
      const mk = monthKeyOf(m);
      if (mk.length === 0) {
        continue;
      }
      if (keys.indexOf(mk) < 0) {
        keys.push(mk);
      }
      const date = m.date_cst ?? '';
      const bucket = byDate.get(date);
      if (bucket === undefined) {
        byDate.set(date, [m]);
      } else {
        bucket.push(m);
      }
    }
    keys.sort((a: string, b: string): number => a.localeCompare(b));
    const result: McMonthGroup[] = [];
    for (let k = 0; k < keys.length; k++) {
      const month = keys[k];
      const parts = month.split('-');
      if (parts.length < 2) {
        continue;
      }
      const year = Number.parseInt(parts[0], 10);
      const monthNum = Number.parseInt(parts[1], 10);
      if (Number.isNaN(year) || Number.isNaN(monthNum)) {
        continue;
      }
      const daysInMonth = new Date(year, monthNum, 0).getDate();
      const cells: McCalCell[] = [];
      const blanks = weekdayOffset(year, monthNum, 1);
      for (let b = 0; b < blanks; b++) {
        cells.push({ date: '', day: 0, count: 0, mine: 0, outcome: '' });
      }
      let total = 0;
      let mineTotal = 0;
      for (let d = 1; d <= daysInMonth; d++) {
        const dayStr = d < 10 ? `0${d}` : `${d}`;
        const date = `${month}-${dayStr}`;
        const bucket = byDate.get(date);
        const count = bucket === undefined ? 0 : bucket.length;
        let mine = 0;
        if (bucket !== undefined) {
          for (let j = 0; j < bucket.length; j++) {
            const home = bucket[j].home?.id ?? '';
            const away = bucket[j].away?.id ?? '';
            if (home === this.s.homeId || away === this.s.homeId) {
              mine += 1;
            }
          }
        }
        let outcome = '';
        if (bucket !== undefined) {
          for (let j = 0; j < bucket.length; j++) {
            const o = this.outcomeOf(bucket[j]);
            if (o.length > 0) {
              outcome = o;
              break;
            }
          }
        }
        total += count;
        mineTotal += mine;
        cells.push({ date: date, day: d, count: count, mine: mine, outcome: outcome });
      }
      while (cells.length % 7 !== 0) {
        cells.push({ date: '', day: 0, count: 0, mine: 0, outcome: '' });
      }
      const rows: McCalRow[] = [];
      for (let r = 0; r < cells.length; r += 7) {
        rows.push({ key: `${month}-r${r}`, cells: cells.slice(r, r + 7) });
      }
      result.push({ month: month, title: monthTitleOf(month), total: total, mineTotal: mineTotal, rows: rows });
    }
    this.monthKey = key;
    this.monthCache = result;
    return result;
  }

  private kindLabel(e: McEvent): string {
    const kind = e.kind ?? '';
    if (kind === 'goal') {
      return t('进球', 'Goal');
    }
    if (kind === 'own_goal') {
      return t('乌龙球', 'Own goal');
    }
    if (kind === 'header_goal') {
      return t('头球破门', 'Header');
    }
    if (kind === 'penalty_goal') {
      return t('点球破门', 'Penalty goal');
    }
    if (kind === 'volley_goal') {
      return t('凌空抽射', 'Volley');
    }
    if (kind === 'free_kick_goal') {
      return t('任意球破门', 'Free kick');
    }
    if (kind === 'yellow_card') {
      return t('黄牌', 'Yellow card');
    }
    if (kind === 'red_card') {
      return t('红牌', 'Red card');
    }
    if (kind === 'penalty_saved') {
      return t('点球被扑', 'Penalty saved');
    }
    if (kind === 'penalty_missed') {
      return t('点球射失', 'Penalty missed');
    }
    if (kind === 'penalty_woodwork') {
      return t('点球中框', 'Penalty off woodwork');
    }
    return (e.raw_type ?? '').length > 0 ? (e.raw_type ?? '') : kind;
  }

  private kindColor(e: McEvent): string {
    const kind = e.kind ?? '';
    if (kind === 'yellow_card') {
      return this.p().warning;
    }
    if (kind === 'red_card') {
      return this.p().danger;
    }
    if (kind.indexOf('goal') >= 0) {
      return this.p().accent;
    }
    return this.p().muted;
  }

  private matchKey(m: McMatch): string {
    const id = m.id ?? '';
    if (id.length > 0) {
      return `m-${id}`;
    }
    const ev = m.event_id ?? '';
    if (ev.length > 0) {
      return `e-${ev}`;
    }
    return `${m.date_cst ?? ''}-${m.time_cst ?? ''}-${m.home?.id ?? ''}-${m.away?.id ?? ''}`;
  }

  private favId(m: McMatch): string {
    const id = m.id ?? '';
    if (id.length > 0) {
      return id;
    }
    const ev = m.event_id ?? '';
    return ev.length > 0 ? ev : this.matchKey(m);
  }

  private isFav(m: McMatch): boolean {
    return this.s.favMatchIds().indexOf(this.favId(m)) >= 0;
  }

  private rowShift(m: McMatch): number {
    if (this.swipeKey !== this.matchKey(m)) {
      return 0;
    }
    return this.swipeX > 0 ? this.swipeX : 54;
  }

  private openPending(): void {
    const id = this.s.pendingMatchId;
    if (id.length === 0) {
      return;
    }
    this.s.pendingMatchId = '';
    const found = this.s.matchById(id);
    if (found !== undefined) {
      this.detailMatch = found;
      this.detailOpen = true;
    }
  }

  private startRefresh(): void {
    refreshEverything().then(() => {
      this.pulling = false;
    }).catch(() => {
      this.pulling = false;
    });
  }

  private openDetail(m: McMatch): void {
    this.detailMatch = m;
    this.streamEditOpen = false;
    this.streamDraft = '';
    this.streamError = '';
    this.detailOpen = true;
    this.s.ensureTimelines();
  }

  private streamOfMatch(m: McMatch): McStreamLink | undefined {
    return this.s.streamOf(m.id ?? '');
  }

  private streamOfCurrent(): McStreamLink | undefined {
    const m = this.detailMatch;
    return m === undefined ? undefined : this.streamOfMatch(m);
  }

  private openCurrentStreamEditor(): void {
    const m = this.detailMatch;
    if (m !== undefined) {
      this.openStreamEditor(m);
    }
  }

  private watchCurrentStream(): void {
    const m = this.detailMatch;
    if (m !== undefined) {
      this.watchStream(m);
    }
  }

  private saveCurrentStream(play: boolean): void {
    const m = this.detailMatch;
    if (m !== undefined) {
      this.saveStream(m, play);
    }
  }

  private removeCurrentStream(): void {
    const m = this.detailMatch;
    if (m !== undefined) {
      this.removeStreamLink(m);
    }
  }

  private openStreamEditor(m: McMatch): void {
    const existing = this.streamOfMatch(m);
    this.streamDraft = existing !== undefined ? existing.url : '';
    this.streamError = '';
    this.streamEditOpen = true;
  }

  private closeSheetsForStream(): void {
    this.streamEditOpen = false;
    this.detailOpen = false;
    this.s.fixturesSheetOpen = false;
  }

  private watchStream(m: McMatch): void {
    const link = this.streamOfMatch(m);
    if (link !== undefined) {
      this.closeSheetsForStream();
      this.s.playStream(link.url, link.title);
    }
  }

  private saveStream(m: McMatch, play: boolean): void {
    const mid = m.id ?? '';
    if (mid.length === 0) {
      return;
    }
    const clean = extractHttpUrl(this.streamDraft.trim());
    if (clean.length === 0) {
      this.streamError = t('请输入 http(s) 开头的直播链接', 'Enter a live-stream link starting with http(s)');
      return;
    }
    const existing = this.streamOfMatch(m);
    const host = hostOf(clean);
    const fallbackTitle = host.length > 0 ? host : clean;
    let title = existing !== undefined && existing.title.length > 0 ? existing.title : fallbackTitle;
    if (existing === undefined) {
      title = streamTitleOf(clean);
    }
    this.s.setStream(mid, clean, title);
    this.streamError = '';
    this.streamEditOpen = false;
    if (play) {
      this.detailOpen = false;
      this.s.playStream(clean, title);
    }
  }

  private removeStreamLink(m: McMatch): void {
    this.s.removeStream(m.id ?? '');
    this.streamEditOpen = false;
    this.streamDraft = '';
    this.streamError = '';
  }

  private rail(): boolean {
    return isRail(this.s.layout);
  }

  private expanded(): boolean {
    return isExpanded(this.s.layout);
  }

  private colWidth(): string {
    return this.expanded() ? '49%' : '100%';
  }

  private detailSheetOptions(): SheetOptions {
    const options: SheetOptions = {
      height: SheetSize.MEDIUM,
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      dragBar: true,
      showClose: true,
      backgroundColor: this.p().card,
      preferType: SheetType.BOTTOM,
    };
    if (this.rail()) {
      options.width = 640;
    }
    return options;
  }

  @Builder
  calCell(cell: McCalCell) {
    Column({ space: 2 }) {
      if (cell.day > 0) {
        Text(`${cell.day}`)
          .fontSize(12)
          .fontWeight(cell.count > 0 ? FontWeight.Medium : FontWeight.Normal)
          .fontColor(cell.count > 0 ? this.p().ink : this.p().muted);
        if (cell.count > 0) {
          Row({ space: 2 }) {
            if (cell.outcome.length > 0) {
              Circle()
                .width(5)
                .height(5)
                .fill(this.outcomeColor(cell.outcome));
            } else if (cell.mine > 0) {
              Circle()
                .width(4)
                .height(4)
                .fill(this.p().accent);
            }
            Text(`${cell.count}`)
              .fontSize(8)
              .fontColor(this.p().inkSoft);
          }
          .padding({ left: 3, right: 3, top: 1, bottom: 1 })
          .backgroundColor(cell.mine > 0 ? this.p().accentSoft : this.p().chip)
          .borderRadius(6);
        } else {
          Blank().height(11);
        }
      }
    }
    .layoutWeight(1)
    .height(46)
    .justifyContent(FlexAlign.Center)
    .borderRadius(8)
    .backgroundColor(cell.date === this.pickedDate && cell.day > 0
      ? this.p().accentSoft
      : Color.Transparent)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.9 })
    .animation({ duration: 160, curve: Curve.EaseOut })
    .onClick(() => {
      if (cell.day > 0) {
        this.pickedDate = cell.date;
        this.viewMode = 'list';
      }
    });
  }

  @Builder
  matchRow(m: McMatch) {
    Stack({ alignContent: Alignment.End }) {
      if (this.swipeKey === this.matchKey(m)) {
        Column({ space: 2 }) {
        SymbolGlyph(this.isFav(m) ? $r('sys.symbol.star_fill') : $r('sys.symbol.star'))
          .fontSize(18)
          .fontColor([this.isFav(m) ? this.p().warning : this.p().inkSoft])
        Text(this.isFav(m) ? t('已收藏', 'Saved') : t('收藏', 'Save'))
          .fontSize(8)
          .fontColor(this.p().muted)
      }
      .width(54)
      .height(61)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(this.isFav(m) ? withAlpha(this.p().warning, 0.18) : withAlpha(this.p().card, 0.96))
      .backgroundBlurStyle(this.s.cardBlur())
      .borderRadius(12)
      .border({ width: 1, color: this.isFav(m) ? withAlpha(this.p().warning, 0.45) : this.s.edgeColor() })
        .onClick(() => {
          this.s.favMatchToggle(this.favId(m));
          this.swipeKey = '';
          this.getUIContext().getPromptAction().showToast({
            message: this.isFav(m) ? t('已收藏', 'Saved') : t('已取消收藏', 'Removed'),
          });
        })
      }

      Column() {
        Row({ space: 8 }) {
          Column({ space: 2 }) {
            Text(m.time_cst ?? '--:--')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().ink);
            Text(this.stateLabel(m))
              .fontSize(10)
              .fontColor(this.s.matchIsLive(m) ? this.p().accent : this.p().muted);
            Text(compLabel(m.competition ?? ''))
              .fontSize(10)
              .fontColor(this.p().muted);
          }
          .width(52)
          .alignItems(HorizontalAlign.Start)

          Row({ space: 6 }) {
            Image($rawfile(this.s.logoPath(m.home?.id ?? ''))).width(22).height(22).objectFit(ImageFit.Contain)
            .sourceSize({ width: 96, height: 96 })
            Text(teamName(m.home))
              .fontSize(13)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .textAlign(TextAlign.End)
              .layoutWeight(1)
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.End)

          Text(this.isScored(m) ? (m.score_text ?? '-') : 'VS')
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.isScored(m) ? this.p().ink : this.p().accent)
            .width(44)
            .textAlign(TextAlign.Center)

          Row({ space: 6 }) {
            Text(teamName(m.away))
              .fontSize(13)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            Image($rawfile(this.s.logoPath(m.away?.id ?? ''))).width(22).height(22).objectFit(ImageFit.Contain)
            .sourceSize({ width: 96, height: 96 })
          }
          .layoutWeight(1)

          if (this.isFav(m)) {
            SymbolGlyph($r('sys.symbol.star_fill'))
              .fontSize(12)
              .fontColor([this.p().warning])
          }
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 10, bottom: 10 })
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.rowEffect())
        .borderRadius(12)
        .border({
          width: { left: this.outcomeOf(m).length > 0 ? 3 : 1, right: 1, top: 1, bottom: 1 },
          color: {
            left: this.outcomeOf(m).length > 0 ? this.outcomeColor(this.outcomeOf(m)) : this.s.edgeColor(),
            right: this.s.edgeColor(),
            top: this.s.edgeColor(),
            bottom: this.s.edgeColor(),
          },
        })
      }
      .width('100%')
      .translate({ x: -this.rowShift(m) })
      .animation({ duration: 160 })
      .gesture(
        PanGesture({ direction: PanDirection.Horizontal, distance: 6 })
          .onActionUpdate((event: GestureEvent) => {
            const key = this.matchKey(m);
            if (event.offsetX < -4) {
              this.swipeKey = key;
              this.swipeX = Math.min(54, -event.offsetX);
            } else if (event.offsetX > 4 && this.swipeKey === key) {
              this.swipeX = Math.max(0, 54 - event.offsetX);
            }
          })
          .onActionEnd(() => {
            const key = this.matchKey(m);
            const keep = this.swipeX >= 26;
            this.swipeX = 0;
            this.swipeKey = keep ? key : '';
          })
      )
      .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
      .hoverEffect(HoverEffect.Auto)
      .bindContextMenu(this.matchMenu(m), ResponseType.LongPress)
      .onClick(() => {
        if (this.swipeKey === this.matchKey(m)) {
          this.swipeKey = '';
          this.swipeX = 0;
          return;
        }
        this.openDetail(m);
      })
    }
    .width('100%')
    .clip(true)
  }

  @Builder
  matchMenu(m: McMatch) {
    Menu() {
      MenuItem({
        content: this.isFav(m) ? t('取消收藏', 'Remove from saved') : t('收藏本场', 'Save this match'),
      })
        .onClick(() => {
          this.s.favMatchToggle(this.favId(m));
        })
      MenuItem({ content: t('查看详情', 'Details') })
        .onClick(() => {
          this.openDetail(m);
        })
      MenuItem({ content: t('设为我的主队', 'Set as my club') })
        .onClick(() => {
          const id = m.home?.id ?? '';
          if (id.length > 0) {
            this.s.setHome(id);
          }
        })
      MenuItem({ content: t('复制对阵', 'Copy fixture') })
        .onClick(() => {
          const line = `${teamName(m.home)} ${m.score_text ?? 'VS'} ${teamName(m.away)} · ${m.date_cst ?? ''} ${m.time_cst ?? ''}`;
          const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, line);
          pasteboard.getSystemPasteboard().setData(data).then(() => {
            this.getUIContext().getPromptAction().showToast({ message: t('已复制', 'Copied') });
          });
        })
    }
  }

  @Builder
  monthCard(group: McMonthGroup) {
    Column({ space: 6 }) {
      Row() {
        Text(group.title)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink);
        Blank();
        Text(group.mineTotal > 0
          ? t(`${group.total} 场 · 主队 ${group.mineTotal} 场`, `${group.total} games · ${group.mineTotal} for you`)
          : t(`${group.total} 场`, `${group.total} games`))
          .fontSize(10)
          .fontColor(this.p().muted);
      }
      .width('100%')

      Row() {
        ForEach(WEEK_ORDER, (w: number) => {
          Text(weekLabel(w))
            .fontSize(10)
            .fontColor(this.p().muted)
            .layoutWeight(1)
            .textAlign(TextAlign.Center);
        }, (w: number) => `${w}`)
      }
      .width('100%')

      ForEach(group.rows, (row: McCalRow) => {
        Row() {
          ForEach(row.cells, (cell: McCalCell) => {
            this.calCell(cell)
          }, (cell: McCalCell, index: number) => `${row.key}-${index}`)
        }
        .width('100%')
      }, (row: McCalRow) => row.key)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(14)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  private shareDetail(): void {
    const m = this.detailMatch;
    if (m === undefined) {
      return;
    }
    sharePlainText(this.s, matchShareText(this.s, m)).catch(() => {
      this.getUIContext().getPromptAction().showToast({ message: t('分享不可用', 'Share unavailable') });
    });
  }

  @Builder
  detailSheet() {
    Scroll() {
      Column({ space: 12 }) {
        if (this.detailMatch !== undefined) {
          Row({ space: 8 }) {
            Column({ space: 4 }) {
              Text(compLabel(this.detailMatch.competition ?? ''))
                .fontSize(11)
                .fontColor(this.p().accent)
              Text(`${this.detailMatch.date_cst ?? ''} ${this.detailMatch.time_cst ?? ''}`)
                .fontSize(11)
                .fontColor(this.p().muted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            Text(t('分享', 'Share'))
              .fontSize(11)
              .fontColor(this.p().accent)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .backgroundColor(this.p().accentSoft)
              .borderRadius(10)
              .onClick(() => {
                this.shareDetail();
              })
          }
          .width('100%')

          Row({ space: 8 }) {
            Column({ space: 6 }) {
              Image($rawfile(this.s.logoPath(this.detailMatch.home?.id ?? '')))
              .sourceSize({ width: 96, height: 96 })
                .width(44)
                .height(44)
                .objectFit(ImageFit.Contain)
              Text(teamName(this.detailMatch.home))
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.p().ink)
                .textAlign(TextAlign.Center)
                .maxLines(2)
            }
            .layoutWeight(1)

            Column({ space: 4 }) {
              Text((this.detailMatch.is_past ?? false) ? (this.detailMatch.score_text ?? '-') : 'VS')
                .fontSize(26)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.p().ink)
              Text(this.s.matchIsLive(this.detailMatch)
                ? t('进行中', 'Live')
                : this.s.matchIsFinal(this.detailMatch)
                  ? t('已结束', 'Full time')
                  : (this.detailMatch.time_confirmed ?? false) ? t('已确认', 'Confirmed') : t('时间待定', 'Time TBD'))
                .fontSize(10)
                .fontColor(this.p().muted)
            }
            .width(96)

            Column({ space: 6 }) {
              Image($rawfile(this.s.logoPath(this.detailMatch.away?.id ?? '')))
              .sourceSize({ width: 96, height: 96 })
                .width(44)
                .height(44)
                .objectFit(ImageFit.Contain)
              Text(teamName(this.detailMatch.away))
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.p().ink)
                .textAlign(TextAlign.Center)
                .maxLines(2)
            }
            .layoutWeight(1)
          }
          .width('100%')
          .padding(12)
          .backgroundColor(this.s.surfaceSoft())
          .backgroundEffect(this.s.cardEffect())
          .backgroundBlurStyle(this.s.cardBlur())
          .borderRadius(14)

          Row({ space: 6 }) {
            Text(t('场地', 'Venue'))
              .fontSize(11)
              .fontColor(this.p().muted);
            Text((this.detailMatch.venue ?? '').length > 0 ? this.s.stadiumName(this.detailMatch.venue ?? '') : t('待定', 'TBD'))
              .fontSize(11)
              .fontColor(this.p().inkSoft)
              .layoutWeight(1)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis });
            Text(t('我的主队', 'My club'))
              .fontSize(9)
              .fontColor(this.p().accent)
              .visibility((this.detailMatch.home?.id === this.s.homeId || this.detailMatch.away?.id === this.s.homeId)
                ? Visibility.Visible
                : Visibility.Hidden);
          }
          .width('100%')
          .padding({ left: 4, right: 4 })

          MatchWeather({ match: this.detailMatch })

          if (this.streamOfCurrent() !== undefined && !this.streamEditOpen) {
            Row({ space: 8 }) {
              Row({ space: 6 }) {
                Text('▶')
                  .fontSize(12)
                  .fontColor(this.p().onAccent)
                Text(t('观看直播', 'Watch live'))
                  .fontSize(13)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.p().onAccent)
              }
              .layoutWeight(1)
              .height(42)
              .justifyContent(FlexAlign.Center)
              .alignItems(VerticalAlign.Center)
              .backgroundColor(this.p().accent)
              .borderRadius(12)
              .onClick(() => {
                this.watchCurrentStream();
              })
              Text(t('编辑', 'Edit'))
                .fontSize(11)
                .fontColor(this.p().accent)
                .padding({ left: 14, right: 14, top: 11, bottom: 11 })
                .backgroundColor(this.p().accentSoft)
                .borderRadius(12)
                .onClick(() => {
                  this.openCurrentStreamEditor();
                })
            }
            .width('100%')
          } else if (!this.streamEditOpen) {
            Row({ space: 6 }) {
              Text('📺')
                .fontSize(13)
              Text(t('导入直播链接 · 粘贴观看地址', 'Import live stream link · paste a URL'))
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.p().accent)
            }
            .width('100%')
            .height(42)
            .justifyContent(FlexAlign.Center)
            .alignItems(VerticalAlign.Center)
            .backgroundColor(this.p().accentSoft)
            .borderRadius(12)
            .border({ width: 1, color: this.p().accent })
            .onClick(() => {
              this.openCurrentStreamEditor();
            })
          }

          if (this.streamEditOpen) {
            Column({ space: 8 }) {
              Text(t('直播链接', 'Live stream link'))
                .fontSize(14)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.p().ink)
                .width('100%')
              Text(`${teamName(this.detailMatch.home)} vs ${teamName(this.detailMatch.away)}`)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.p().inkSoft)
                .width('100%')
              TextInput({ text: this.streamDraft, placeholder: t('粘贴直播页链接（http/https）', 'Paste a stream page link (http/https)') })
                .height(44)
                .fontSize(12)
                .maxLength(2000)
                .backgroundColor(this.p().cardSoft)
                .onChange((value: string) => {
                  this.streamDraft = value;
                  this.streamError = '';
                })
              if (this.streamError.length > 0) {
                Text(this.streamError)
                  .fontSize(10)
                  .fontColor(this.p().danger)
                  .width('100%')
              }
              Text(t('支持在网页内可播放的公开直播页；需要登录或专用客户端的平台若无法内嵌，可点“浏览器”外跳观看。',
                'Works for public live pages that play in a browser; if a platform needs an app/login and fails to embed, use the Browser fallback.'))
                .fontSize(10)
                .fontColor(this.p().muted)
                .width('100%')
              Row({ space: 8 }) {
                if (this.streamOfCurrent() !== undefined) {
                  Text(t('移除这个直播链接', 'Remove this stream link'))
                    .fontSize(11)
                    .fontColor(this.p().danger)
                    .onClick(() => {
                      this.removeCurrentStream();
                    })
                }
                Blank()
                Text(t('取消', 'Cancel'))
                  .fontSize(12)
                  .fontColor(this.p().muted)
                  .padding({ left: 8, right: 8, top: 7, bottom: 7 })
                  .onClick(() => {
                    this.streamEditOpen = false;
                    this.streamError = '';
                  })
                if (this.streamOfCurrent() !== undefined) {
                  Text(t('观看', 'Watch'))
                    .fontSize(12)
                    .fontColor(this.p().accent)
                    .padding({ left: 12, right: 12, top: 7, bottom: 7 })
                    .backgroundColor(this.p().accentSoft)
                    .borderRadius(12)
                    .onClick(() => {
                      this.saveCurrentStream(true);
                    })
                }
                Text(t('保存', 'Save'))
                  .fontSize(12)
                  .fontColor(this.p().onAccent)
                  .padding({ left: 14, right: 14, top: 7, bottom: 7 })
                  .backgroundColor(this.p().accent)
                  .borderRadius(12)
                  .onClick(() => {
                    this.saveCurrentStream(false);
                  })
              }
              .width('100%')
            }
            .width('100%')
            .padding(12)
            .backgroundColor(this.s.surface())
            .borderRadius(14)
            .border({ width: 1, color: this.s.edgeColor() })
          }

          Text(t('比赛事件', 'Match events'))
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().inkSoft)
            .width('100%')
            .padding({ left: 4 })

          if (this.detailEvents().length === 0) {
            Column({ space: 6 }) {
              Text(t('暂无事件数据', 'No event data'))
                .fontSize(12)
                .fontColor(this.p().muted);
              Text(t('赛前或数据源未提供关键时刻', 'Not started yet or unavailable from the source'))
                .fontSize(10)
                .fontColor(this.p().muted);
            }
            .width('100%')
            .padding(16)
            .backgroundColor(this.s.surface())
            .backgroundEffect(this.s.cardEffect())
            .backgroundBlurStyle(this.s.cardBlur())
            .borderRadius(12)
            .border({ width: 1, color: this.s.edgeColor() });
          } else {
            Column({ space: 6 }) {
              ForEach(this.detailEvents(), (e: McEvent, index: number) => {
                Row({ space: 8 }) {
                  Text(e.minute ?? '')
                    .fontSize(11)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.p().inkSoft)
                    .width(42)
                    .textAlign(TextAlign.End);
                  Circle()
                    .width(7)
                    .height(7)
                    .fill(this.kindColor(e));
                  Column({ space: 1 }) {
                    Row({ space: 6 }) {
                      Text((e.player ?? '').length > 0 ? this.s.playerName(e.player_id ?? '', e.player ?? '') : t('未知球员', 'Unknown'))
                        .fontSize(13)
                        .fontColor(this.p().ink)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis });
                      if ((e.score_after ?? '').length > 0 && (e.kind ?? '').indexOf('goal') >= 0) {
                        Text(e.score_after ?? '')
                          .fontSize(10)
                          .fontColor(this.p().accent)
                          .padding({ left: 5, right: 5, top: 0, bottom: 0 })
                          .backgroundColor(this.p().accentSoft)
                          .borderRadius(6);
                      }
                    }
                    Text(`${this.kindLabel(e)} · ${e.side === 'home' ? teamName(this.detailMatch?.home) : teamName(this.detailMatch?.away)}${(e.assist ?? '').length > 0 ? ` · ${t('助攻', 'Assist')} ${this.s.playerName(e.assist_id ?? '', e.assist ?? '')}` : ''}`)
                      .fontSize(10)
                      .fontColor(this.p().muted)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis });
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start);
                }
                .width('100%')
                .padding({ left: 8, right: 8, top: 8, bottom: 8 })
                .backgroundColor(this.s.surface())
                .borderRadius(10)
                .border({ width: 1, color: this.p().line });
              }, (e: McEvent, index: number) => {
                const id = e.id ?? '';
                return id.length > 0 ? `ev-${id}` : `ev-${index}`;
              })
            }
            .width('100%');
          }
          Blank().height(12)
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 16 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
  }

  private heroNext(): McMatch {
    const m = this.s.homeUpcoming();
    return m === undefined ? EMPTY_MATCH : m;
  }

  private heroPast(): McMatch {
    const m = this.s.homeLastResult();
    return m === undefined ? EMPTY_MATCH : m;
  }

  private two(n: number): string {
    return n < 10 ? `0${n}` : `${n}`;
  }

  private tickCountdown(): void {
    const m = this.s.homeUpcoming();
    if (m === undefined) {
      if (this.cdText.length > 0) {
        this.cdText = '';
      }
      return;
    }
    if (!(m.time_confirmed ?? true)) {
      const pending = t('TBD · 待确认', 'TBD · pending');
      if (this.cdText !== pending) {
        this.cdText = pending;
      }
      return;
    }
    const start = Date.parse(m.start_utc ?? '');
    if (Number.isNaN(start)) {
      return;
    }
    const diff = start - Date.now();
    let text = '';
    if (diff <= 0) {
      text = t('已开赛', 'Kicked off');
    } else {
      const day = Math.floor(diff / 86400000);
      const hour = Math.floor((diff % 86400000) / 3600000);
      const min = Math.floor((diff % 3600000) / 60000);
      const sec = Math.floor((diff % 60000) / 1000);
      if (day >= 1) {
        text = `${day}${t(' 天 ', 'd ')}${hour}${t(' 小时', 'h')}`;
      } else {
        text = `${this.two(hour)}:${this.two(min)}:${this.two(sec)}`;
      }
    }
    if (text !== this.cdText) {
      this.cdText = text;
    }
  }

  private kickoffLine(m: McMatch): string {
    const parts = (m.date_cst ?? '').split('-');
    const month = Number(parts[1] ?? '0');
    const day = Number(parts[2] ?? '0');
    const week = weekLabel(m.weekday_cst ?? 1);
    const time = (m.time_confirmed ?? true) ? (m.time_cst ?? '') : t('时间待定', 'TBD');
    return t(`${month}月${day}日 ${week} · ${time}`, `${month}/${day} ${week} · ${time}`);
  }

  private venueLine(m: McMatch): string {
    const venue = this.s.stadiumName((m.venue ?? '').trim());
    if (venue.length === 0) {
      return '';
    }
    return t(`球场 · ${venue}`, `Venue · ${venue}`);
  }

  private rankLine(m: McMatch, id: string): string {
    const rank = this.s.rankOf(m.competition ?? '', id);
    return rank > 0 ? t(`第 ${rank} 名`, `#${rank}`) : '';
  }

  private copyHero(m: McMatch): void {
    const line = `${teamName(m.home)} ${m.score_text ?? 'VS'} ${teamName(m.away)} · ${m.date_cst ?? ''} ${m.time_cst ?? ''}`;
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, line);
    pasteboard.getSystemPasteboard().setData(data).then(() => {
      this.getUIContext().getPromptAction().showToast({ message: t('已复制', 'Copied') });
    });
  }

  private async addHeroToCalendar(m: McMatch, remindMinutes: number): Promise<void> {
    const start = Date.parse(m.start_utc ?? '');
    if (Number.isNaN(start)) {
      this.getUIContext().getPromptAction().showToast({ message: t('开球时间待定，无法加入日历', 'Kickoff time unknown') });
      return;
    }
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const venue = (m.venue ?? '').trim();
    const event: McCalendarEvent = {
      title: `${teamName(m.home)} vs ${teamName(m.away)}`,
      description: `${compLabel(m.competition ?? '')}${venue.length > 0 ? ' · ' + venue : ''}`,
      startMs: start,
      endMs: start + 7200000,
      remindMinutes: remindMinutes,
    };
    try {
      const ok = await addMatchToCalendar(context, event);
      this.getUIContext().getPromptAction().showToast({
        message: ok ? t('已加入系统日历', 'Added to calendar') : t('未获得日历读写权限', 'Calendar permission denied'),
      });
    } catch (error) {
      const err = error as BusinessError;
      this.getUIContext().getPromptAction().showToast({
        message: `${t('加入日历失败', 'Calendar failed')} (${err.code})`,
      });
    }
  }

  private remindMenu(m: McMatch): void {
    AlertDialog.show({
      title: t('开赛提醒', 'Match reminder'),
      message: t('通过系统日历在开赛前提醒你（需要日历读写权限）', 'Remind through the system calendar (needs calendar permission)'),
      primaryButton: {
        value: t('提前 1 小时', '1 hour before'),
        action: () => {
          this.addHeroToCalendar(m, 60);
        },
      },
      secondaryButton: {
        value: t('提前 1 天', '1 day before'),
        action: () => {
          this.addHeroToCalendar(m, 1440);
        },
      },
      cancel: () => {
      },
    });
  }

  @Builder
  heroTeams(m: McMatch, score: boolean) {
    Row() {
      Column({ space: 3 }) {
        Image($rawfile(this.s.logoPath(m.home?.id ?? '')))
          .width(38)
          .height(38)
          .objectFit(ImageFit.Contain)
        Text(teamName(m.home))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.rankLine(m, m.home?.id ?? ''))
          .fontSize(9)
          .fontColor(this.p().muted)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Center)

      Column({ space: 2 }) {
        Text(score ? `${m.home_score ?? 0} : ${m.away_score ?? 0}` : 'VS')
          .fontSize(score ? 17 : 12)
          .fontWeight(FontWeight.Bold)
          .fontColor(score ? this.p().ink : this.p().muted)
        Text(m.time_cst ?? '')
          .fontSize(9)
          .fontColor(this.p().muted)
      }
      .width(56)

      Column({ space: 3 }) {
        Image($rawfile(this.s.logoPath(m.away?.id ?? '')))
          .width(38)
          .height(38)
          .objectFit(ImageFit.Contain)
        Text(teamName(m.away))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.rankLine(m, m.away?.id ?? ''))
          .fontSize(9)
          .fontColor(this.p().muted)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .padding({ top: 4, bottom: 2 })
  }

  @Builder
  nextHeroCard(m: McMatch) {
    Column({ space: 7 }) {
      Row({ space: 6 }) {
        Text('●')
          .fontSize(7)
          .fontColor(this.p().accent)
        Text(t('下一场 · ', 'Next up · ') + this.s.displayName(this.s.homeId))
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().inkSoft)
        Blank()
        Text(compLabel(m.competition ?? ''))
          .fontSize(9)
          .fontColor(this.p().accent)
          .padding({ left: 7, right: 7, top: 3, bottom: 3 })
          .borderRadius(8)
          .backgroundColor(withAlpha(this.p().accent, 0.14))
      }
      .width('100%')

      Text(this.kickoffLine(m))
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)

      if (this.venueLine(m).length > 0) {
        Text(this.venueLine(m))
          .fontSize(10)
          .fontColor(this.p().muted)
      }

      this.heroTeams(m, false)

      Row({ space: 6 }) {
        Text(this.cdText.length > 0 ? this.cdText : '—')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().onAccent)
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .borderRadius(14)
          .backgroundColor(this.cdText.indexOf('TBD') >= 0 ? this.p().warning : this.p().accent)
        Blank()
        McChip({
          label: t('提醒', 'Remind'),
          compactMode: true,
          onTap: () => {
            this.remindMenu(m);
          },
        })
        McChip({
          label: t('日历', 'Calendar'),
          compactMode: true,
          onTap: () => {
            this.addHeroToCalendar(m, 0);
          },
        })
        McChip({
          label: t('复制', 'Copy'),
          compactMode: true,
          onTap: () => {
            this.copyHero(m);
          },
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .borderRadius(this.tk().cardRadius)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .border({ width: 1, color: withAlpha(this.p().accent, 0.32) })
    .onClick(() => {
      this.openDetail(m);
    })
  }

  @Builder
  lastHeroCard(m: McMatch) {
    Column({ space: 7 }) {
      Row({ space: 6 }) {
        Text('●')
          .fontSize(7)
          .fontColor(this.p().muted)
        Text(t('上一场 · ', 'Last match · ') + this.s.displayName(this.s.homeId))
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().inkSoft)
        Blank()
        Text(t('已结束', 'Finished'))
          .fontSize(9)
          .fontColor(this.p().muted)
          .padding({ left: 7, right: 7, top: 3, bottom: 3 })
          .borderRadius(8)
          .backgroundColor(this.p().chip)
      }
      .width('100%')

      Text(this.kickoffLine(m))
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().muted)

      this.heroTeams(m, true)

      Row({ space: 6 }) {
        Text(t('本赛季已无后续比赛', 'No more matches this season'))
          .fontSize(10)
          .fontColor(this.p().muted)
          .layoutWeight(1)
        McChip({
          label: t('复制', 'Copy'),
          compactMode: true,
          onTap: () => {
            this.copyHero(m);
          },
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .borderRadius(this.tk().cardRadius)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .border({ width: 1, color: this.s.edgeColor() })
    .onClick(() => {
      this.openDetail(m);
    })
  }

  @Monitor('s.pendingMatchId')
  onPendingMatch(): void {
    this.openPending();
  }

  @Monitor('s.pendingStreamUrl')
  onPendingStream(): void {
    if (this.s.pendingStreamUrl.length > 0) {
      this.closeSheetsForStream();
    }
  }

  @Monitor('detailOpen')
  onDetailOpenChanged(): void {
    this.s.fixturesSheetOpen = this.detailOpen;
  }

  @Monitor('s.closeSheetToken')
  onBackCloseSheet(): void {
    if (this.detailOpen || this.streamEditOpen) {
      this.detailOpen = false;
      this.streamEditOpen = false;
      this.s.fixturesSheetOpen = false;
    }
  }

  aboutToAppear(): void {
    this.comp = this.s.fixComp.length > 0 ? this.s.fixComp : 'all';
    this.status = this.s.fixStatus.length > 0 ? this.s.fixStatus : 'all';
    this.focus = this.s.fixFocus.length > 0 ? this.s.fixFocus : 'all';
    this.monthPicked = this.s.fixMonth;
    this.confirmedOnly = this.s.fixConfirmedOnly;
    this.viewMode = this.s.fixViewMode.length > 0 ? this.s.fixViewMode : 'list';
    this.pickedDate = this.s.fixPickedDate;
    this.query = this.s.fixQuery;
    this.searchDraft = this.s.fixQuery;
    this.syncGroupSource();
    this.openPending();
    this.tickCountdown();
    this.cdTimer = setInterval(() => {
      this.tickCountdown();
    }, 1000);
    this.stuckTimer = setInterval(() => {
      this.syncStuck();
    }, 140);
    if (this.viewMode === 'calendar') {
      this.s.ensureAllMonths();
    }
    if (this.s.fixScroll > 0) {
      setTimeout(() => {
        this.scroller.scrollTo({ xOffset: 0, yOffset: this.s.fixScroll });
      }, 120);
    }
  }

  aboutToDisappear(): void {
    this.s.fixturesSheetOpen = false;
    this.s.fixComp = this.comp;
    this.s.fixStatus = this.status;
    this.s.fixFocus = this.focus;
    this.s.fixMonth = this.monthPicked;
    this.s.fixConfirmedOnly = this.confirmedOnly;
    this.s.fixViewMode = this.viewMode;
    this.s.fixPickedDate = this.pickedDate;
    this.s.fixQuery = this.query;
    this.s.fixScroll = this.scroller.currentOffset().yOffset;
    if (this.cdTimer >= 0) {
      clearInterval(this.cdTimer);
      this.cdTimer = -1;
    }
    if (this.stuckTimer >= 0) {
      clearInterval(this.stuckTimer);
      this.stuckTimer = -1;
    }
  }

  private syncStuck(): void {
    const offset = this.scroller.currentOffset();
    const next = offset.yOffset > 170;
    if (next !== this.stuck) {
      this.stuck = next;
    }
  }

  private compSummary(): string {
    return this.comp === 'all' ? t('全部联赛', 'All leagues') : compLabel(this.comp);
  }

  private statusSummary(): string {
    if (this.status === 'upcoming') {
      return t('未开赛', 'Upcoming');
    }
    if (this.status === 'past') {
      return t('已结束', 'Finished');
    }
    if (this.status === 'home') {
      return t('我的主队', 'My club');
    }
    return t('全部状态', 'All status');
  }

  @Builder
  filterSummary() {
    Row({ space: 6 }) {
      McChip({
        label: this.compSummary(),
        active: this.comp !== 'all',
        compactMode: true,
        onTap: () => {
          this.filterOpen = !this.filterOpen;
        },
      })
      McChip({
        label: this.statusSummary(),
        active: this.status !== 'all',
        compactMode: true,
        onTap: () => {
          this.filterOpen = !this.filterOpen;
        },
      })
      if (this.query.length > 0) {
        Text(`“${this.query}”`)
          .fontSize(11)
          .fontColor(this.p().accent)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
      } else {
        Text(t(`${this.filtered().length} 场`, `${this.filtered().length} games`))
          .fontSize(11)
          .fontColor(this.p().muted)
          .layoutWeight(1)
      }
      if (this.hasActiveFilters()) {
        Text(t('清空', 'Clear'))
          .fontSize(11)
          .fontColor(this.p().accent)
          .padding({ left: 8, right: 8, top: 5, bottom: 5 })
          .backgroundColor(withAlpha(this.p().accent, 0.12))
          .borderRadius(10)
          .onClick(() => {
            this.resetFilters();
          })
      }
      Text(this.filterOpen ? t('收起', 'Less') : t('筛选', 'Filter'))
        .fontSize(11)
        .fontColor(this.p().inkSoft)
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor(this.p().chip)
        .borderRadius(12)
        .onClick(() => {
          this.filterOpen = !this.filterOpen;
        })
    }
    .width('100%')
  }

  @Builder
  filterPanel() {
    Column({ space: 8 }) {
      Scroll() {
        Row({ space: 6 }) {
          McChip({
            label: t('全部', 'All'),
            active: this.comp === 'all',
            compactMode: true,
            onTap: () => {
              this.comp = 'all';
            },
          })
          ForEach(this.s.competitionKeys(), (key: string) => {
            McChip({
              label: compLabel(key),
              active: this.comp === key,
              compactMode: true,
              onTap: () => {
                this.comp = key;
              },
            })
          }, (key: string) => key)
        }
        .padding({ left: 2, right: 2 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      Row({ space: 6 }) {
        McChip({
          label: t('全部', 'All'),
          active: this.status === 'all',
          compactMode: true,
          onTap: () => {
            this.status = 'all';
          },
        })
        McChip({
          label: t('未开赛', 'Upcoming'),
          active: this.status === 'upcoming',
          compactMode: true,
          onTap: () => {
            this.status = 'upcoming';
          },
        })
        McChip({
          label: t('已结束', 'Finished'),
          active: this.status === 'past',
          compactMode: true,
          onTap: () => {
            this.status = 'past';
          },
        })
      }
      .width('100%')

      Scroll() {
        Row({ space: 6 }) {
          McChip({
            label: t('全部比赛', 'All games'),
            active: this.focus === 'all',
            compactMode: true,
            onTap: () => {
              this.focus = 'all';
            },
          })
          McChip({
            label: t('我的主队', 'My club'),
            active: this.focus === 'home',
            compactMode: true,
            onTap: () => {
              this.focus = 'home';
            },
          })
          McChip({
            label: t('Big6 内战', 'Big6 derbies'),
            active: this.focus === 'big6',
            compactMode: true,
            onTap: () => {
              this.focus = 'big6';
            },
          })
          if (this.s.followIds.length > 0) {
            McChip({
              label: t('我的关注', 'Following'),
              active: this.focus === 'follow',
              compactMode: true,
              onTap: () => {
                this.focus = 'follow';
              },
            })
          }
          McChip({
            label: t('只看已确认', 'Confirmed only'),
            active: this.confirmedOnly,
            compactMode: true,
            onTap: () => {
              this.confirmedOnly = !this.confirmedOnly;
            },
          })
        }
        .padding({ left: 2, right: 2 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      Scroll() {
        Row({ space: 6 }) {
          McChip({
            label: t('全部月份', 'All months'),
            active: this.monthPicked.length === 0,
            compactMode: true,
            onTap: () => {
              this.monthPicked = '';
            },
          })
          ForEach(this.s.months(), (key: string) => {
            McChip({
              label: monthTitleOf(key),
              active: this.monthPicked === key,
              compactMode: true,
              onTap: () => {
                this.monthPicked = key;
              },
            })
          }, (key: string) => key)
        }
        .padding({ left: 2, right: 2 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      Search({ value: this.searchDraft, placeholder: this.s.text('search_club_placeholder', '搜索球队名称或缩写', 'Search club name or abbreviation') })
        .height(36)
        .textFont({ size: 12 })
        .placeholderFont({ size: 12 })
        .backgroundColor(this.p().chip)
        .onChange((value: string) => {
          this.searchDraft = value;
          if (this.searchTimer !== -1) {
            clearTimeout(this.searchTimer);
          }
          this.searchTimer = setTimeout(() => {
            this.searchTimer = -1;
            this.query = this.searchDraft;
            setTimeout(() => {
              this.scroller.scrollEdge(Edge.Top);
            }, 180);
          }, 180);
        })

      if (this.pickedDate.length > 0) {
        Row({ space: 6 }) {
          Text(t(`只看 ${this.pickedDate}`, `Only ${this.pickedDate}`))
            .fontSize(11)
            .fontColor(this.p().accent)
            .layoutWeight(1)
          Text(t('清除', 'Clear'))
            .fontSize(11)
            .fontColor(this.p().inkSoft)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor(this.p().chip)
            .borderRadius(10)
            .onClick(() => {
              this.pickedDate = '';
            })
        }
        .width('100%')
        .padding({ left: 4, right: 4 })
      }

      if (this.tbdCount() > 0) {
        Row({ space: 6 }) {
          Text('⏱')
            .fontSize(11)
            .fontColor(this.p().muted)
          Text(t(`${this.tbdCount()} 场开球时间待定，不写入提醒`, `${this.tbdCount()} games with TBD kickoff, no reminder`))
            .fontSize(10)
            .fontColor(this.p().muted)
            .layoutWeight(1)
          Text(t('只看已确认', 'Confirmed'))
            .fontSize(10)
            .fontColor(this.p().accent)
            .onClick(() => {
              this.confirmedOnly = true;
            })
        }
        .width('100%')
        .padding({ left: 4, right: 4, top: 2 })
      }

      if (this.stats().win + this.stats().draw + this.stats().loss > 0) {
        Row({ space: 10 }) {
          Text(t('主队赛果', 'Club results'))
            .fontSize(10)
            .fontColor(this.p().muted)
          this.legendDot(this.p().success, `${t('胜', 'W')} ${this.stats().win}`)
          this.legendDot(this.p().muted, `${t('平', 'D')} ${this.stats().draw}`)
          this.legendDot(this.p().danger, `${t('负', 'L')} ${this.stats().loss}`)
        }
        .width('100%')
        .padding({ left: 4, right: 4 })
      }
    }
    .width('100%')
  }

  @Builder
  legendDot(color: string, label: string) {
    Row({ space: 4 }) {
      Row()
        .width(8)
        .height(8)
        .borderRadius(4)
        .backgroundColor(color)
      Text(label)
        .fontSize(10)
        .fontColor(this.p().inkSoft)
    }
  }

  @Builder
  stickyHost() {
    Column() {
      Column({ space: 8 }) {
        this.filterSummary()
        if (!this.filterOpen) {
          Scroll() {
            Row({ space: 6 }) {
              ForEach(this.s.months(), (key: string) => {
                Text(monthTitleOf(key))
                  .fontSize(10)
                  .fontColor(this.monthPicked === key ? this.p().onAccent : this.p().inkSoft)
                  .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                  .backgroundColor(this.monthPicked === key ? this.p().accent : this.p().chip)
                  .borderRadius(9)
                  .onClick(() => {
                    this.monthPicked = this.monthPicked === key ? '' : key;
                  })
              }, (key: string) => key)
            }
            .padding({ left: 2, right: 2 })
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
        }
        if (this.filterOpen) {
          this.filterPanel()
        }
      }
      .width('100%')
      .padding(12)
      .backgroundColor(this.p().card)
      .borderRadius(16)
      .border({ width: 1, color: this.s.edgeColor() })
      .shadow({ radius: 18, color: this.p().shadow, offsetY: 6 })
    }
    .width('100%')
    .padding({ left: 16, right: 16 })
    .position({ x: 0, y: this.s.contentTop + 2 })
    .zIndex(20)
  }

  @Builder
  roundTool(label: string, hint: string, onTap: () => void) {
    Column({ space: 1 }) {
      Text(label)
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
      Text(hint)
        .fontSize(8)
        .fontColor(this.p().muted)
    }
    .width(42)
    .height(42)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(withAlpha(this.p().card, 0.86))
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(21)
    .border({ width: 1, color: this.s.edgeColor() })
    .shadow({ radius: 12, color: this.p().shadow, offsetY: 4 })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.92 })
    .onClick(onTap)
  }

  @Builder
  floatTools() {
    Column({ space: 10 }) {
      if (this.viewMode === 'list') {
        this.roundTool(t('近', 'N'), t('最近一场', 'Next'), () => {
          this.resetFilters();
          this.status = 'upcoming';
          this.focus = 'home';
          this.scroller.scrollEdge(Edge.Top);
        })
      }
      this.roundTool('↑', t('顶部', 'Top'), () => {
        this.scroller.scrollEdge(Edge.Top);
      })
    }
    .alignItems(HorizontalAlign.End)
    .justifyContent(FlexAlign.End)
    .width('100%')
    .height('100%')
    .padding({ right: 18, bottom: this.s.contentBottom + 92 })
    .hitTestBehavior(HitTestMode.Transparent)
  }

  private exportIcs(): void {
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

  @Builder
  groupHeader(group: McDateGroup) {
    Row() {
      Text(group.label)
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().inkSoft)
      Blank()
      Text(t(`${group.matches.length} 场`, `${group.matches.length} games`))
        .fontSize(10)
        .fontColor(this.p().muted)
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 6, bottom: 6 })
    .backgroundColor(withAlpha(this.p().card, 0.94))
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(10)
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
    Column() {
    List({ scroller: this.scroller }) {
      ListItem() {
        ClubHero()
      }
      ListItem() {
        Column({ space: 8 }) {
          Row() {
            Column({ space: 2 }) {
              Text(t('完整赛程日历', 'Fixtures & calendar'))
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.p().ink);
              Text(t(`${this.s.totalMatches()} 场比赛 · 时间均为北京时间`, `${this.s.totalMatches()} matches · Beijing time`))
                .fontSize(11)
                .fontColor(this.p().muted);
              Text(this.s.dataStampText())
                .fontSize(9)
                .fontColor(this.p().muted);
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            Row({ space: 4 }) {
              McChip({
                label: t('列表', 'List'),
                active: this.viewMode === 'list',
                variant: 'segment',
                onTap: () => {
                  this.viewMode = 'list';
                },
              })
              McChip({
                label: t('月历', 'Calendar'),
                active: this.viewMode === 'calendar',
                variant: 'segment',
                onTap: () => {
                  this.viewMode = 'calendar';
                  this.s.ensureAllMonths();
                },
              })
              Text(t('导出', '.ics'))
                .fontSize(10)
                .fontColor(this.p().accent)
                .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                .backgroundColor(this.p().accentSoft)
                .borderRadius(11)
                .onClick(() => {
                  this.exportIcs();
                })
            }
          }
          .width('100%')

          DataStatusBar()
          FirstHint({ hintId: 'fixtures', text: t('提示：左滑或长按比赛可收藏，点击筛选可组合联赛/状态/月份', 'Tip: swipe left or long-press a match to save; use filters for league/status/month') })

          this.filterSummary()

          if (this.filterOpen) {
            this.filterPanel()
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
      .margin({ bottom: 10 })

      ListItem() {
        Column() {
          if (this.s.homeUpcoming() !== undefined) {
            this.nextHeroCard(this.heroNext())
          } else if (this.s.homeLastResult() !== undefined) {
            this.lastHeroCard(this.heroPast())
          }
        }
        .width('100%')
      }
      .margin({ bottom: 10 })

        if (this.viewMode === 'list') {
          if (this.filtered().length === 0) {
            ListItem() {
              Column({ space: 10 }) {
                Text(t('没有符合条件的比赛', 'No matches found'))
                  .fontSize(13)
                  .fontColor(this.p().inkSoft)
                Text(t('试试清除日期、搜索关键词或切换联赛筛选', 'Clear the date, search keyword or competition filter'))
                  .fontSize(11)
                  .fontColor(this.p().muted)
                  .textAlign(TextAlign.Center)
                if (this.hasActiveFilters()) {
                  Text(t('清空筛选', 'Clear filters'))
                    .fontSize(12)
                    .fontColor(this.p().onAccent)
                    .padding({ left: 16, right: 16, top: 7, bottom: 7 })
                    .backgroundColor(this.p().accent)
                    .borderRadius(14)
                    .onClick(() => {
                      this.resetFilters();
                    })
                }
              }
              .width('100%')
              .padding(28)
              .backgroundColor(this.s.surface())
              .backgroundEffect(this.s.cardEffect())
              .backgroundBlurStyle(this.s.cardBlur())
              .borderRadius(14)
              .border({ width: 1, color: this.s.edgeColor() })
            }
          } else {
            LazyForEach(this.groupSource, (group: McDateGroup) => {
              ListItemGroup({ header: this.groupHeader(group), space: 6 }) {
                ForEach(group.matches, (m: McMatch) => {
                  ListItem() {
                    this.matchRow(m)
                  }
                }, (m: McMatch) => this.matchKey(m))
              }
              .margin({ top: 4 })
            }, (group: McDateGroup) => `${group.date}|${this.filterKey}|${group.matches.length}`)
          }

          if (this.filtered().length > this.shown || this.hasMoreMonths()) {
            ListItem() {
              Text(t('加载更多', 'Load more'))
                .fontSize(13)
                .fontColor(this.p().accent)
                .width('100%')
                .textAlign(TextAlign.Center)
                .padding(12)
                .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
                .onClick(() => {
                  if (this.filtered().length > this.shown) {
                    this.shown += 60;
                  } else {
                    this.s.ensureNextMonth();
                  }
                })
            }
          }
        } else {
          ListItem() {
            Column() {
              if (this.filtered().length === 0) {
                Column({ space: 6 }) {
                  Text(t('没有符合条件的比赛', 'No matches found'))
                    .fontSize(13)
                    .fontColor(this.p().inkSoft)
                  Text(t('试试清除日期、搜索关键词或切换联赛筛选', 'Clear the date, search keyword or competition filter'))
                    .fontSize(11)
                    .fontColor(this.p().muted)
                    .textAlign(TextAlign.Center)
                }
                .width('100%')
                .padding(28)
                .backgroundColor(this.s.surface())
                .backgroundEffect(this.s.cardEffect())
                .backgroundBlurStyle(this.s.cardBlur())
                .borderRadius(14)
                .border({ width: 1, color: this.s.edgeColor() })
              } else {
                Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Start }) {
                  ForEach(this.months(), (group: McMonthGroup) => {
                    Column() {
                      this.monthCard(group)
                    }
                    .width(this.colWidth())
                    .margin({ top: 4 })
                  }, (group: McMonthGroup) => group.month)
                }
                .width('100%')
              }
            }
            .width('100%')
          }
        }
        ListItem() {
          Column()
            .width('100%')
            .height(this.s.contentBottom + 16)
        }
      }
      .width('100%')
      .sticky(StickyStyle.Header)
      .cachedCount(6)
    .scrollBar(scrollBarState(this.s.layout))
    .onDidScroll((scrollOffset: number, state: ScrollState) => {
      if (Math.abs(scrollOffset) > 0.3) {
        this.s.noteScrollStart();
      }
    })
    .onScrollStop(() => {
      this.swipeKey = '';
      this.swipeX = 0;
      this.s.noteScrollStop();
    })
    .width('100%')
    .height('100%')
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 12 + this.s.contentTop })

    if (this.stuck) {
      this.stickyHost()
      this.floatTools()
    }
    }
    .width('100%')
    .height('100%')
    .bindSheet($$this.detailOpen, this.detailSheet(), this.detailSheetOptions())
  }
}
