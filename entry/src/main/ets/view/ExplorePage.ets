import { BusinessError, pasteboard } from '@kit.BasicServicesKit';
import { AppStore, store } from '../model/Store';
import {
  McClubProfile,
  McExploreClub,
  McExploreCoach,
  McExploreNav,
  McExplorePlayer,
  McExploreRecent,
  McHonor,
  McMatch,
  McRadarData,
  McTransfer,
} from '../model/Types';
import { compLabel, money, posLabel, t } from '../common/I18n';
import { McPalette, motionCurve, withAlpha } from '../common/Theme';
import { McVisualTokens, visualTokens } from '../common/VisualTokens';
import { McChip } from '../common/McChip';
import { nameKey } from '../model/NameCatalog';
import {
  footSearchText,
  jerseySearchText,
  leagueSearchText,
  positionSearchText,
  queryMatchScore,
} from '../model/ExploreSearch';
import { scrollBarState } from '../common/Responsive';
import { sharePlainText } from '../service/Share';
import { McLottie } from '../common/LottieView';
import { McActionButton } from '../common/McActionButton';
import { confirmFeedback, tapFeedback } from '../common/Haptic';
import { PlayerInsight } from './PlayerInsight';
import { RadarChart } from '../common/RadarChart';
import { RadarCompareChart } from '../common/RadarCompareChart';
import { DataStatusBar } from '../common/DataStatusBar';
import { FirstHint } from '../common/FirstHint';
import { refreshEverything } from '../service/RefreshAll';
import { clubRadar, playerRadar } from '../model/Radar';

const TAB_ALL: string = 'all';
const TAB_PLAYER: string = 'player';
const TAB_COACH: string = 'coach';
const TAB_CLUB: string = 'club';
const TAB_FOLLOW: string = 'follow';

const LEAGUES: string[] = ['', 'laliga', 'epl', 'seriea', 'bundesliga', 'ligue1', 'eng2'];
const POSITIONS: string[] = ['', 'gk', 'df', 'mf', 'fw'];
const SORTS: string[] = ['value', 'goals', 'age'];

interface McTextSeg {
  text: string;
  hit: boolean;
}

interface McTransferHit {
  transfer: McTransfer;
  clubId: string;
  clubName: string;
}

interface McScoredPlayer {
  item: McExplorePlayer;
  score: number;
}

interface McScoredCoach {
  item: McExploreCoach;
  score: number;
}

interface McScoredClub {
  item: McExploreClub;
  score: number;
}

@ComponentV2
export struct ExplorePage {
  @Local s: AppStore = store();
  @Local tab: string = TAB_ALL;
  @Local query: string = '';
  @Local posFilter: string = '';
  @Local subPosFilter: string = '';
  @Local leagueFilter: string = '';
  @Local playerSort: string = 'value';
  @Local players: McExplorePlayer[] = [];
  @Local coaches: McExploreCoach[] = [];
  @Local clubs: McExploreClub[] = [];
  @Local playerResults: McExplorePlayer[] = [];
  @Local coachResults: McExploreCoach[] = [];
  @Local clubResults: McExploreClub[] = [];
  @Local visibleCount: number = 30;
  @Local detailOpen: boolean = false;
  @Local detailKind: string = '';
  @Local detailId: string = '';
  @Local detailStack: McExploreNav[] = [];
  @Local renameOpen: boolean = false;
  @Local renameDraft: string = '';
  @Local honorsOpen: boolean = false;
  @Local compareOpen: boolean = false;
  @Local compareBaseId: string = '';
  @Local compareOtherId: string = '';
  @Local comparePickOpen: boolean = false;
  @Local comparePickQuery: string = '';
  @Local compareRadarMode: string = 'overlay';
  @Local clubTransfersOpen: boolean = false;
  @Local fuzzyActive: boolean = false;
  @Local rowMenuOpen: boolean = false;
  @Local rowMenuKind: string = '';
  @Local rowMenuId: string = '';
  @Local playerHeadExpanded: boolean = false;
  @Local pulling: boolean = false;
  private searchTimer: number = -1;
  private exploreScroller: Scroller = new Scroller();
  private detailScroller: Scroller = new Scroller();
  private radarCache: Map<string, McRadarData> = new Map<string, McRadarData>();

  private playerMap: Map<string, McExplorePlayer> = new Map<string, McExplorePlayer>();
  private coachMap: Map<string, McExploreCoach> = new Map<string, McExploreCoach>();
  private clubMap: Map<string, McExploreClub> = new Map<string, McExploreClub>();
  private hayStack: Map<string, string> = new Map<string, string>();
  private playerTransferMap: Map<string, McTransferHit[]> = new Map<string, McTransferHit[]>();
  private playerTransferNameMap: Map<string, McTransferHit[]> = new Map<string, McTransferHit[]>();
  private clubTransferMap: Map<string, McTransfer[]> = new Map<string, McTransfer[]>();
  private lastRowLongPressAt: number = 0;

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  aboutToAppear(): void {
    this.restoreExploreState();
    this.reloadData();
    this.consumePending();
    if (this.s.exploreScroll > 0) {
      setTimeout(() => {
        this.exploreScroller.scrollTo({ xOffset: 0, yOffset: this.s.exploreScroll });
      }, 120);
    }
  }

  aboutToDisappear(): void {
    this.persistExploreState();
    this.s.exploreSheetOpen = false;
    this.rowMenuOpen = false;
    this.s.exploreRowMenuOpen = false;
    this.s.exploreScroll = this.exploreScroller.currentOffset().yOffset;
    if (this.searchTimer !== -1) {
      clearTimeout(this.searchTimer);
      this.searchTimer = -1;
    }
  }

  @Monitor('detailOpen')
  onDetailOpenChanged(): void {
    this.s.exploreSheetOpen = this.detailOpen;
  }

  @Monitor('s.closeSheetToken')
  onBackCloseSheet(): void {
    if (this.rowMenuOpen) {
      this.closeRowMenu();
      return;
    }
    if (this.compareOpen) {
      this.closeCompare();
      return;
    }
    if (this.detailOpen) {
      this.closeDetail();
      this.s.exploreSheetOpen = false;
    }
  }

  @Monitor('rowMenuOpen')
  onRowMenuChanged(): void {
    this.s.exploreRowMenuOpen = this.rowMenuOpen;
  }

  private hasActiveFilters(): boolean {
    return this.posFilter.length > 0 || this.subPosFilter.length > 0
      || this.leagueFilter.length > 0 || this.playerSort !== 'value';
  }

  private resetFilters(): void {
    this.posFilter = '';
    this.subPosFilter = '';
    this.leagueFilter = '';
    this.playerSort = 'value';
    this.visibleCount = 30;
    this.persistExploreState();
    this.applyFilters();
    tapFeedback();
  }

  private doRefresh(): void {
    refreshEverything().then((message: string) => {
      this.pulling = false;
      this.getUIContext().getPromptAction().showToast({ message: message });
    }).catch(() => {
      this.pulling = false;
    });
  }

  private restoreExploreState(): void {
    this.tab = this.s.exploreTab.length > 0 ? this.s.exploreTab : TAB_ALL;
    this.query = this.s.exploreQuery;
    this.posFilter = this.s.explorePosFilter;
    this.subPosFilter = this.s.exploreSubPosFilter;
    this.leagueFilter = this.s.exploreLeagueFilter;
    this.playerSort = this.s.explorePlayerSort.length > 0 ? this.s.explorePlayerSort : 'value';
    this.visibleCount = Math.max(30, this.s.exploreVisibleCount);
  }

  private persistExploreState(): void {
    this.s.exploreTab = this.tab;
    this.s.exploreQuery = this.query;
    this.s.explorePosFilter = this.posFilter;
    this.s.exploreSubPosFilter = this.subPosFilter;
    this.s.exploreLeagueFilter = this.leagueFilter;
    this.s.explorePlayerSort = this.playerSort;
    this.s.exploreVisibleCount = this.visibleCount;
  }

  @Monitor('s.lang', 's.dataVersion', 's.customNames', 's.homeId')
  onStoreChanged(): void {
    this.reloadData();
  }

  @Monitor('s.pendingExploreId')
  onPendingExplore(): void {
    this.consumePending();
  }

  private consumePending(): void {
    const kind = this.s.pendingExploreKind;
    const id = this.s.pendingExploreId;
    if (id.length === 0) {
      return;
    }
    this.s.clearPendingExplore();
    this.openEntity(kind, id, false);
  }

  private reloadData(): void {
    this.players = this.s.explorePlayers();
    this.coaches = this.s.exploreCoaches();
    this.clubs = this.s.exploreClubs();
    this.playerMap.clear();
    this.coachMap.clear();
    this.clubMap.clear();
    this.hayStack.clear();
    for (let i = 0; i < this.players.length; i++) {
      const item = this.players[i];
      this.playerMap.set(item.id, item);
      this.hayStack.set(`player:${item.id}`, this.playerHay(item));
    }
    for (let i = 0; i < this.coaches.length; i++) {
      const item = this.coaches[i];
      this.coachMap.set(item.id, item);
      this.hayStack.set(`coach:${item.id}`, this.coachHay(item));
    }
    for (let i = 0; i < this.clubs.length; i++) {
      const item = this.clubs[i];
      this.clubMap.set(item.id, item);
      this.hayStack.set(`club:${item.id}`, this.clubHay(item));
    }
    this.buildTransferIndex();
    this.visibleCount = 30;
    this.applyFilters();
  }

  private buildTransferIndex(): void {
    this.playerTransferMap.clear();
    this.playerTransferNameMap.clear();
    this.clubTransferMap.clear();
    for (let i = 0; i < this.clubs.length; i++) {
      const club = this.clubs[i];
      const team = this.s.transferTeam(club.id);
      const raw = team?.transfers ?? [];
      const sorted: McTransfer[] = [];
      for (let j = 0; j < raw.length; j++) {
        sorted.push(raw[j]);
      }
      sorted.sort((a: McTransfer, b: McTransfer): number => (b.date ?? '').localeCompare(a.date ?? ''));
      this.clubTransferMap.set(club.id, sorted);
      for (let j = 0; j < sorted.length; j++) {
        const tr = sorted[j];
        const hit: McTransferHit = {
          transfer: tr,
          clubId: club.id,
          clubName: club.name,
        };
        const pid = tr.player_id ?? '';
        if (pid.length > 0) {
          let hits = this.playerTransferMap.get(pid);
          if (hits === undefined) {
            hits = [];
            this.playerTransferMap.set(pid, hits);
          }
          hits.push(hit);
        }
        const pname = nameKey(tr.player ?? '');
        if (pname.length > 0) {
          let byName = this.playerTransferNameMap.get(pname);
          if (byName === undefined) {
            byName = [];
            this.playerTransferNameMap.set(pname, byName);
          }
          byName.push(hit);
        }
      }
    }
  }

  private clubAltText(clubId: string): string {
    const ref = this.s.team(clubId);
    if (ref === undefined) {
      return '';
    }
    return `${ref.name ?? ''} ${ref.name_en ?? ''} ${ref.abbr ?? ''}`;
  }

  private clubSubName(item: McExploreClub): string {
    return item.officialName.length > 0 && item.officialName !== item.name ? item.officialName : item.rawName;
  }

  private playerHay(item: McExplorePlayer): string {
    const raw = [
      item.name,
      item.rawName,
      item.subName,
      item.clubName,
      this.clubAltText(item.clubId),
      positionSearchText(item.position, item.positionGroup, item.slotName),
      leagueSearchText(item.league),
      footSearchText(item.foot),
      jerseySearchText(item.jersey),
    ].join(' ');
    return nameKey(raw);
  }

  private coachHay(item: McExploreCoach): string {
    const raw = [
      item.name,
      item.rawName,
      item.subName,
      item.clubName,
      this.clubAltText(item.clubId),
      leagueSearchText(item.league),
    ].join(' ');
    return nameKey(raw);
  }

  private clubHay(item: McExploreClub): string {
    const team = this.s.club(item.id);
    const profile: McClubProfile = team?.profile ?? {};
    const cnName = team?.name ?? '';
    const raw = [
      item.name,
      item.rawName,
      item.officialName,
      item.city,
      item.country,
      item.stadium,
      cnName,
      profile.short_name ?? '',
      profile.abbreviation ?? '',
      profile.name ?? '',
      profile.official_name ?? '',
      this.clubAltText(item.id),
      leagueSearchText(item.league),
    ].join(' ');
    return nameKey(raw);
  }

  private queryScore(kind: string, id: string, allowFuzzy: boolean): number {
    const raw = this.query.trim();
    if (raw.length === 0) {
      return 1;
    }
    const hay = this.hayStack.get(`${kind}:${id}`) ?? '';
    return queryMatchScore(raw, hay, allowFuzzy);
  }

  private ageCompare(a: McExplorePlayer, b: McExplorePlayer): number {
    if (a.age === 0 && b.age === 0) {
      return b.value - a.value;
    }
    if (a.age === 0) {
      return 1;
    }
    if (b.age === 0) {
      return -1;
    }
    if (a.age !== b.age) {
      return a.age - b.age;
    }
    return b.value - a.value;
  }

  private applyFilters(): void {
    this.fuzzyActive = false;
    this.applyFiltersPass(false);
    if (this.query.trim().length > 0 && this.playerResults.length === 0
      && this.coachResults.length === 0 && this.clubResults.length === 0) {
      this.applyFiltersPass(true);
      this.fuzzyActive = this.playerResults.length > 0 || this.coachResults.length > 0
        || this.clubResults.length > 0;
    }
  }

  private applyFiltersPass(allowFuzzy: boolean): void {
    const pScored: McScoredPlayer[] = [];
    for (let i = 0; i < this.players.length; i++) {
      const item = this.players[i];
      if (this.leagueFilter.length > 0 && item.league !== this.leagueFilter) {
        continue;
      }
      if (this.posFilter.length > 0 && item.positionGroup !== this.posFilter) {
        continue;
      }
      if (this.subPosFilter.length > 0 && item.position !== this.subPosFilter) {
        continue;
      }
      const score = this.queryScore(TAB_PLAYER, item.id, allowFuzzy);
      if (score <= 0) {
        continue;
      }
      pScored.push({ item: item, score: score });
    }
    pScored.sort((a: McScoredPlayer, b: McScoredPlayer): number => {
      if (a.score !== b.score) {
        return b.score - a.score;
      }
      if (this.playerSort === 'goals') {
        if (a.item.goals !== b.item.goals) {
          return b.item.goals - a.item.goals;
        }
        return b.item.value - a.item.value;
      }
      if (this.playerSort === 'age') {
        return this.ageCompare(a.item, b.item);
      }
      return b.item.value - a.item.value;
    });
    const pList: McExplorePlayer[] = [];
    for (let i = 0; i < pScored.length; i++) {
      pList.push(pScored[i].item);
    }
    const cScored: McScoredCoach[] = [];
    for (let i = 0; i < this.coaches.length; i++) {
      const item = this.coaches[i];
      if (this.leagueFilter.length > 0 && item.league !== this.leagueFilter) {
        continue;
      }
      const score = this.queryScore(TAB_COACH, item.id, allowFuzzy);
      if (score <= 0) {
        continue;
      }
      cScored.push({ item: item, score: score });
    }
    cScored.sort((a: McScoredCoach, b: McScoredCoach): number => {
      if (a.score !== b.score) {
        return b.score - a.score;
      }
      return b.item.clubValue - a.item.clubValue;
    });
    const cList: McExploreCoach[] = [];
    for (let i = 0; i < cScored.length; i++) {
      cList.push(cScored[i].item);
    }
    const clubScored: McScoredClub[] = [];
    for (let i = 0; i < this.clubs.length; i++) {
      const item = this.clubs[i];
      if (this.leagueFilter.length > 0 && item.league !== this.leagueFilter) {
        continue;
      }
      const score = this.queryScore(TAB_CLUB, item.id, allowFuzzy);
      if (score <= 0) {
        continue;
      }
      clubScored.push({ item: item, score: score });
    }
    clubScored.sort((a: McScoredClub, b: McScoredClub): number => {
      if (a.score !== b.score) {
        return b.score - a.score;
      }
      return b.item.marketValue - a.item.marketValue;
    });
    const clubList: McExploreClub[] = [];
    for (let i = 0; i < clubScored.length; i++) {
      clubList.push(clubScored[i].item);
    }
    this.playerResults = pList;
    this.coachResults = cList;
    this.clubResults = clubList;
  }

  private changeTab(key: string): void {
    if (this.tab === key) {
      return;
    }
    this.tab = key;
    this.visibleCount = 30;
    this.persistExploreState();
    this.applyFilters();
  }

  private goTabQuery(key: string, q: string): void {
    this.tab = key;
    this.query = q;
    this.visibleCount = 30;
    this.persistExploreState();
    this.applyFilters();
  }

  private onQuery(value: string): void {
    this.query = value;
    this.visibleCount = 30;
    this.persistExploreState();
    if (this.searchTimer !== -1) {
      clearTimeout(this.searchTimer);
    }
    this.searchTimer = setTimeout(() => {
      this.searchTimer = -1;
      this.applyFilters();
    }, 160);
  }

  private submitQuery(): void {
    if (this.searchTimer !== -1) {
      clearTimeout(this.searchTimer);
      this.searchTimer = -1;
    }
    this.applyFilters();
    if (this.query.trim().length > 0) {
      this.s.addSearchHistory(this.query.trim());
    }
  }

  private setPosFilter(value: string): void {
    this.posFilter = value;
    this.subPosFilter = '';
    this.visibleCount = 30;
    this.persistExploreState();
    this.applyFilters();
  }

  private setSubPosFilter(value: string): void {
    this.subPosFilter = value;
    this.visibleCount = 30;
    this.persistExploreState();
    this.applyFilters();
  }

  private subPosOptions(group: string): string[] {
    if (group === 'gk') {
      return ['Goalkeeper'];
    }
    if (group === 'df') {
      return ['Centre-Back', 'Left-Back', 'Right-Back'];
    }
    if (group === 'mf') {
      return ['Central Midfield', 'Defensive Midfield', 'Attacking Midfield', 'Left Midfield', 'Right Midfield'];
    }
    if (group === 'fw') {
      return ['Centre-Forward', 'Left Winger', 'Right Winger', 'Second Striker'];
    }
    return [];
  }

  private setLeagueFilter(value: string): void {
    this.leagueFilter = value;
    this.visibleCount = 30;
    this.persistExploreState();
    this.applyFilters();
  }

  private setPlayerSort(value: string): void {
    this.playerSort = value;
    this.visibleCount = 30;
    this.persistExploreState();
    this.applyFilters();
  }

  private loadMore(): void {
    this.visibleCount += 40;
    this.persistExploreState();
  }

  private pagedPlayers(): McExplorePlayer[] {
    return this.playerResults.slice(0, this.visibleCount);
  }

  private pagedCoaches(): McExploreCoach[] {
    return this.coachResults.slice(0, this.visibleCount);
  }

  private pagedClubs(): McExploreClub[] {
    return this.clubResults.slice(0, this.visibleCount);
  }

  private hotPlayers(): McExplorePlayer[] {
    return this.players.slice(0, 5);
  }

  private hotClubs(): McExploreClub[] {
    return this.clubs.slice(0, 5);
  }

  private hotCoaches(): McExploreCoach[] {
    return this.coaches.slice(0, 3);
  }

  private hotQueries(): string[] {
    const out: string[] = [];
    const players = this.hotPlayers();
    for (let i = 0; i < players.length && i < 3; i++) {
      const name = this.s.playerShort(players[i].id, players[i].rawName);
      if (name.length > 0 && out.indexOf(name) < 0) {
        out.push(name);
      }
    }
    const clubs = this.hotClubs();
    for (let i = 0; i < clubs.length && i < 2; i++) {
      if (clubs[i].name.length > 0 && out.indexOf(clubs[i].name) < 0) {
        out.push(clubs[i].name);
      }
    }
    const coaches = this.hotCoaches();
    if (coaches.length > 0 && coaches[0].name.length > 0 && out.indexOf(coaches[0].name) < 0) {
      out.push(coaches[0].name);
    }
    return out.slice(0, 6);
  }

  private pickSearchTerm(term: string): void {
    this.query = term;
    this.visibleCount = 30;
    this.s.addSearchHistory(term);
    this.persistExploreState();
    this.applyFilters();
  }

  private openRowMenu(kind: string, id: string): void {
    this.lastRowLongPressAt = Date.now();
    if (this.detailOpen) {
      this.detailOpen = false;
      this.s.exploreSheetOpen = false;
    }
    this.rowMenuKind = kind;
    this.rowMenuId = id;
    this.rowMenuOpen = true;
  }

  private rowClick(kind: string, id: string): void {
    if (Date.now() - this.lastRowLongPressAt < 450) {
      return;
    }
    this.openEntity(kind, id, true);
  }

  private closeRowMenu(): void {
    this.rowMenuOpen = false;
    this.s.exploreRowMenuOpen = false;
  }

  private rowMenuEntityName(): string {
    const id = this.rowMenuId;
    if (this.rowMenuKind === TAB_PLAYER) {
      const hit = this.playerMap.get(id);
      return hit !== undefined ? this.s.playerName(hit.id, hit.rawName) : '';
    }
    if (this.rowMenuKind === TAB_COACH) {
      const hit = this.coachMap.get(id);
      return hit !== undefined ? this.s.coachName(hit.id, hit.rawName) : '';
    }
    const hit = this.clubMap.get(id);
    return hit !== undefined ? hit.name : '';
  }

  private rowMenuFollowable(): boolean {
    if (this.rowMenuKind === TAB_CLUB) {
      return this.rowMenuId.length > 0 && this.rowMenuId !== this.s.homeId;
    }
    return this.rowMenuId.length > 0;
  }

  private rowMenuFollowed(): boolean {
    if (this.rowMenuKind === TAB_PLAYER) {
      return this.s.isFavPlayer(this.rowMenuId);
    }
    if (this.rowMenuKind === TAB_COACH) {
      return this.s.isFavCoach(this.rowMenuId);
    }
    return this.s.clubFollowed(this.rowMenuId);
  }

  private toggleRowMenuFollow(): void {
    const id = this.rowMenuId;
    if (this.rowMenuKind === TAB_PLAYER) {
      this.s.toggleFavPlayer(id);
    } else if (this.rowMenuKind === TAB_COACH) {
      this.s.toggleFavCoach(id);
    } else if (id !== this.s.homeId) {
      this.s.toggleClubFollow(id);
    }
    this.closeRowMenu();
  }

  private copyRowMenuName(): void {
    const name = this.rowMenuEntityName();
    if (name.length > 0) {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, name);
      pasteboard.getSystemPasteboard().setData(data).then(() => {
        this.getUIContext().getPromptAction().showToast({
          message: t('已复制名字', 'Name copied'),
        });
      }).catch((error: BusinessError) => {
      });
    }
    this.closeRowMenu();
  }

  private shareRowMenu(): void {
    const kind = this.rowMenuKind;
    const id = this.rowMenuId;
    this.closeRowMenu();
    this.shareEntity(kind, id);
  }

  private recentValid(): McExploreRecent[] {
    const raw = this.s.recentItems();
    const out: McExploreRecent[] = [];
    for (let i = 0; i < raw.length; i++) {
      const item = raw[i];
      if (this.hasEntity(item.kind, item.id)) {
        out.push(item);
      }
    }
    return out;
  }

  private hasEntity(kind: string, id: string): boolean {
    if (kind === TAB_PLAYER) {
      return this.playerMap.has(id);
    }
    if (kind === TAB_COACH) {
      return this.coachMap.has(id);
    }
    if (kind === TAB_CLUB) {
      return this.clubMap.has(id);
    }
    return false;
  }

  private favPlayerList(): McExplorePlayer[] {
    const out: McExplorePlayer[] = [];
    for (let i = 0; i < this.s.favPlayers.length; i++) {
      const hit = this.playerMap.get(this.s.favPlayers[i]);
      if (hit !== undefined) {
        out.push(hit);
      }
    }
    return out;
  }

  private favCoachList(): McExploreCoach[] {
    const out: McExploreCoach[] = [];
    for (let i = 0; i < this.s.favCoaches.length; i++) {
      const hit = this.coachMap.get(this.s.favCoaches[i]);
      if (hit !== undefined) {
        out.push(hit);
      }
    }
    return out;
  }

  private followedClubs(): McExploreClub[] {
    const ids = this.s.followList();
    const out: McExploreClub[] = [];
    for (let i = 0; i < ids.length; i++) {
      const hit = this.clubMap.get(ids[i]);
      if (hit !== undefined) {
        out.push(hit);
      }
    }
    return out;
  }

  private homeClub(): McExploreClub | undefined {
    return this.clubMap.get(this.s.homeId);
  }

  private homeRankLine(): string {
    const team = this.s.homeTeam();
    if (team === undefined) {
      return '';
    }
    return `${compLabel(team.league ?? '')} · ${t('第', 'Rank ')}${team.rank ?? 0} · ${team.pts ?? 0}${t('分', ' pts')}`;
  }

  private positionLabel(group: string): string {
    if (group === 'gk') {
      return t('门将', 'GK');
    }
    if (group === 'df') {
      return t('后卫', 'DEF');
    }
    if (group === 'mf') {
      return t('中场', 'MID');
    }
    if (group === 'fw') {
      return t('前锋', 'FWD');
    }
    return t('全部位置', 'All');
  }

  private sortLabel(key: string): string {
    if (key === 'goals') {
      return t('进球', 'Goals');
    }
    if (key === 'age') {
      return t('年龄', 'Age');
    }
    return t('身价', 'Value');
  }

  private tabLabel(key: string): string {
    if (key === TAB_PLAYER) {
      return t('球员', 'Players');
    }
    if (key === TAB_COACH) {
      return t('教练', 'Coaches');
    }
    if (key === TAB_CLUB) {
      return t('俱乐部', 'Clubs');
    }
    if (key === TAB_FOLLOW) {
      return t('关注', 'Following');
    }
    return t('全部', 'All');
  }

  private kindLabel(kind: string): string {
    if (kind === TAB_PLAYER) {
      return t('球员', 'Player');
    }
    if (kind === TAB_COACH) {
      return t('教练', 'Coach');
    }
    return t('俱乐部', 'Club');
  }

  private totalLine(): string {
    return `${t('收录', 'Indexed')} ${this.clubs.length} ${t('家俱乐部', 'clubs')} · ${this.players.length} ${t('名球员', 'players')} · ${this.coaches.length} ${t('位教练', 'coaches')}`;
  }

  private detailEntityName(kind: string, id: string): string {
    if (kind === TAB_PLAYER) {
      const hit = this.playerMap.get(id);
      return hit !== undefined ? this.s.playerName(hit.id, hit.rawName) : '';
    }
    if (kind === TAB_COACH) {
      const hit = this.coachMap.get(id);
      return hit !== undefined ? this.s.coachName(hit.id, hit.rawName) : '';
    }
    const hit = this.clubMap.get(id);
    return hit !== undefined ? hit.name : '';
  }

  private detailEntitySub(kind: string, id: string): string {
    if (kind === TAB_PLAYER) {
      const hit = this.playerMap.get(id);
      if (hit === undefined) {
        return '';
      }
      return `${hit.clubName} · ${posLabel(hit.position)}${hit.value > 0 ? ` · ${money(hit.value)}` : ''}`;
    }
    if (kind === TAB_COACH) {
      const hit = this.coachMap.get(id);
      if (hit === undefined) {
        return '';
      }
      return hit.clubName;
    }
    const hit = this.clubMap.get(id);
    if (hit === undefined) {
      return '';
    }
    return `${compLabel(hit.league)}${hit.city.length > 0 ? ` · ${hit.city}` : ''}`;
  }

  private openEntity(kind: string, id: string, push: boolean): void {
    if (!this.hasEntity(kind, id)) {
      return;
    }
    if (!this.detailOpen) {
      this.detailStack = [];
    } else if (push && !(this.detailKind === kind && this.detailId === id)) {
      const next: McExploreNav[] = [];
      for (let i = 0; i < this.detailStack.length; i++) {
        next.push(this.detailStack[i]);
      }
      const current: McExploreNav = { kind: this.detailKind, id: this.detailId };
      next.push(current);
      this.detailStack = next;
    }
    const wasOpen = this.detailOpen;
    this.detailKind = kind;
    this.detailId = id;
    this.detailOpen = true;
    this.s.exploreSheetOpen = true;
    if (wasOpen) {
      setTimeout(() => {
        this.detailScroller.scrollEdge(Edge.Top);
      }, 40);
    }
    this.renameOpen = false;
    this.honorsOpen = false;
    this.compareOpen = false;
    this.comparePickOpen = false;
    this.clubTransfersOpen = false;
    this.playerHeadExpanded = false;
    if (this.query.trim().length > 0) {
      this.s.addSearchHistory(this.query.trim());
    }
    this.persistExploreState();
    this.s.pushRecent(kind, id);
  }

  private detailBack(): void {
    if (this.detailStack.length > 0) {
      const stack = this.detailStack.slice();
      const prev = stack.pop();
      this.detailStack = stack;
      if (prev !== undefined) {
        this.detailKind = prev.kind;
        this.detailId = prev.id;
        this.renameOpen = false;
        this.honorsOpen = false;
        this.compareOpen = false;
        this.comparePickOpen = false;
        this.clubTransfersOpen = false;
        this.playerHeadExpanded = false;
      }
      return;
    }
    this.detailOpen = false;
  }

  private closeDetail(): void {
    this.detailOpen = false;
    this.s.exploreSheetOpen = false;
    this.detailStack = [];
    this.renameOpen = false;
    this.compareOpen = false;
    this.comparePickOpen = false;
    this.clubTransfersOpen = false;
  }

  private detailPlayer(): McExplorePlayer | undefined {
    return this.playerMap.get(this.detailId);
  }

  private detailCoach(): McExploreCoach | undefined {
    return this.coachMap.get(this.detailId);
  }

  private detailClub(): McExploreClub | undefined {
    return this.clubMap.get(this.detailId);
  }

  private teammates(clubId: string, excludeId: string): McExplorePlayer[] {
    const out: McExplorePlayer[] = [];
    if (clubId.length === 0) {
      return out;
    }
    for (let i = 0; i < this.players.length && out.length < 6; i++) {
      const item = this.players[i];
      if (item.clubId === clubId && item.id !== excludeId) {
        out.push(item);
      }
    }
    return out;
  }

  private clubTopPlayers(clubId: string): McExplorePlayer[] {
    const out: McExplorePlayer[] = [];
    for (let i = 0; i < this.players.length && out.length < 6; i++) {
      const item = this.players[i];
      if (item.clubId === clubId) {
        out.push(item);
      }
    }
    return out;
  }

  private clubCoachId(clubId: string): string {
    const team = this.s.club(clubId);
    return team?.profile?.coach?.id ?? '';
  }

  private clubCoachDisplay(clubId: string): string {
    const coachId = this.clubCoachId(clubId);
    const coach = this.coachMap.get(coachId);
    if (coach === undefined) {
      return '';
    }
    return this.s.coachName(coach.id, coach.rawName);
  }

  private clubProfile(clubId: string): McClubProfile {
    return this.s.club(clubId)?.profile ?? {};
  }

  private clubHonors(clubId: string): McHonor[] {
    return this.s.club(clubId)?.honors ?? [];
  }

  private honorsCount(clubId: string): number {
    const list = this.clubHonors(clubId);
    let total = 0;
    for (let i = 0; i < list.length; i++) {
      total += list[i].count ?? 0;
    }
    return total;
  }

  private capacityText(value: number): string {
    if (value <= 0) {
      return '—';
    }
    const text = `${Math.round(value)}`;
    let out = '';
    let count = 0;
    for (let i = text.length - 1; i >= 0; i--) {
      out = text.charAt(i) + out;
      count++;
      if (count % 3 === 0 && i > 0) {
        out = ',' + out;
      }
    }
    return out;
  }

  private ageText(value: number): string {
    return value > 0 ? `${value.toFixed(1)} ${t('岁', 'yrs')}` : '—';
  }

  private footText(raw: string): string {
    if (raw === 'left') {
      return t('左脚', 'Left');
    }
    if (raw === 'right') {
      return t('右脚', 'Right');
    }
    return '—';
  }

  private initials(text: string): string {
    return text.length > 0 ? text.substring(0, 1) : '?';
  }

  private meetings(clubId: string): McMatch[] {
    const out: McMatch[] = [];
    if (clubId.length === 0 || clubId === this.s.homeId) {
      return out;
    }
    const all = this.s.matches();
    let past: McMatch | undefined = undefined;
    let next: McMatch | undefined = undefined;
    for (let i = 0; i < all.length; i++) {
      const m = all[i];
      const homeId = m.home?.id ?? m.home?.team_id ?? '';
      const awayId = m.away?.id ?? m.away?.team_id ?? '';
      const hit = (homeId === clubId && awayId === this.s.homeId) || (awayId === clubId && homeId === this.s.homeId);
      if (!hit) {
        continue;
      }
      if (m.is_past ?? false) {
        past = m;
      } else if (next === undefined) {
        next = m;
      }
    }
    if (past !== undefined) {
      out.push(past);
    }
    if (next !== undefined) {
      out.push(next);
    }
    return out;
  }

  private meetingLine(m: McMatch): string {
    const home = this.s.teamLabel(m.home ?? { id: '', name: '' });
    const away = this.s.teamLabel(m.away ?? { id: '', name: '' });
    if (m.is_past ?? false) {
      return `${home} ${m.home_score ?? 0} : ${m.away_score ?? 0} ${away}`;
    }
    return `${home} vs ${away}`;
  }

  private meetingTime(m: McMatch): string {
    const date = m.date_cst ?? '';
    const time = m.time_cst ?? '';
    return `${date} ${time}`.trim();
  }

  private openMatch(m: McMatch): void {
    const id = m.id ?? '';
    if (id.length === 0) {
      return;
    }
    this.closeDetail();
    this.s.module = 'fixtures';
    this.s.pendingMatchId = id;
  }

  private shareEntity(kind: string, id: string): void {
    const name = this.detailEntityName(kind, id);
    if (name.length === 0) {
      return;
    }
    const sub = this.detailEntitySub(kind, id);
    const link = `matchdaysiu://${kind}?id=${id}`;
    const lines: string[] = [`${this.kindLabel(kind)} · ${name}`];
    if (sub.length > 0) {
      lines.push(sub);
    }
    lines.push(link);
    lines.push('MatchdaySiu');
    sharePlainText(this.s, lines.join('\n')).catch(() => {
    });
  }

  private startRename(): void {
    const item = this.detailPlayer();
    if (item === undefined) {
      return;
    }
    this.renameDraft = this.s.playerName(item.id, item.rawName);
    this.renameOpen = true;
  }

  private saveRename(): void {
    const item = this.detailPlayer();
    if (item === undefined) {
      return;
    }
    this.s.setCustomPlayerName(item.id, item.rawName, this.renameDraft);
    this.renameOpen = false;
  }

  private resetRename(): void {
    const item = this.detailPlayer();
    if (item === undefined) {
      return;
    }
    this.s.clearCustomPlayerName(item.id, item.rawName);
    this.renameOpen = false;
  }

  private tabCountLabel(key: string): string {
    if (key === TAB_PLAYER) {
      return `${t('球员', 'Players')} ${this.playerResults.length}`;
    }
    if (key === TAB_COACH) {
      return `${t('教练', 'Coaches')} ${this.coachResults.length}`;
    }
    if (key === TAB_CLUB) {
      return `${t('俱乐部', 'Clubs')} ${this.clubResults.length}`;
    }
    return '';
  }

  private highlightSegments(text: string, rawQuery: string): McTextSeg[] {
    const segs: McTextSeg[] = [];
    if (text.length === 0) {
      return segs;
    }
    const tokens: string[] = [];
    const parts = nameKey(rawQuery).split(' ');
    for (let i = 0; i < parts.length; i++) {
      if (parts[i].length > 0) {
        tokens.push(parts[i]);
      }
    }
    const marks: boolean[] = [];
    for (let i = 0; i < text.length; i++) {
      marks.push(false);
    }
    if (tokens.length > 0) {
      const hay = text.toLowerCase();
      for (let i = 0; i < tokens.length; i++) {
        const token = tokens[i];
        let from = 0;
        while (from < hay.length) {
          const at = hay.indexOf(token, from);
          if (at < 0) {
            break;
          }
          for (let k = at; k < at + token.length && k < marks.length; k++) {
            marks[k] = true;
          }
          from = at + token.length;
        }
      }
    }
    let start = 0;
    for (let i = 1; i < text.length; i++) {
      if (marks[i] !== marks[start]) {
        const seg: McTextSeg = { text: text.substring(start, i), hit: marks[start] };
        segs.push(seg);
        start = i;
      }
    }
    const last: McTextSeg = { text: text.substring(start), hit: marks[start] };
    segs.push(last);
    return segs;
  }

  private suggestedKeywords(): string[] {
    const out: string[] = [];
    const seen = new Set<string>();
    const cur = nameKey(this.query.trim());
    const players = this.hotPlayers();
    for (let i = 0; i < players.length && out.length < 8; i++) {
      const name = this.s.playerName(players[i].id, players[i].rawName);
      const key = nameKey(name);
      if (key.length > 0 && key !== cur && !seen.has(key)) {
        seen.add(key);
        out.push(name);
      }
    }
    const clubs = this.hotClubs();
    for (let i = 0; i < clubs.length && out.length < 8; i++) {
      const name = clubs[i].name;
      const key = nameKey(name);
      if (key.length > 0 && key !== cur && !seen.has(key)) {
        seen.add(key);
        out.push(name);
      }
    }
    const coaches = this.hotCoaches();
    for (let i = 0; i < coaches.length && out.length < 8; i++) {
      const name = this.s.coachName(coaches[i].id, coaches[i].rawName);
      const key = nameKey(name);
      if (key.length > 0 && key !== cur && !seen.has(key)) {
        seen.add(key);
        out.push(name);
      }
    }
    return out;
  }

  private openCompare(playerId: string): void {
    if (!this.playerMap.has(playerId)) {
      return;
    }
    this.compareRadarMode = 'overlay';
    this.compareBaseId = playerId;
    this.compareOtherId = '';
    this.comparePickQuery = '';
    this.comparePickOpen = true;
    this.compareOpen = true;
  }

  private closeCompare(): void {
    this.compareOpen = false;
    this.comparePickOpen = false;
    this.comparePickQuery = '';
    this.compareRadarMode = 'overlay';
  }

  private compareBase(): McExplorePlayer | undefined {
    return this.playerMap.get(this.compareBaseId);
  }

  private compareOther(): McExplorePlayer | undefined {
    return this.playerMap.get(this.compareOtherId);
  }

  private radarOf(item: McExplorePlayer): McRadarData {
    const key = `${item.id}|${item.goals}|${item.assists}|${item.appearances}|${item.starts}|${item.value}|${this.s.dataVersion}|${this.s.lang}`;
    const hit = this.radarCache.get(key);
    if (hit !== undefined) {
      return hit;
    }
    const data = playerRadar(this.s, item);
    if (this.radarCache.size > 12) {
      this.radarCache.clear();
    }
    this.radarCache.set(key, data);
    return data;
  }

  private compareRadarFor(isBase: boolean): McRadarData {
    const item = isBase ? this.compareBase() : this.compareOther();
    if (item === undefined || !item.hasSeason) {
      return { axes: [], note: '', accent: '' };
    }
    return this.radarOf(item);
  }

  private compareRadarLabel(isBase: boolean): string {
    const item = isBase ? this.compareBase() : this.compareOther();
    if (item === undefined) {
      return '';
    }
    return this.s.playerName(item.id, item.rawName);
  }

  private compareRadarSignature(): string {
    const a = this.compareBase();
    const b = this.compareOther();
    const av = this.compareRadarFor(true);
    const bv = this.compareRadarFor(false);
    const aStr = `${a?.id ?? ''}|${a?.goals ?? 0}|${a?.assists ?? 0}|${a?.appearances ?? 0}|${a?.value ?? 0}`;
    const bStr = `${b?.id ?? ''}|${b?.goals ?? 0}|${b?.assists ?? 0}|${b?.appearances ?? 0}|${b?.value ?? 0}`;
    let axesStr = '';
    for (let i = 0; i < av.axes.length; i++) {
      axesStr += `${av.axes[i].value}`;
    }
    for (let i = 0; i < bv.axes.length; i++) {
      axesStr += `-${bv.axes[i].value}`;
    }
    return `${aStr}|${bStr}|${axesStr}|${this.compareRadarMode}|${this.s.theme}|${this.s.dataVersion}`;
  }

  private comparePickChange(value: string): void {
    this.comparePickQuery = value;
  }

  private scoreComparePlayers(raw: string, allowFuzzy: boolean): McScoredPlayer[] {
    const scored: McScoredPlayer[] = [];
    for (let i = 0; i < this.players.length; i++) {
      const item = this.players[i];
      if (item.id === this.compareBaseId || item.id === this.compareOtherId) {
        continue;
      }
      const hay = this.hayStack.get(`${TAB_PLAYER}:${item.id}`) ?? '';
      const score = queryMatchScore(raw, hay, allowFuzzy);
      if (score <= 0) {
        continue;
      }
      scored.push({ item: item, score: score });
    }
    return scored;
  }

  private compareCandidates(): McExplorePlayer[] {
    const base = this.compareBase();
    const baseGroup = base !== undefined ? base.positionGroup : '';
    const raw = this.comparePickQuery.trim();
    let scored = this.scoreComparePlayers(raw, false);
    if (raw.length > 0 && scored.length === 0) {
      scored = this.scoreComparePlayers(raw, true);
    }
    scored.sort((a: McScoredPlayer, b: McScoredPlayer): number => {
      if (a.score !== b.score) {
        return b.score - a.score;
      }
      if (baseGroup.length > 0) {
        const aSame = a.item.positionGroup === baseGroup;
        const bSame = b.item.positionGroup === baseGroup;
        if (aSame !== bSame) {
          return aSame ? -1 : 1;
        }
      }
      return b.item.value - a.item.value;
    });
    const out: McExplorePlayer[] = [];
    for (let i = 0; i < scored.length && out.length < 40; i++) {
      out.push(scored[i].item);
    }
    return out;
  }

  private selectComparePlayer(playerId: string): void {
    if (playerId.length === 0 || playerId === this.compareBaseId) {
      return;
    }
    this.compareOtherId = playerId;
    this.comparePickOpen = false;
    this.comparePickQuery = '';
  }

  private swapCompare(): void {
    const a = this.compareBaseId;
    const b = this.compareOtherId;
    if (a.length === 0 || b.length === 0) {
      return;
    }
    this.compareBaseId = b;
    this.compareOtherId = a;
  }

  private betterHigh(a: number, b: number): boolean {
    if (a === b) {
      return false;
    }
    if (b <= 0) {
      return a > 0;
    }
    return a > b;
  }

  private betterLow(a: number, b: number): boolean {
    if (a === b || a <= 0) {
      return false;
    }
    if (b <= 0) {
      return true;
    }
    return a < b;
  }

  private shareCompare(): void {
    const a = this.compareBase();
    const b = this.compareOther();
    if (a === undefined || b === undefined) {
      return;
    }
    const lines: string[] = [`${t('球员对比', 'Player comparison')} · MatchdaySiu`];
    lines.push(`${this.s.playerName(a.id, a.rawName)} (${a.clubName})`);
    lines.push(`${this.s.playerName(b.id, b.rawName)} (${b.clubName})`);
    lines.push(`${t('身价', 'Value')}: ${a.value > 0 ? money(a.value) : '—'} vs ${b.value > 0 ? money(b.value) : '—'}`);
    lines.push(`${t('年龄', 'Age')}: ${a.age > 0 ? `${a.age}` : '—'} vs ${b.age > 0 ? `${b.age}` : '—'}`);
    lines.push(`${t('出场', 'Apps')}: ${a.hasSeason ? `${a.appearances}` : '—'} vs ${b.hasSeason ? `${b.appearances}` : '—'}`);
    lines.push(`${t('进球', 'Goals')}: ${a.hasSeason ? `${a.goals}` : '—'} vs ${b.hasSeason ? `${b.goals}` : '—'}`);
    lines.push(`${t('助攻', 'Assists')}: ${a.hasSeason ? `${a.assists}` : '—'} vs ${b.hasSeason ? `${b.assists}` : '—'}`);
    lines.push(`${t('位置', 'Position')}: ${posLabel(a.position)} vs ${posLabel(b.position)}`);
    lines.push('MatchdaySiu');
    sharePlainText(this.s, lines.join('\n')).catch(() => {
    });
  }

  private clubTransfers(clubId: string): McTransfer[] {
    return this.clubTransferMap.get(clubId) ?? [];
  }

  private playerTransfers(item: McExplorePlayer): McTransferHit[] {
    const out: McTransferHit[] = [];
    const seen = new Set<string>();
    const candidates: McTransferHit[] = [];
    const byId = this.playerTransferMap.get(item.id);
    if (byId !== undefined) {
      for (let i = 0; i < byId.length; i++) {
        candidates.push(byId[i]);
      }
    }
    const keys: string[] = [nameKey(item.rawName), nameKey(item.subName)];
    for (let i = 0; i < keys.length; i++) {
      if (keys[i].length === 0) {
        continue;
      }
      const byName = this.playerTransferNameMap.get(keys[i]);
      if (byName !== undefined) {
        for (let j = 0; j < byName.length; j++) {
          candidates.push(byName[j]);
        }
      }
    }
    for (let i = 0; i < candidates.length; i++) {
      const hit = candidates[i];
      const key = `${hit.clubId}|${hit.transfer.date ?? ''}|${hit.transfer.direction ?? ''}`
        + `|${hit.transfer.player_id ?? ''}|${hit.transfer.other_club ?? ''}`;
      if (seen.has(key)) {
        continue;
      }
      seen.add(key);
      out.push(hit);
    }
    out.sort((a: McTransferHit, b: McTransferHit): number =>
      (b.transfer.date ?? '').localeCompare(a.transfer.date ?? ''));
    return out;
  }

  private transferFeeText(tr: McTransfer): string {
    const fee = tr.fee ?? 0;
    if (fee > 0) {
      return money(fee);
    }
    const type = tr.type ?? '';
    if (type === 'loan') {
      return t('租借', 'Loan');
    }
    if (type === 'freeTransfer') {
      return t('自由身', 'Free');
    }
    if (type === 'endOfLoan') {
      return t('租借结束', 'Loan end');
    }
    if (type === 'internal') {
      return t('内部调整', 'Internal');
    }
    return t('未披露', 'Undisclosed');
  }

  private transferDirectionText(tr: McTransfer): string {
    const dir = tr.direction ?? '';
    return dir === 'in' ? t('转入', 'In') : t('转出', 'Out');
  }

  private transferPlayerName(tr: McTransfer): string {
    const pid = tr.player_id ?? '';
    const raw = tr.player ?? '';
    if (pid.length > 0) {
      return this.s.playerName(pid, raw);
    }
    return raw;
  }

  @Builder
  sectionHead(title: string, action: string, onAction: () => void) {
    Row({ space: 8 }) {
      Text(title)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
        .layoutWeight(1)
      if (action.length > 0) {
        Text(action)
          .fontSize(11)
          .fontColor(this.p().accent)
          .padding({ left: 6, right: 6, top: 4, bottom: 4 })
          .onClick(() => {
            onAction();
          })
      }
    }
    .width('100%')
  }

  private kindTitle(kind: string): string {
    if (kind === TAB_PLAYER) {
      return t('球员', 'Players');
    }
    if (kind === TAB_COACH) {
      return t('教练', 'Coaches');
    }
    if (kind === TAB_CLUB) {
      return t('俱乐部', 'Clubs');
    }
    return '';
  }

  private kindCount(kind: string): number {
    if (kind === TAB_PLAYER) {
      return this.playerResults.length;
    }
    if (kind === TAB_COACH) {
      return this.coachResults.length;
    }
    if (kind === TAB_CLUB) {
      return this.clubResults.length;
    }
    return 0;
  }

  private followTitle(kind: string): string {
    if (kind === TAB_PLAYER) {
      return t('关注的球员', 'Followed players');
    }
    if (kind === TAB_COACH) {
      return t('关注的教练', 'Followed coaches');
    }
    return t('关注的俱乐部', 'Followed clubs');
  }

  private followCount(kind: string): number {
    if (kind === TAB_PLAYER) {
      return this.favPlayerList().length;
    }
    if (kind === TAB_COACH) {
      return this.favCoachList().length;
    }
    return this.followedClubs().length;
  }

  @Builder
  followHead(kind: string) {
    Text(`${this.followTitle(kind)} · ${this.followCount(kind)}`)
      .fontSize(14)
      .fontWeight(FontWeight.Bold)
      .fontColor(this.p().ink)
      .width('100%')
  }

  @Builder
  allResultHead(kind: string) {
    Row({ space: 8 }) {
      Text(`${this.kindTitle(kind)} · ${this.kindCount(kind)}`)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
        .layoutWeight(1)
      if (this.kindCount(kind) > 3) {
        Text(t('查看全部', 'See all'))
          .fontSize(11)
          .fontColor(this.p().accent)
          .padding({ left: 6, right: 6, top: 4, bottom: 4 })
          .onClick(() => {
            this.goTabQuery(kind, this.query);
          })
      }
    }
    .width('100%')
  }

  @Builder
  highlightName(text: string, size: number, weight: FontWeight, color: string) {
    Text() {
      ForEach(this.highlightSegments(text, this.query), (seg: McTextSeg) => {
        Span(seg.text)
          .fontColor(seg.hit ? this.p().accent : color)
          .fontWeight(seg.hit ? FontWeight.Bold : weight)
      }, (seg: McTextSeg, index: number) => `hl-${index}-${seg.text}`)
    }
    .width('100%')
    .fontSize(size)
    .fontWeight(weight)
    .fontColor(color)
    .maxLines(1)
    .textOverflow({ overflow: TextOverflow.Ellipsis })
  }

  @Builder
  playerAvatar(item: McExplorePlayer, size: number) {
    Stack({ alignContent: Alignment.Center }) {
      if (item.photoId.length > 0 && this.s.photoUrl(item.photoId).length > 0) {
        Image(this.s.photoUrl(item.photoId))
          .sourceSize({ width: 96, height: 96 })
          .width(size)
          .height(size)
          .borderRadius(size / 2)
          .objectFit(ImageFit.Cover)
      } else if (item.image.length > 0) {
        Image(item.image)
          .width(size)
          .height(size)
          .borderRadius(size / 2)
          .objectFit(ImageFit.Cover)
          .backgroundColor(this.p().accentSoft)
      } else {
        Text(this.initials(item.name))
          .width(size)
          .height(size)
          .borderRadius(size / 2)
          .fontSize(Math.round(size * 0.42))
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().accent)
          .backgroundColor(this.p().accentSoft)
          .textAlign(TextAlign.Center)
      }
    }
    .width(size)
    .height(size)
  }

  @Builder
  rowMoreButton(kind: string, id: string) {
    Text('⋯')
      .width(30)
      .height(36)
      .fontSize(17)
      .fontWeight(FontWeight.Bold)
      .fontColor(this.p().muted)
      .textAlign(TextAlign.Center)
      .borderRadius(10)
      .accessibilityGroup(true)
      .accessibilityText(t('更多操作', 'More actions'))
      .accessibilityLevel('yes')
      .onClick(() => {
        this.openRowMenu(kind, id);
      })
  }

  @Builder
  playerRow(item: McExplorePlayer) {
    Row({ space: 10 }) {
      this.playerAvatar(item, 42)
      Column({ space: 3 }) {
        Row({ space: 4 }) {
          Row() {
            this.highlightName(this.s.playerName(item.id, item.rawName), 13, FontWeight.Medium, this.p().ink)
          }
          .layoutWeight(1)
          if (this.s.isFavPlayer(item.id)) {
            Text('★')
              .fontSize(11)
              .fontColor(this.p().accent)
          }
        }
        .width('100%')
        if (this.s.resolvedLang() === 'zh' && item.subName.length > 0) {
          this.highlightName(item.subName, 9.5, FontWeight.Regular, this.p().muted)
        }
        Text(`${item.clubName}${item.position.length > 0 ? ` · ${posLabel(item.position)}` : ''}`)
          .fontSize(10)
          .fontColor(this.p().inkSoft)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Column({ space: 2 }) {
        Text(item.value > 0 ? money(item.value) : '—')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().accent)
        if (item.hasSeason) {
          Text(`${item.goals} ${t('球', 'G')} · ${item.assists} ${t('助', 'A')}`)
            .fontSize(9)
            .fontColor(this.p().muted)
        } else {
          Text(t('暂无明细', 'No stats'))
            .fontSize(8.5)
            .fontColor(this.p().muted)
        }
      }
      .alignItems(HorizontalAlign.End)
      this.rowMoreButton(TAB_PLAYER, item.id)
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 8, bottom: 8 })
    .backgroundColor(this.s.surface())
    .borderRadius(14)
    .border({ width: 1, color: this.s.edgeColor() })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction((event: GestureEvent) => {
      confirmFeedback();
      this.openRowMenu(TAB_PLAYER, item.id);
    }))
    .onClick(() => {
      this.rowClick(TAB_PLAYER, item.id);
    })
  }

  @Builder
  coachRow(item: McExploreCoach) {
    Row({ space: 10 }) {
      Text(this.initials(this.s.coachName(item.id, item.rawName)))
        .width(42)
        .height(42)
        .borderRadius(21)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().accent)
        .backgroundColor(this.p().accentSoft)
        .textAlign(TextAlign.Center)
      Column({ space: 3 }) {
        this.highlightName(this.s.coachName(item.id, item.rawName), 13, FontWeight.Medium, this.p().ink)
        if (this.s.resolvedLang() === 'zh' && item.subName.length > 0) {
          this.highlightName(item.subName, 9.5, FontWeight.Regular, this.p().muted)
        }
        Text(`${item.clubName}${item.since.length > 0 ? ` · ${t('自', 'since')} ${item.since}` : ''}`)
          .fontSize(10)
          .fontColor(this.p().inkSoft)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (this.s.isFavCoach(item.id)) {
        Text('★')
          .fontSize(12)
          .fontColor(this.p().accent)
      }
      this.rowMoreButton(TAB_COACH, item.id)
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 8, bottom: 8 })
    .backgroundColor(this.s.surface())
    .borderRadius(14)
    .border({ width: 1, color: this.s.edgeColor() })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction((event: GestureEvent) => {
      confirmFeedback();
      this.openRowMenu(TAB_COACH, item.id);
    }))
    .onClick(() => {
      this.rowClick(TAB_COACH, item.id);
    })
  }

  @Builder
  clubRow(item: McExploreClub) {
    Row({ space: 10 }) {
      Image($rawfile(item.logo))
        .sourceSize({ width: 72, height: 72 })
        .width(38)
        .height(38)
        .objectFit(ImageFit.Contain)
      Column({ space: 3 }) {
        Row({ space: 4 }) {
          Row() {
            this.highlightName(item.name, 13, FontWeight.Medium, this.p().ink)
          }
          .layoutWeight(1)
          if (item.id === this.s.homeId) {
            Text(t('主队', 'Home'))
              .fontSize(8.5)
              .fontColor(this.p().onAccent)
              .padding({ left: 5, right: 5, top: 1, bottom: 1 })
              .backgroundColor(this.p().accent)
              .borderRadius(6)
          }
        }
        .width('100%')
        this.highlightName(this.clubSubName(item), 9.5, FontWeight.Regular, this.p().muted)
        Text(`${compLabel(item.league)}${item.city.length > 0 ? ` · ${item.city}` : ''}`)
          .fontSize(10)
          .fontColor(this.p().inkSoft)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Column({ space: 2 }) {
        Text(item.marketValue > 0 ? money(item.marketValue) : '—')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().accent)
        if (this.s.clubFollowed(item.id)) {
          Text('★')
            .fontSize(11)
            .fontColor(this.p().accent)
        }
      }
      .alignItems(HorizontalAlign.End)
      this.rowMoreButton(TAB_CLUB, item.id)
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 8, bottom: 8 })
    .backgroundColor(this.s.surface())
    .borderRadius(14)
    .border({ width: 1, color: this.s.edgeColor() })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction((event: GestureEvent) => {
      confirmFeedback();
      this.openRowMenu(TAB_CLUB, item.id);
    }))
    .onClick(() => {
      this.rowClick(TAB_CLUB, item.id);
    })
  }

  @Builder
  recentChip(item: McExploreRecent) {
    Row({ space: 6 }) {
      if (item.kind === TAB_CLUB) {
        Image($rawfile(this.clubMap.get(item.id)?.logo ?? ''))
          .sourceSize({ width: 48, height: 48 })
          .width(22)
          .height(22)
          .objectFit(ImageFit.Contain)
      } else {
        Text(this.initials(this.detailEntityName(item.kind, item.id)))
          .width(22)
          .height(22)
          .borderRadius(11)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().accent)
          .backgroundColor(this.p().accentSoft)
          .textAlign(TextAlign.Center)
      }
      Text(this.detailEntityName(item.kind, item.id))
        .fontSize(10.5)
        .fontColor(this.p().inkSoft)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .constraintSize({ maxWidth: 96 })
    }
    .padding({ left: 8, right: 10, top: 6, bottom: 6 })
    .backgroundColor(this.s.surface())
    .borderRadius(14)
    .border({ width: 1, color: this.s.edgeColor() })
    .onClick(() => {
      this.openEntity(item.kind, item.id, false);
    })
  }

  @Builder
  searchBox() {
    Row({ space: 6 }) {
      SymbolGlyph($r('sys.symbol.magnifyingglass'))
        .fontSize(this.tk().sectionTitle)
        .fontColor([this.p().muted])
      TextInput({ text: this.query, placeholder: t('搜球员/教练/俱乐部，支持昵称与模糊拼写', 'Search players, coaches, clubs — nicknames & fuzzy') })
        .layoutWeight(1)
        .height(38)
        .fontSize(12)
        .backgroundColor(Color.Transparent)
        .padding({ left: 0, right: 0 })
        .onChange((value: string) => {
          this.onQuery(value);
        })
        .onSubmit((enterKey: EnterKeyType) => {
          this.submitQuery();
        })
      if (this.query.length > 0) {
        Text('×')
          .fontSize(16)
          .fontColor(this.p().muted)
          .padding({ left: 6, right: 6, top: 4, bottom: 4 })
          .constraintSize({ minWidth: 32, minHeight: 32 })
          .textAlign(TextAlign.Center)
          .accessibilityGroup(true)
          .accessibilityText(t('清除搜索', 'Clear search'))
          .accessibilityLevel('yes')
          .onClick(() => {
            this.onQuery('');
          })
      }
    }
    .width('100%')
    .height(42)
    .padding({ left: 12, right: 8 })
    .backgroundColor(this.s.surface())
    .borderRadius(14)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  searchHints() {
    if (this.s.searchHistory.length > 0 || (this.tab !== TAB_ALL && this.hotQueries().length > 0)) {
      Column({ space: 6 }) {
        if (this.s.searchHistory.length > 0) {
          Row({ space: 8 }) {
            Text(t('最近搜索', 'Recent searches'))
              .fontSize(11)
              .fontColor(this.p().muted)
              .layoutWeight(1)
            Text(t('清空', 'Clear'))
              .fontSize(11)
              .fontColor(this.p().accent)
              .padding({ left: 6, right: 6, top: 4, bottom: 4 })
              .onClick(() => {
                this.s.clearSearchHistory();
              })
          }
          .width('100%')
          Scroll() {
            Row({ space: 6 }) {
              ForEach(this.s.searchHistory, (term: string) => {
                Row({ space: 0 }) {
                  Text(term)
                    .fontSize(11)
                    .fontColor(this.p().inkSoft)
                    .padding({ left: 10, right: 4, top: 6, bottom: 6 })
                    .onClick(() => {
                      this.pickSearchTerm(term);
                    })
                  Text('×')
                    .width(28)
                    .height(28)
                    .fontSize(13)
                    .fontColor(this.p().muted)
                    .textAlign(TextAlign.Center)
                    .accessibilityGroup(true)
                    .accessibilityText(`${t('删除', 'Remove')} ${term}`)
                    .accessibilityLevel('yes')
                    .onClick(() => {
                      this.s.removeSearchHistory(term);
                    })
                }
                .backgroundColor(this.p().chip)
                .borderRadius(12)
                .border({ width: 1, color: this.p().line })
              }, (term: string) => `hist-${term}`)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
        }
        if (this.tab !== TAB_ALL && this.hotQueries().length > 0) {
          Text(t('热门搜索', 'Popular'))
            .fontSize(11)
            .fontColor(this.p().muted)
            .width('100%')
          Scroll() {
            Row({ space: 6 }) {
              ForEach(this.hotQueries(), (term: string) => {
                McChip({
                  label: term,
                  compactMode: true,
                  onTap: () => {
                    this.pickSearchTerm(term);
                  },
                })
              }, (term: string) => `hot-${term}`)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
        }
      }
      .width('100%')
    }
  }

  @Builder
  rowMenuAction(label: string, onTap: () => void) {
    Text(label)
      .fontSize(13)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.p().ink)
      .width('100%')
      .height(46)
      .textAlign(TextAlign.Center)
      .backgroundColor(this.s.surface())
      .borderRadius(14)
      .border({ width: 1, color: this.s.edgeColor() })
      .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
      .accessibilityGroup(true)
      .accessibilityText(label)
      .accessibilityLevel('yes')
      .onClick(() => {
        tapFeedback();
        onTap();
      })
  }

  @Builder
  rowMenuOverlay() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(this.p().scrim)
        .onClick(() => {
          this.closeRowMenu();
        })
      Column({ space: 8 }) {
        Text(this.rowMenuEntityName())
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if (this.rowMenuFollowable()) {
          this.rowMenuAction(this.rowMenuFollowed() ? t('取消关注', 'Unfollow') : t('关注', 'Follow'), () => {
            this.toggleRowMenuFollow();
          })
        }
        this.rowMenuAction(t('复制名字', 'Copy name'), () => {
          this.copyRowMenuName();
        })
        this.rowMenuAction(t('分享', 'Share'), () => {
          this.shareRowMenu();
        })
        this.rowMenuAction(t('取消', 'Cancel'), () => {
          this.closeRowMenu();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 14, bottom: 18 + this.s.contentBottom })
      .backgroundColor(this.p().bg)
      .borderRadius({ topLeft: 22, topRight: 22 })
      .border({ width: { top: 1 }, color: this.s.edgeColor() })
      .transition(TransitionEffect.OPACITY.animation({ duration: 160, curve: Curve.FastOutSlowIn })
        .combine(TransitionEffect.translate({ y: 24 })
          .animation({ duration: 220, curve: Curve.FastOutSlowIn })))
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  tabRow() {
    Scroll() {
      Row({ space: 6 }) {
        McChip({
          label: this.tabLabel(TAB_ALL),
          active: this.tab === TAB_ALL,
          variant: 'segment',
          compactMode: true,
          onTap: () => {
            this.changeTab(TAB_ALL);
          },
        })
        McChip({
          label: this.tabCountLabel(TAB_PLAYER).length > 0 && this.tab === TAB_PLAYER
            ? this.tabCountLabel(TAB_PLAYER)
            : this.tabLabel(TAB_PLAYER),
          active: this.tab === TAB_PLAYER,
          variant: 'segment',
          compactMode: true,
          onTap: () => {
            this.changeTab(TAB_PLAYER);
          },
        })
        McChip({
          label: this.tabLabel(TAB_COACH),
          active: this.tab === TAB_COACH,
          variant: 'segment',
          compactMode: true,
          onTap: () => {
            this.changeTab(TAB_COACH);
          },
        })
        McChip({
          label: this.tabLabel(TAB_CLUB),
          active: this.tab === TAB_CLUB,
          variant: 'segment',
          compactMode: true,
          onTap: () => {
            this.changeTab(TAB_CLUB);
          },
        })
        McChip({
          label: this.tabLabel(TAB_FOLLOW),
          active: this.tab === TAB_FOLLOW,
          variant: 'segment',
          compactMode: true,
          onTap: () => {
            this.changeTab(TAB_FOLLOW);
          },
        })
      }
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  leagueChips() {
    Scroll() {
      Row({ space: 6 }) {
        ForEach(LEAGUES, (key: string) => {
          McChip({
            label: key.length === 0 ? t('全部联赛', 'All leagues') : compLabel(key),
            active: this.leagueFilter === key,
            compactMode: true,
            onTap: () => {
              this.setLeagueFilter(key);
            },
          })
        }, (key: string) => `league-${key}`)
      }
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  playerFilters() {
    Scroll() {
      Row({ space: 6 }) {
        ForEach(POSITIONS, (key: string) => {
          McChip({
            label: this.positionLabel(key),
            active: this.posFilter === key,
            compactMode: true,
            onTap: () => {
              this.setPosFilter(key);
            },
          })
        }, (key: string) => `pos-${key}`)
      }
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')

    if (this.posFilter.length > 0) {
      Scroll() {
        Row({ space: 6 }) {
          McChip({
            label: t('全部细分', 'All'),
            active: this.subPosFilter === '',
            compactMode: true,
            onTap: () => {
              this.setSubPosFilter('');
            },
          })
          ForEach(this.subPosOptions(this.posFilter), (raw: string) => {
            McChip({
              label: posLabel(raw),
              active: this.subPosFilter === raw,
              compactMode: true,
              onTap: () => {
                this.setSubPosFilter(raw);
              },
            })
          }, (raw: string) => `subpos-${raw}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }

    Scroll() {
      Row({ space: 6 }) {
        ForEach(SORTS, (key: string) => {
          McChip({
            label: `${t('按', 'By')} ${this.sortLabel(key)}`,
            active: this.playerSort === key,
            compactMode: true,
            onTap: () => {
              this.setPlayerSort(key);
            },
          })
        }, (key: string) => `sort-${key}`)
      }
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  homeClubCard() {
    Row({ space: 10 }) {
      Image($rawfile(this.s.logoPath(this.s.homeId)))
        .sourceSize({ width: 96, height: 96 })
        .width(46)
        .height(46)
        .objectFit(ImageFit.Contain)
      Column({ space: 3 }) {
        Text(this.s.displayName(this.s.homeId))
          .fontSize(this.tk().sectionTitle)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.homeRankLine())
          .fontSize(10)
          .fontColor(this.p().muted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(t('查看资料', 'View club'))
        .fontSize(11)
        .fontColor(this.p().onAccent)
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .backgroundColor(this.p().accent)
        .borderRadius(12)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
    .onClick(() => {
      this.openEntity(TAB_CLUB, this.s.homeId, false);
    })
  }

  @Builder
  discovery() {
    this.homeClubCard()

    if (this.recentValid().length > 0) {
      this.sectionHead(t('最近查看', 'Recently viewed'), '', () => {
      })
      Scroll() {
        Row({ space: 8 }) {
          ForEach(this.recentValid(), (item: McExploreRecent) => {
            this.recentChip(item)
          }, (item: McExploreRecent) => `recent-${item.kind}-${item.id}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }

    this.sectionHead(t('身价榜 · 球员', 'Top players by value'), t('全部', 'All'), () => {
      this.goTabQuery(TAB_PLAYER, '');
    })
    Column({ space: 6 }) {
      ForEach(this.hotPlayers(), (item: McExplorePlayer) => {
        this.playerRow(item)
      }, (item: McExplorePlayer) => `hot-p-${item.id}`)
    }
    .width('100%')

    this.sectionHead(t('豪门 · 俱乐部', 'Top clubs by value'), t('全部', 'All'), () => {
      this.goTabQuery(TAB_CLUB, '');
    })
    Column({ space: 6 }) {
      ForEach(this.hotClubs(), (item: McExploreClub) => {
        this.clubRow(item)
      }, (item: McExploreClub) => `hot-c-${item.id}`)
    }
    .width('100%')

    this.sectionHead(t('名帅 · 教练', 'Coaches'), t('全部', 'All'), () => {
      this.goTabQuery(TAB_COACH, '');
    })
    Column({ space: 6 }) {
      ForEach(this.hotCoaches(), (item: McExploreCoach) => {
        this.coachRow(item)
      }, (item: McExploreCoach) => `hot-co-${item.id}`)
    }
    .width('100%')
  }

  @Builder
  allResults() {
    if (this.playerResults.length === 0 && this.coachResults.length === 0 && this.clubResults.length === 0) {
      Column({ space: 8 }) {
        McLottie({ lottiePath: 'lottie/bouncing_ball.json', lottieSize: 56 })
        Text(t('没有找到匹配的球员、教练或俱乐部', 'No matching players, coaches or clubs'))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
        Text(t('试试球队名、位置、常用昵称（如“姆总”“魔笛”），或只输入姓名的一部分', 'Try a club, position, nickname (e.g. “KDB”), or part of a name'))
          .fontSize(10.5)
          .fontColor(this.p().muted)
        Row({ space: 8 }) {
          Text(t('浏览全部球员', 'Browse players'))
            .fontSize(11)
            .fontColor(this.p().accent)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .backgroundColor(this.p().accentSoft)
            .borderRadius(12)
            .onClick(() => {
              this.goTabQuery(TAB_PLAYER, '');
            })
          Text(t('浏览俱乐部', 'Browse clubs'))
            .fontSize(11)
            .fontColor(this.p().accent)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
            .backgroundColor(this.p().accentSoft)
            .borderRadius(12)
            .onClick(() => {
              this.goTabQuery(TAB_CLUB, '');
            })
        }
        this.emptySuggestions()
      }
      .width('100%')
      .padding(16)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor(this.s.surface())
      .borderRadius(16)
      .border({ width: 1, color: this.s.edgeColor() })
    } else {
      if (this.playerResults.length > 0) {
        this.allResultHead(TAB_PLAYER)
        Column({ space: 6 }) {
          ForEach(this.playerResults.slice(0, 3), (item: McExplorePlayer) => {
            this.playerRow(item)
          }, (item: McExplorePlayer) => `all-p-${item.id}`)
        }
        .width('100%')
      }
      if (this.coachResults.length > 0) {
        this.allResultHead(TAB_COACH)
        Column({ space: 6 }) {
          ForEach(this.coachResults.slice(0, 3), (item: McExploreCoach) => {
            this.coachRow(item)
          }, (item: McExploreCoach) => `all-co-${item.id}`)
        }
        .width('100%')
      }
      if (this.clubResults.length > 0) {
        this.allResultHead(TAB_CLUB)
        Column({ space: 6 }) {
          ForEach(this.clubResults.slice(0, 3), (item: McExploreClub) => {
            this.clubRow(item)
          }, (item: McExploreClub) => `all-c-${item.id}`)
        }
        .width('100%')
      }
    }
  }

  @Builder
  listHeader(kind: string) {
    Row({ space: 8 }) {
      Text(this.kindTitle(kind))
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().ink)
        .layoutWeight(1)
      Text(`${this.kindCount(kind)} ${t('条结果', 'results')}`)
        .fontSize(10)
        .fontColor(this.p().muted)
    }
    .width('100%')
    .padding({ top: 2, bottom: 2 })
  }

  @Builder
  loadMoreButton(total: number) {
    if (total > this.visibleCount) {
      Text(`${t('显示更多', 'Show more')} · ${t('剩余', 'left')} ${total - this.visibleCount}`)
        .fontSize(11)
        .fontColor(this.p().accent)
        .padding({ top: 8, bottom: 8, left: 14, right: 14 })
        .backgroundColor(this.p().accentSoft)
        .borderRadius(14)
        .onClick(() => {
          this.loadMore();
        })
    }
  }

  @Builder
  emptySuggestions() {
    if (this.suggestedKeywords().length > 0) {
      Column({ space: 6 }) {
        Text(t('试试这些', 'Try these'))
          .fontSize(10.5)
          .fontColor(this.p().muted)
          .width('100%')
        Scroll() {
          Row({ space: 6 }) {
            ForEach(this.suggestedKeywords(), (keyword: string) => {
              Text(keyword)
                .fontSize(11)
                .fontColor(this.p().accent)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor(this.p().accentSoft)
                .borderRadius(12)
                .maxLines(1)
                .onClick(() => {
                  this.goTabQuery(TAB_ALL, keyword);
                })
            }, (keyword: string) => `sug-${keyword}`)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
      }
      .width('100%')
      .padding({ top: 4, bottom: 4 })
    }
  }

  @Builder
  transferRow(tr: McTransfer, title: string, sub: string, onTap: () => void) {
    Row({ space: 8 }) {
      Text(this.transferDirectionText(tr))
        .fontSize(9)
        .fontWeight(FontWeight.Medium)
        .fontColor(tr.direction === 'in' ? this.p().onAccent : this.p().inkSoft)
        .padding({ left: 6, right: 6, top: 2, bottom: 2 })
        .backgroundColor(tr.direction === 'in' ? this.p().accent : this.p().chip)
        .borderRadius(8)
      Column({ space: 2 }) {
        Text(title)
          .fontSize(11.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        Text(sub)
          .fontSize(9.5)
          .fontColor(this.p().muted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Column({ space: 2 }) {
        Text(this.transferFeeText(tr))
          .fontSize(10.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().inkSoft)
          .maxLines(1)
        Text(tr.date ?? '')
          .fontSize(9)
          .fontColor(this.p().muted)
          .maxLines(1)
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding({ left: 8, right: 8, top: 7, bottom: 7 })
    .backgroundColor(this.s.surface())
    .borderRadius(12)
    .border({ width: 1, color: this.s.edgeColor() })
    .onClick(() => {
      onTap();
    })
  }

  @Builder
  playerList() {
        this.listHeader(TAB_PLAYER)
    Column({ space: 6 }) {
      ForEach(this.pagedPlayers(), (item: McExplorePlayer) => {
        this.playerRow(item)
      }, (item: McExplorePlayer) => `pl-${item.id}`)
    }
    .width('100%')
    if (this.playerResults.length === 0) {
      Column({ space: 4 }) {
        Text(t('没有找到球员，换个关键字或筛选条件试试', 'No players found, try another keyword or filter'))
          .fontSize(11)
          .fontColor(this.p().muted)
          .padding({ top: 12, bottom: 4 })
        this.emptySuggestions()
      }
      .width('100%')
      .padding({ bottom: 8 })
    }
    this.loadMoreButton(this.playerResults.length)
  }

  @Builder
  coachList() {
        this.listHeader(TAB_COACH)
    Column({ space: 6 }) {
      ForEach(this.pagedCoaches(), (item: McExploreCoach) => {
        this.coachRow(item)
      }, (item: McExploreCoach) => `col-${item.id}`)
    }
    .width('100%')
    if (this.coachResults.length === 0) {
      Column({ space: 4 }) {
        Text(t('没有找到教练，换个关键字或筛选条件试试', 'No coaches found, try another keyword or filter'))
          .fontSize(11)
          .fontColor(this.p().muted)
          .padding({ top: 12, bottom: 4 })
        this.emptySuggestions()
      }
      .width('100%')
      .padding({ bottom: 8 })
    }
    this.loadMoreButton(this.coachResults.length)
  }

  @Builder
  clubList() {
        this.listHeader(TAB_CLUB)
    Column({ space: 6 }) {
      ForEach(this.pagedClubs(), (item: McExploreClub) => {
        this.clubRow(item)
      }, (item: McExploreClub) => `cl-${item.id}`)
    }
    .width('100%')
    if (this.clubResults.length === 0) {
      Column({ space: 4 }) {
        Text(t('没有找到俱乐部，换个关键字或联赛试试', 'No clubs found, try another keyword or league'))
          .fontSize(11)
          .fontColor(this.p().muted)
          .padding({ top: 12, bottom: 4 })
        this.emptySuggestions()
      }
      .width('100%')
      .padding({ bottom: 8 })
    }
    this.loadMoreButton(this.clubResults.length)
  }

  @Builder
  followList() {
    if (this.favPlayerList().length === 0 && this.favCoachList().length === 0
      && this.followedClubs().length === 0) {
      Text(t('还没有收藏球员、教练或俱乐部，在详情页点「关注」即可收藏',
        'No saved players, coaches or clubs yet. Tap Follow in a profile to save'))
        .fontSize(10.5)
        .fontColor(this.p().muted)
        .width('100%')
        .padding({ top: 4, bottom: 4 })
    }
    if (this.favPlayerList().length > 0) {
      this.followHead(TAB_PLAYER)
      Column({ space: 6 }) {
        ForEach(this.favPlayerList(), (item: McExplorePlayer) => {
          this.playerRow(item)
        }, (item: McExplorePlayer) => `fav-p-${item.id}`)
      }
      .width('100%')
    }
    if (this.favCoachList().length > 0) {
      this.followHead(TAB_COACH)
      Column({ space: 6 }) {
        ForEach(this.favCoachList(), (item: McExploreCoach) => {
          this.coachRow(item)
        }, (item: McExploreCoach) => `fav-co-${item.id}`)
      }
      .width('100%')
    }
    if (this.followedClubs().length > 0) {
      this.followHead(TAB_CLUB)
      Column({ space: 6 }) {
        ForEach(this.followedClubs(), (item: McExploreClub) => {
          this.clubRow(item)
        }, (item: McExploreClub) => `fav-cl-${item.id}`)
      }
      .width('100%')
    }
  }

  @Builder
  statBox(value: string, label: string) {
    Column({ space: 2 }) {
      Text(value)
        .fontSize(this.tk().sectionTitle)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
        .maxLines(1)
      Text(label)
        .fontSize(9)
        .fontColor(this.p().muted)
        .maxLines(1)
    }
    .layoutWeight(1)
    .padding({ top: 8, bottom: 8 })
    .backgroundColor(this.s.surfaceSoft())
    .borderRadius(10)
  }

  @Builder
  infoRow(label: string, value: string) {
    Row({ space: 8 }) {
      Text(label)
        .fontSize(10.5)
        .fontColor(this.p().muted)
        .width(82)
      Text(value)
        .fontSize(11)
        .fontColor(this.p().ink)
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
    .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
  }

  @Builder
  detailHeader() {
    Row({ space: 8 }) {
      if (this.detailStack.length > 0) {
        Text(t('‹ 返回', '‹ Back'))
          .fontSize(12)
          .fontColor(this.p().accent)
          .padding({ left: 4, right: 8, top: 6, bottom: 6 })
          .onClick(() => {
            this.detailBack();
          })
      }
      Text(this.kindLabel(this.detailKind))
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
        .layoutWeight(1)
      Text('×')
        .fontSize(20)
        .fontColor(this.p().muted)
        .padding({ left: 8, right: 8, top: 2, bottom: 6 })
        .constraintSize({ minWidth: 36, minHeight: 36 })
        .textAlign(TextAlign.Center)
        .accessibilityGroup(true)
        .accessibilityText(t('关闭详情', 'Close details'))
        .accessibilityLevel('yes')
        .onClick(() => {
          this.closeDetail();
        })
    }
    .width('100%')
    .padding({ bottom: 6 })
  }

  @Builder
  renameCard() {
    Column({ space: 8 }) {
      TextInput({ text: this.renameDraft, placeholder: t('输入自定义叫法', 'Custom display name') })
        .height(40)
        .fontSize(12)
        .backgroundColor(this.s.surfaceSoft())
        .onChange((value: string) => {
          this.renameDraft = value;
        })
      Row({ space: 8 }) {
        Text(t('恢复默认', 'Reset'))
          .fontSize(11)
          .fontColor(this.p().muted)
          .padding({ left: 8, right: 8, top: 6, bottom: 6 })
          .onClick(() => {
            this.resetRename();
          })
        Blank()
        Text(t('取消', 'Cancel'))
          .fontSize(11)
          .fontColor(this.p().muted)
          .padding({ left: 8, right: 8, top: 6, bottom: 6 })
          .onClick(() => {
            this.renameOpen = false;
          })
        Text(t('保存', 'Save'))
          .fontSize(11)
          .fontColor(this.p().onAccent)
          .padding({ left: 14, right: 14, top: 6, bottom: 6 })
          .backgroundColor(this.p().accent)
          .borderRadius(12)
          .onClick(() => {
            this.saveRename();
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(10)
    .backgroundColor(this.s.surface())
    .borderRadius(14)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  private clubRadarData(): McRadarData {
    const club = this.detailClub();
    if (club === undefined) {
      return { axes: [], note: '', accent: '' };
    }
    return clubRadar(this.s, club.id);
  }

  private clubRadarSig(): string {
    const club = this.detailClub();
    if (club === undefined) {
      return '';
    }
    return `${club.id}|${club.marketValue}|${this.s.dataVersion}|${this.s.liveAtMs}`;
  }

  @Builder
  playerDetail() {
    if (this.detailPlayer() !== undefined) {
      this.playerDetailBody(this.detailPlayer() ?? this.players[0])
    }
  }

  @Builder
  playerDetailBody(item: McExplorePlayer) {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        this.playerAvatar(item, 64)
        Column({ space: 3 }) {
          Text(this.s.playerName(item.id, item.rawName))
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().ink)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (item.subName.length > 0) {
            Text(item.subName)
              .fontSize(10.5)
              .fontColor(this.p().muted)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          Row({ space: 5 }) {
            if (item.clubId.length > 0) {
              Image($rawfile(this.s.logoPath(item.clubId)))
                .sourceSize({ width: 48, height: 48 })
                .width(20)
                .height(20)
                .objectFit(ImageFit.Contain)
              Text(item.clubName)
                .fontSize(11)
                .fontColor(this.p().accent)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
          }
          .onClick(() => {
            if (item.clubId.length > 0) {
              this.openEntity(TAB_CLUB, item.clubId, true);
            }
          })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Column({ space: 2 }) {
          Text(item.value > 0 ? money(item.value) : '—')
            .fontSize(this.tk().sectionTitle)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().accent)
          Text(t('身价', 'Market value'))
            .fontSize(9)
            .fontColor(this.p().muted)
          if (item.value > 0) {
            Text(this.s.cnyText(item.value))
              .fontSize(8)
              .fontColor(this.p().muted)
              .maxLines(1)
          }
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')
      .onClick(() => {
        this.getUIContext().animateTo({ duration: 200, curve: motionCurve() }, () => {
          this.playerHeadExpanded = !this.playerHeadExpanded;
        });
      })

      if (this.playerHeadExpanded) {
        Column({ space: 6 }) {
          Row({ space: 12 }) {
            Text(item.value > 0 ? money(item.value) : '—')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.p().accent)
            if (item.hasSeason) {
              Text(`${item.goals} ${t('球', 'G')} · ${item.assists} ${t('助', 'A')}`)
                .fontSize(11)
                .fontColor(this.p().inkSoft)
            }
            Text(t('再点一下收起', 'Tap to collapse'))
              .fontSize(11)
              .fontColor(this.p().muted)
          }
          .width('100%')
        }
        .width('100%')
        .padding(10)
        .backgroundColor(this.s.surfaceSoft())
        .borderRadius(12)
        .transition(TransitionEffect.OPACITY.animation({ duration: 180, curve: Curve.FastOutSlowIn })
          .combine(TransitionEffect.translate({ y: -6 })
            .animation({ duration: 220, curve: motionCurve() })))
      }

      if (item.hasSeason) {
        Row({ space: 6 }) {
          this.statBox(`${item.appearances}`, t('出场', 'Apps'))
          this.statBox(`${item.goals}`, t('进球', 'Goals'))
          this.statBox(`${item.assists}`, t('助攻', 'Assists'))
          this.statBox(`${item.age > 0 ? item.age : '—'}`, t('年龄', 'Age'))
        }
        .width('100%')

        Column() {
          this.infoRow(t('位置', 'Position'),
            `${posLabel(item.position)}${item.slotName.length > 0 && item.slotName !== posLabel(item.position) ? ` · ${item.slotName}` : ''}`)
          if (item.jersey.length > 0) {
            this.infoRow(t('号码', 'Number'), `#${item.jersey}`)
          }
          this.infoRow(t('惯用脚', 'Foot'), this.footText(item.foot))
          this.infoRow(t('首发', 'Starts'), `${item.starts} ${t('次', 'starts')}`)
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 2, bottom: 2 })
        .backgroundColor(this.s.surface())
        .borderRadius(14)
        .border({ width: 1, color: this.s.edgeColor() })
      } else {
        Column({ space: 4 }) {
          this.infoRow(t('位置', 'Position'), item.position.length > 0 ? posLabel(item.position) : '—')
          Text(t('暂无本季详细数据，仅展示身价与基础资料。', 'Detailed season stats are not available for this player yet.'))
            .fontSize(10)
            .fontColor(this.p().muted)
            .width('100%')
            .padding({ top: 4, bottom: 4 })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 2, bottom: 2 })
        .backgroundColor(this.s.surface())
        .borderRadius(14)
        .border({ width: 1, color: this.s.edgeColor() })
      }

      PlayerInsight({ player: item })

      if (this.renameOpen) {
        this.renameCard()
      }

      Row({ space: 8 }) {
        McActionButton({
          label: this.s.isFavPlayer(item.id) ? t('已关注', 'Following') : t('关注', 'Follow'),
          active: this.s.isFavPlayer(item.id),
          onTap: () => {
            this.s.toggleFavPlayer(item.id);
          },
        })
        McActionButton({
          label: t('改叫法', 'Rename'),
          active: false,
          onTap: () => {
            this.startRename();
          },
        })
        McActionButton({
          label: t('对比', 'Compare'),
          active: false,
          onTap: () => {
            this.openCompare(item.id);
          },
        })
        McActionButton({
          label: t('分享', 'Share'),
          active: false,
          onTap: () => {
            this.shareEntity(TAB_PLAYER, item.id);
          },
        })
      }
      .width('100%')

      if (this.playerTransfers(item).length > 0) {
        this.sectionHead(`${t('转会记录', 'Transfer history')} · ${this.playerTransfers(item).length}`, '', () => {
        })
        Column({ space: 6 }) {
          ForEach(this.playerTransfers(item), (hit: McTransferHit) => {
            this.transferRow(hit.transfer, hit.clubName,
              `${hit.transfer.other_club ?? ''}${(hit.transfer.position ?? '').length > 0 ? ` · ${posLabel(hit.transfer.position ?? '')}` : ''}`,
              () => {
                this.openEntity(TAB_CLUB, hit.clubId, true);
              })
          }, (hit: McTransferHit) =>
            `ptr-${hit.clubId}-${hit.transfer.player_id ?? ''}-${hit.transfer.date ?? ''}`
              + `-${hit.transfer.direction ?? ''}-${hit.transfer.other_club ?? ''}`)
        }
        .width('100%')
      }

      if (this.teammates(item.clubId, item.id).length > 0) {
        this.sectionHead(`${t('同队球员', 'Squad mates')}${item.clubName.length > 0 ? ` · ${item.clubName}` : ''}`,
          t('俱乐部资料', 'Club'), () => {
            if (item.clubId.length > 0) {
              this.openEntity(TAB_CLUB, item.clubId, true);
            }
          })
        Column({ space: 6 }) {
          ForEach(this.teammates(item.clubId, item.id), (mate: McExplorePlayer) => {
            this.playerRow(mate)
          }, (mate: McExplorePlayer) => `mate-${mate.id}`)
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  coachDetail() {
    if (this.detailCoach() !== undefined) {
      this.coachDetailBody(this.detailCoach() ?? this.coaches[0])
    }
  }

  @Builder
  coachDetailBody(item: McExploreCoach) {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Text(this.initials(this.s.coachName(item.id, item.rawName)))
          .width(64)
          .height(64)
          .borderRadius(32)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().accent)
          .backgroundColor(this.p().accentSoft)
          .textAlign(TextAlign.Center)
        Column({ space: 3 }) {
          Text(this.s.coachName(item.id, item.rawName))
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().ink)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (item.subName.length > 0) {
            Text(item.subName)
              .fontSize(10.5)
              .fontColor(this.p().muted)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          Text(item.since.length > 0 ? `${t('执教自', 'In charge since')} ${item.since}` : t('上任时间待补充', 'Tenure n/a'))
            .fontSize(10.5)
            .fontColor(this.p().inkSoft)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')

      Row({ space: 10 }) {
        if (item.clubId.length > 0) {
          Image($rawfile(this.s.logoPath(item.clubId)))
            .sourceSize({ width: 72, height: 72 })
            .width(38)
            .height(38)
            .objectFit(ImageFit.Contain)
        }
        Column({ space: 2 }) {
          Text(item.clubName)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().ink)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(`${compLabel(item.league)}${this.clubProfile(item.clubId).stadium !== undefined ? ` · ${this.s.stadiumName(this.clubProfile(item.clubId).stadium ?? '')}` : ''}`)
            .fontSize(10)
            .fontColor(this.p().muted)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('›')
          .fontSize(20)
          .fontColor(this.p().muted)
      }
      .width('100%')
      .padding(12)
      .backgroundColor(this.s.surface())
      .borderRadius(14)
      .border({ width: 1, color: this.s.edgeColor() })
      .onClick(() => {
        if (item.clubId.length > 0) {
          this.openEntity(TAB_CLUB, item.clubId, true);
        }
      })

      Row({ space: 6 }) {
        this.statBox(item.clubValue > 0 ? money(item.clubValue) : '—', t('球队身价', 'Squad value'))
        this.statBox(this.ageText(this.clubProfile(item.clubId).squad?.averageAge ?? 0), t('平均年龄', 'Avg age'))
        this.statBox(`${this.clubProfile(item.clubId).squad?.size ?? 0}`, t('阵容人数', 'Squad'))
        this.statBox(`${this.honorsCount(item.clubId)}`, t('荣誉次数', 'Trophies'))
      }
      .width('100%')

      if (this.clubHonors(item.clubId).length > 0) {
        this.sectionHead(t('俱乐部荣誉', 'Club honours'), '', () => {
        })
        Column() {
          ForEach(this.clubHonors(item.clubId).slice(0, 4), (honor: McHonor) => {
            Row({ space: 8 }) {
              Text(honor.title ?? '')
                .fontSize(10.5)
                .fontColor(this.p().ink)
                .layoutWeight(1)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(`${honor.count ?? 0}×`)
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.p().accent)
            }
            .width('100%')
            .padding({ top: 6, bottom: 6 })
            .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
          }, (honor: McHonor) => `ch-${honor.title ?? ''}`)
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 2, bottom: 2 })
        .backgroundColor(this.s.surface())
        .borderRadius(14)
        .border({ width: 1, color: this.s.edgeColor() })
      }

      Row({ space: 8 }) {
        McActionButton({
          label: this.s.isFavCoach(item.id) ? t('已关注', 'Following') : t('关注', 'Follow'),
          active: this.s.isFavCoach(item.id),
          onTap: () => {
            this.s.toggleFavCoach(item.id);
          },
        })
        McActionButton({
          label: t('分享', 'Share'),
          active: false,
          onTap: () => {
            this.shareEntity(TAB_COACH, item.id);
          },
        })
      }
      .width('100%')

      if (this.clubTopPlayers(item.clubId).length > 0) {
        this.sectionHead(t('队内身价前列', 'Top squad players'), '', () => {
        })
        Column({ space: 6 }) {
          ForEach(this.clubTopPlayers(item.clubId), (player: McExplorePlayer) => {
            this.playerRow(player)
          }, (player: McExplorePlayer) => `cp-${player.id}`)
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  compareRow(label: string, clubValue: string, homeValue: string) {
    Row({ space: 6 }) {
      Text(label)
        .fontSize(10.5)
        .fontColor(this.p().muted)
        .width(72)
      Text(clubValue)
        .fontSize(11.5)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().ink)
        .layoutWeight(1)
        .textAlign(TextAlign.End)
      Text(homeValue)
        .fontSize(11.5)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().inkSoft)
        .layoutWeight(1)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
    .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
  }

  @Builder
  clubDetail() {
    if (this.detailClub() !== undefined) {
      this.clubDetailBody(this.detailClub() ?? this.clubs[0])
    }
  }

  @Builder
  clubDetailBody(item: McExploreClub) {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Image($rawfile(item.logo))
          .sourceSize({ width: 96, height: 96 })
          .width(64)
          .height(64)
          .objectFit(ImageFit.Contain)
        Column({ space: 3 }) {
          Text(item.name)
            .fontSize(19)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().ink)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (item.officialName.length > 0 && item.officialName !== item.name) {
            Text(item.officialName)
              .fontSize(10.5)
              .fontColor(this.p().muted)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          Text(`${compLabel(item.league)}${item.city.length > 0 ? ` · ${item.city}` : ''}${item.country.length > 0 ? ` · ${item.country}` : ''}`)
            .fontSize(10.5)
            .fontColor(this.p().inkSoft)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')

      Row({ space: 6 }) {
        this.statBox(item.marketValue > 0 ? money(item.marketValue) : '—', t('球队身价', 'Squad value'))
        this.statBox(this.ageText(item.avgAge), t('平均年龄', 'Avg age'))
        this.statBox(`${item.squadSize}`, t('阵容人数', 'Squad'))
        this.statBox(this.capacityText(this.clubProfile(item.id).capacity ?? 0), t('主场容量', 'Capacity'))
      }
      .width('100%')

      Column() {
        if (item.stadium.length > 0) {
          this.infoRow(t('主场', 'Stadium'), item.stadium)
        }
        if (this.clubCoachId(item.id).length > 0) {
          Row({ space: 8 }) {
            Text(t('主教练', 'Coach'))
              .fontSize(10.5)
              .fontColor(this.p().muted)
              .width(82)
            Text(this.clubCoachDisplay(item.id))
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().accent)
              .layoutWeight(1)
              .textAlign(TextAlign.End)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          .padding({ top: 7, bottom: 7 })
          .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
          .onClick(() => {
            this.openEntity(TAB_COACH, this.clubCoachId(item.id), true);
          })
        }
        this.infoRow(t('国家/地区', 'Country'), item.country.length > 0 ? item.country : '—')
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 2, bottom: 2 })
      .backgroundColor(this.s.surface())
      .borderRadius(14)
      .border({ width: 1, color: this.s.edgeColor() })

      Column({ space: 8 }) {
        Row() {
          Text(t('俱乐部六维画像', 'Club radar'))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().ink)
          Blank()
          Text(compLabel(item.league))
            .fontSize(9)
            .fontColor(this.p().muted)
        }
        .width('100%')
        RadarChart({ radar: this.clubRadarData(), signature: this.clubRadarSig() })
      }
      .width('100%')
      .padding(12)
      .backgroundColor(this.s.surfaceSoft())
      .borderRadius(14)
      .border({ width: 1, color: this.p().line })

      if (item.id !== this.s.homeId && this.homeClub() !== undefined) {
        this.sectionHead(t('与主队对比', 'Compared with your club'), '', () => {
        })
        Column() {
          Row({ space: 6 }) {
            Text('')
              .width(72)
            Text(item.name)
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().accent)
              .layoutWeight(1)
              .textAlign(TextAlign.End)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(this.s.displayName(this.s.homeId))
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().inkSoft)
              .layoutWeight(1)
              .textAlign(TextAlign.End)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          .padding({ top: 4, bottom: 6 })

          this.compareRow(t('球队身价', 'Squad value'),
            item.marketValue > 0 ? money(item.marketValue) : '—',
            (this.homeClub()?.marketValue ?? 0) > 0 ? money(this.homeClub()?.marketValue ?? 0) : '—')
          this.compareRow(t('平均年龄', 'Avg age'), this.ageText(item.avgAge),
            this.ageText(this.homeClub()?.avgAge ?? 0))
          this.compareRow(t('阵容人数', 'Squad size'), `${item.squadSize}`,
            `${this.homeClub()?.squadSize ?? 0}`)
          this.compareRow(t('荣誉次数', 'Trophies'), `${this.honorsCount(item.id)}`,
            `${this.honorsCount(this.s.homeId)}`)
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 2, bottom: 2 })
        .backgroundColor(this.s.surface())
        .borderRadius(14)
        .border({ width: 1, color: this.s.edgeColor() })
      }

      if (this.meetings(item.id).length > 0) {
        this.sectionHead(t('与主队交手', 'Meetings with your club'), '', () => {
        })
        Column({ space: 6 }) {
          ForEach(this.meetings(item.id), (m: McMatch) => {
            Row({ space: 8 }) {
              Column({ space: 2 }) {
                Text(this.meetingTime(m))
                  .fontSize(9.5)
                  .fontColor(this.p().muted)
                  .maxLines(1)
                Text(this.meetingLine(m))
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.p().ink)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Text((m.is_past ?? false) ? t('已结束', 'FT') : t('赛程', 'Fixture'))
                .fontSize(10)
                .fontColor(this.p().accent)
              Text('›')
                .fontSize(18)
                .fontColor(this.p().muted)
            }
            .width('100%')
            .padding({ left: 10, right: 10, top: 8, bottom: 8 })
            .backgroundColor(this.s.surface())
            .borderRadius(12)
            .border({ width: 1, color: this.s.edgeColor() })
            .onClick(() => {
              this.openMatch(m);
            })
          }, (m: McMatch) => `meet-${m.id ?? ''}`)
        }
        .width('100%')
      }

      if (this.clubTransfers(item.id).length > 0) {
        this.sectionHead(`${t('转会动态', 'Transfers')} · ${this.clubTransfers(item.id).length}`,
          this.clubTransfersOpen ? t('收起', 'Less') : t('展开', 'More'), () => {
            this.clubTransfersOpen = !this.clubTransfersOpen;
          })
        Column({ space: 6 }) {
          ForEach(this.clubTransfersOpen ? this.clubTransfers(item.id) : this.clubTransfers(item.id).slice(0, 5),
            (tr: McTransfer) => {
              this.transferRow(tr, this.transferPlayerName(tr),
                `${tr.other_club ?? ''}${(tr.position ?? '').length > 0 ? ` · ${posLabel(tr.position ?? '')}` : ''}`,
                () => {
                  const pid = tr.player_id ?? '';
                  if (pid.length > 0 && this.playerMap.has(pid)) {
                    this.openEntity(TAB_PLAYER, pid, true);
                  }
                })
            },
            (tr: McTransfer) => `ctr-${tr.player_id ?? ''}-${tr.direction ?? ''}-${tr.date ?? ''}-${tr.other_club ?? ''}`)
        }
        .width('100%')
      }

      if (this.clubHonors(item.id).length > 0) {
        this.sectionHead(`${t('荣誉室', 'Honours')} · ${this.clubHonors(item.id).length}`,
          this.honorsOpen ? t('收起', 'Less') : t('展开', 'More'), () => {
            this.honorsOpen = !this.honorsOpen;
          })
        Column() {
          ForEach(this.honorsOpen ? this.clubHonors(item.id) : this.clubHonors(item.id).slice(0, 4),
            (honor: McHonor) => {
              Row({ space: 8 }) {
                Column({ space: 2 }) {
                  Text(honor.title ?? '')
                    .fontSize(11)
                    .fontColor(this.p().ink)
                    .maxLines(2)
                  if ((honor.years ?? []).length > 0) {
                    Text((honor.years ?? []).slice(0, 4).join(' · '))
                      .fontSize(9)
                      .fontColor(this.p().muted)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Text(`${honor.count ?? 0}`)
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.p().accent)
              }
              .width('100%')
              .padding({ top: 7, bottom: 7 })
              .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
            }, (honor: McHonor) => `honor-${honor.title ?? ''}`)
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 2, bottom: 2 })
        .backgroundColor(this.s.surface())
        .borderRadius(14)
        .border({ width: 1, color: this.s.edgeColor() })
      }

      Row({ space: 8 }) {
        if (item.id === this.s.homeId) {
          McActionButton({
            label: t('我的主队', 'Your club'),
            active: true,
            onTap: () => {
            },
          })
        } else {
          McActionButton({
            label: this.s.clubFollowed(item.id) ? t('已关注', 'Following') : t('关注', 'Follow'),
            active: this.s.clubFollowed(item.id),
            onTap: () => {
              this.s.toggleClubFollow(item.id);
            },
          })
        }
        McActionButton({
          label: t('分享', 'Share'),
          active: false,
          onTap: () => {
            this.shareEntity(TAB_CLUB, item.id);
          },
        })
      }
      .width('100%')

      if (this.clubTopPlayers(item.id).length > 0) {
        this.sectionHead(t('队内身价前列', 'Top squad players'), '', () => {
        })
        Column({ space: 6 }) {
          ForEach(this.clubTopPlayers(item.id), (player: McExplorePlayer) => {
            this.playerRow(player)
          }, (player: McExplorePlayer) => `clp-${player.id}`)
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  private compareText(isBase: boolean, stat: string): string {
    if (stat === 'position') {
      return this.sidePositionText(isBase);
    }
    if (stat === 'foot') {
      return this.sideFootText(isBase);
    }
    if (stat === 'number') {
      return this.sideJerseyText(isBase);
    }
    if (stat === 'club') {
      return this.sideClubText(isBase);
    }
    return this.sideStatText(isBase, stat);
  }

  private compareBetter(isBase: boolean, stat: string, mode: string): boolean {
    if (mode === 'high') {
      if (isBase) {
        return this.betterHigh(this.sideStatNum(true, stat), this.sideStatNum(false, stat));
      }
      return this.betterHigh(this.sideStatNum(false, stat), this.sideStatNum(true, stat));
    }
    if (mode === 'low') {
      if (isBase) {
        return this.betterLow(this.sideStatNum(true, stat), this.sideStatNum(false, stat));
      }
      return this.betterLow(this.sideStatNum(false, stat), this.sideStatNum(true, stat));
    }
    return false;
  }

  @Builder
  compareStatRow(label: string, stat: string, mode: string) {
    Row({ space: 6 }) {
      Text(this.compareText(true, stat))
        .fontSize(11.5)
        .fontWeight(this.compareBetter(true, stat, mode) ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(this.compareBetter(true, stat, mode) ? this.p().accent : this.p().ink)
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(label)
        .fontSize(9.5)
        .fontColor(this.p().muted)
        .width(72)
        .textAlign(TextAlign.Center)
        .maxLines(1)
      Text(this.compareText(false, stat))
        .fontSize(11.5)
        .fontWeight(this.compareBetter(false, stat, mode) ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(this.compareBetter(false, stat, mode) ? this.p().accent : this.p().ink)
        .layoutWeight(1)
        .textAlign(TextAlign.Start)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
    .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
  }

  private sidePlayer(isBase: boolean): McExplorePlayer {
    if (isBase) {
      return this.compareBase() ?? this.players[0];
    }
    return this.compareOther() ?? this.players[0];
  }

  private sideStatNum(isBase: boolean, stat: string): number {
    const p = this.sidePlayer(isBase);
    if (stat === 'value') {
      return p.value;
    }
    if (stat === 'age') {
      return p.age;
    }
    if (!p.hasSeason) {
      return 0;
    }
    if (stat === 'apps') {
      return p.appearances;
    }
    if (stat === 'goals') {
      return p.goals;
    }
    if (stat === 'assists') {
      return p.assists;
    }
    if (stat === 'starts') {
      return p.starts;
    }
    return 0;
  }

  private sideStatText(isBase: boolean, stat: string): string {
    const p = this.sidePlayer(isBase);
    if (stat === 'value') {
      return p.value > 0 ? money(p.value) : '—';
    }
    if (stat === 'age') {
      return p.age > 0 ? `${p.age}` : '—';
    }
    if (!p.hasSeason) {
      return '—';
    }
    if (stat === 'apps') {
      return `${p.appearances}`;
    }
    if (stat === 'goals') {
      return `${p.goals}`;
    }
    if (stat === 'assists') {
      return `${p.assists}`;
    }
    if (stat === 'starts') {
      return `${p.starts}`;
    }
    return '—';
  }

  private sidePositionText(isBase: boolean): string {
    const p = this.sidePlayer(isBase);
    return p.position.length > 0 ? posLabel(p.position) : '—';
  }

  private sideFootText(isBase: boolean): string {
    const p = this.sidePlayer(isBase);
    return p.foot.length > 0 ? this.footText(p.foot) : '—';
  }

  private sideJerseyText(isBase: boolean): string {
    const p = this.sidePlayer(isBase);
    return p.jersey.length > 0 ? `#${p.jersey}` : '—';
  }

  private sideClubText(isBase: boolean): string {
    const p = this.sidePlayer(isBase);
    return p.clubName.length > 0 ? p.clubName : '—';
  }

  @Builder
  compareAvatar(isBase: boolean) {
    Stack({ alignContent: Alignment.Center }) {
      if (this.sidePlayer(isBase).photoId.length > 0
        && this.s.photoUrl(this.sidePlayer(isBase).photoId).length > 0) {
        Image(this.s.photoUrl(this.sidePlayer(isBase).photoId))
          .sourceSize({ width: 96, height: 96 })
          .width(52)
          .height(52)
          .borderRadius(26)
          .objectFit(ImageFit.Cover)
      } else if (this.sidePlayer(isBase).image.length > 0) {
        Image(this.sidePlayer(isBase).image)
          .width(52)
          .height(52)
          .borderRadius(26)
          .objectFit(ImageFit.Cover)
          .backgroundColor(this.p().accentSoft)
      } else {
        Text(this.initials(this.s.playerName(this.sidePlayer(isBase).id, this.sidePlayer(isBase).rawName)))
          .width(52)
          .height(52)
          .borderRadius(26)
          .fontSize(21)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().accent)
          .backgroundColor(this.p().accentSoft)
          .textAlign(TextAlign.Center)
      }
    }
    .width(52)
    .height(52)
  }

  @Builder
  compareSide(isBase: boolean) {
    Column({ space: 3 }) {
      this.compareAvatar(isBase)
      Text(this.s.playerName(this.sidePlayer(isBase).id, this.sidePlayer(isBase).rawName))
        .fontSize(12.5)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
        .textAlign(TextAlign.Center)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.sideClubText(isBase))
        .fontSize(9.5)
        .fontColor(this.p().inkSoft)
        .textAlign(TextAlign.Center)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      if (this.sidePlayer(isBase).position.length > 0) {
        Text(this.sidePositionText(isBase))
          .fontSize(8.5)
          .fontColor(this.p().accent)
          .padding({ left: 6, right: 6, top: 1, bottom: 1 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(6)
          .maxLines(1)
      }
    }
    .layoutWeight(1)
    .padding({ left: 4, right: 4, top: 8, bottom: 8 })
    .backgroundColor(this.s.surface())
    .borderRadius(14)
    .border({ width: 1, color: isBase ? this.p().accent : this.s.edgeColor() })
  }

  @Builder
  comparePlaceholder() {
    Column({ space: 6 }) {
      Text('?')
        .width(52)
        .height(52)
        .borderRadius(26)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().muted)
        .backgroundColor(this.s.surfaceSoft())
        .textAlign(TextAlign.Center)
      Text(t('选择对手', 'Pick a rival'))
        .fontSize(10.5)
        .fontColor(this.p().muted)
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .padding({ top: 8, bottom: 8 })
    .backgroundColor(this.s.surface())
    .borderRadius(14)
    .border({ width: 1, color: this.s.edgeColor(), style: BorderStyle.Dashed })
    .onClick(() => {
      this.comparePickQuery = '';
      this.comparePickOpen = true;
    })
  }

  @Builder
  comparePickRow(item: McExplorePlayer) {
    Row({ space: 8 }) {
      this.playerAvatar(item, 34)
      Column({ space: 2 }) {
        Text(this.s.playerName(item.id, item.rawName))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        Text(`${item.clubName}${item.position.length > 0 ? ` · ${posLabel(item.position)}` : ''}`)
          .fontSize(9.5)
          .fontColor(this.p().muted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(item.value > 0 ? money(item.value) : '—')
        .fontSize(11)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().accent)
        .maxLines(1)
    }
    .width('100%')
    .padding({ left: 8, right: 8, top: 6, bottom: 6 })
    .backgroundColor(this.s.surface())
    .borderRadius(12)
    .border({ width: 1, color: this.s.edgeColor() })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .onClick(() => {
      this.selectComparePlayer(item.id);
    })
  }

  @Builder
  comparePicker() {
    Column({ space: 8 }) {
      Row({ space: 6 }) {
        TextInput({ text: this.comparePickQuery, placeholder: t('搜球员姓名或俱乐部', 'Search player or club') })
          .layoutWeight(1)
          .height(38)
          .fontSize(12)
          .backgroundColor(this.s.surface())
          .onChange((value: string) => {
            this.comparePickChange(value);
          })
        Text(t('取消', 'Cancel'))
          .fontSize(11)
          .fontColor(this.p().muted)
          .padding({ left: 8, right: 8, top: 6, bottom: 6 })
          .onClick(() => {
            this.comparePickOpen = false;
          })
      }
      .width('100%')

      Text(this.compareCandidates().length > 0
        ? t('优先显示同位置球员', 'Same position shown first')
        : t('没有找到可对比的球员', 'No players to compare'))
        .fontSize(9.5)
        .fontColor(this.p().muted)
        .width('100%')

      Column({ space: 6 }) {
        ForEach(this.compareCandidates(), (item: McExplorePlayer) => {
          this.comparePickRow(item)
        }, (item: McExplorePlayer) => `cmp-pick-${item.id}`)
      }
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  compareRadarCard() {
    if (this.compareBase() !== undefined && this.compareOther() !== undefined) {
      Column({ space: 8 }) {
        Row({ space: 6 }) {
          Text(t('六维雷达对比', 'Radar comparison'))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().ink)
          Blank()
          McChip({
            label: t('叠加', 'Overlay'),
            active: this.compareRadarMode === 'overlay',
            compactMode: true,
            onTap: () => {
              this.compareRadarMode = 'overlay';
            },
          })
          McChip({
            label: t('差值', 'Delta'),
            active: this.compareRadarMode === 'diff',
            compactMode: true,
            onTap: () => {
              this.compareRadarMode = 'diff';
            },
          })
        }
        .width('100%')
        if ((this.compareBase()?.hasSeason ?? false) && (this.compareOther()?.hasSeason ?? false)) {
          RadarCompareChart({
            radarA: this.compareRadarFor(true),
            radarB: this.compareRadarFor(false),
            labelA: this.compareRadarLabel(true),
            labelB: this.compareRadarLabel(false),
            mode: this.compareRadarMode,
            signature: this.compareRadarSignature(),
          })
        } else {
          Text(t('至少一名球员暂无本赛季数据，无法生成雷达叠加图。',
            'At least one player has no season stats, so the radar overlay is unavailable.'))
            .fontSize(10)
            .fontColor(this.p().muted)
            .width('100%')
            .padding({ top: 6, bottom: 6 })
        }
      }
      .width('100%')
      .padding(12)
      .backgroundColor(this.s.surfaceSoft())
      .borderRadius(14)
      .border({ width: 1, color: this.p().line })
    }
  }

  @Builder
  compareStats() {
    if (this.compareBase() !== undefined && this.compareOther() !== undefined) {
      Column() {
        this.compareStatRow(t('身价', 'Value'), 'value', 'high')
        this.compareStatRow(t('年龄', 'Age'), 'age', 'low')
        this.compareStatRow(t('出场', 'Apps'), 'apps', 'high')
        this.compareStatRow(t('进球', 'Goals'), 'goals', 'high')
        this.compareStatRow(t('助攻', 'Assists'), 'assists', 'high')
        this.compareStatRow(t('首发', 'Starts'), 'starts', 'high')
        this.compareStatRow(t('位置', 'Position'), 'position', 'none')
        this.compareStatRow(t('惯用脚', 'Foot'), 'foot', 'none')
        this.compareStatRow(t('号码', 'Number'), 'number', 'none')
        this.compareStatRow(t('俱乐部', 'Club'), 'club', 'none')
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 2, bottom: 2 })
      .backgroundColor(this.s.surface())
      .borderRadius(14)
      .border({ width: 1, color: this.s.edgeColor() })
    }
  }

  @Builder
  compareDetail() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text(t('‹ 返回', '‹ Back'))
          .fontSize(12)
          .fontColor(this.p().accent)
          .padding({ left: 4, right: 8, top: 6, bottom: 6 })
          .onClick(() => {
            this.closeCompare();
          })
        Text(t('球员对比', 'Player comparison'))
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().ink)
          .layoutWeight(1)
        Text('×')
          .fontSize(20)
          .fontColor(this.p().muted)
          .padding({ left: 8, right: 8, top: 2, bottom: 6 })
          .constraintSize({ minWidth: 36, minHeight: 36 })
          .textAlign(TextAlign.Center)
          .accessibilityGroup(true)
          .accessibilityText(t('关闭详情', 'Close details'))
          .accessibilityLevel('yes')
          .onClick(() => {
            this.closeDetail();
          })
      }
      .width('100%')
      .padding({ bottom: 6 })

      Scroll() {
        Column({ space: 10 }) {
          if (this.compareBase() !== undefined) {
            Row({ space: 8 }) {
              this.compareSide(true)
              Text('VS')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.p().muted)
              if (this.compareOther() !== undefined) {
                this.compareSide(false)
              } else {
                this.comparePlaceholder()
              }
            }
            .width('100%')

            if (this.comparePickOpen) {
              this.comparePicker()
            } else if (this.compareOther() !== undefined) {
              Row({ space: 8 }) {
                McActionButton({
                  label: t('换人', 'Change'),
                  active: false,
                  onTap: () => {
                    this.comparePickQuery = '';
                    this.comparePickOpen = true;
                  },
                })
                McActionButton({
                  label: t('交换', 'Swap'),
                  active: false,
                  onTap: () => {
                    this.swapCompare();
                  },
                })
                McActionButton({
                  label: t('分享对比', 'Share'),
                  active: false,
                  onTap: () => {
                    this.shareCompare();
                  },
                })
              }
              .width('100%')
              this.compareRadarCard()
              this.compareStats()
            } else {
              McActionButton({
                label: t('选择对比球员', 'Pick a player'),
                active: true,
                onTap: () => {
                  this.comparePickQuery = '';
                  this.comparePickOpen = true;
                },
              })
            }
          }
          Blank().height(12)
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 12 })
      }
      .scrollBar(BarState.Off)
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 12 })
    .backgroundColor(this.p().bg)
  }

  @Builder
  detailSheet() {
    if (this.compareOpen) {
      ForEach([`${this.compareBaseId}|${this.compareOtherId}|${this.comparePickOpen}`], (compareKey: string) => {
        this.compareDetail()
      }, (compareKey: string) => compareKey)
    } else {
      Column({ space: 8 }) {
        this.detailHeader()
        Scroll(this.detailScroller) {
          Column({ space: 10 }) {
            ForEach([`${this.detailKind}:${this.detailId}`], (entityKey: string) => {
              Column({ space: 10 }) {
                if (this.detailKind === TAB_PLAYER) {
                  this.playerDetail()
                } else if (this.detailKind === TAB_COACH) {
                  this.coachDetail()
                } else if (this.detailKind === TAB_CLUB) {
                  this.clubDetail()
                }
                Blank().height(12)
              }
              .width('100%')
            }, (entityKey: string) => entityKey)
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 12 })
        }
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .padding({ left: 16, right: 16, top: 12 })
      .backgroundColor(this.p().bg)
    }
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Refresh({ refreshing: $$this.pulling }) {
      Scroll(this.exploreScroller) {
        Column({ space: 10 }) {
          Column({ space: 3 }) {
            Text(t('探索', 'Explore'))
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.p().ink)
            Text(this.totalLine())
              .fontSize(10)
              .fontColor(this.p().muted)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          DataStatusBar()
          FirstHint({ hintId: 'explore', text: t('提示：长按或点击行尾「⋯」可关注、复制名字、分享；球员对比支持雷达叠加', 'Tip: long-press or tap "⋯" to follow, copy or share; comparisons include a radar overlay') })

          this.searchBox()
          this.tabRow()
          if (this.hasActiveFilters()) {
            Row({ space: 6 }) {
              Text(t('已启用筛选', 'Filters active'))
                .fontSize(10)
                .fontColor(this.p().muted)
              Blank()
              Text(t('重置筛选', 'Reset filters'))
                .fontSize(10.5)
                .fontColor(this.p().accent)
                .padding({ left: 8, right: 8, top: 6, bottom: 6 })
                .constraintSize({ minHeight: 32 })
                .backgroundColor(this.p().accentSoft)
                .borderRadius(10)
                .onClick(() => {
                  this.resetFilters();
                })
            }
            .width('100%')
          }

          if (this.query.length === 0 && this.tab !== TAB_FOLLOW) {
            this.searchHints()
          }
          if (this.fuzzyActive && this.tab !== TAB_FOLLOW && this.query.trim().length > 0) {
            Text(t('已按模糊匹配显示', 'Showing fuzzy matches'))
              .fontSize(11)
              .fontColor(this.p().accent)
              .width('100%')
              .padding({ left: 2, right: 2 })
          }

          if (this.tab === TAB_PLAYER) {
            this.playerFilters()
            this.leagueChips()
            this.playerList()
          } else if (this.tab === TAB_CLUB) {
            this.leagueChips()
            this.clubList()
          } else if (this.tab === TAB_COACH) {
            this.leagueChips()
            this.coachList()
          } else if (this.tab === TAB_FOLLOW) {
            this.followList()
          } else if (this.query.trim().length > 0) {
            this.allResults()
          } else {
            this.discovery()
          }
          Blank().height(16)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12 + this.s.contentTop, bottom: 12 + this.s.contentBottom })
      }
      .scrollBar(scrollBarState(this.s.layout))
      .onDidScroll((xOffset: number, yOffset: number, state: ScrollState) => {
        if (Math.abs(xOffset) + Math.abs(yOffset) > 0.3) {
          this.s.noteScrollStart();
        }
        this.s.exploreScroll = this.exploreScroller.currentOffset().yOffset;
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

      if (this.rowMenuOpen) {
        this.rowMenuOverlay()
      }
    }
    .width('100%')
    .height('100%')
    .bindSheet($$this.detailOpen, this.detailSheet(), {
      height: SheetSize.MEDIUM,
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      dragBar: true,
      showClose: false,
      backgroundColor: this.s.surface(),
      preferType: SheetType.BOTTOM,
    })
  }
}
