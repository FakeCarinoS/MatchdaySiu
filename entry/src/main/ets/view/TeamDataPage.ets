import { McExplorePlayer, McLeader, McPlayer, McTeamStanding, McTransfer } from '../model/Types';
import { AppStore, store } from '../model/Store';
import { compLabel, money, posLabel, t, teamName, transferTypeLabel } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { McVisualTokens, visualTokens } from '../common/VisualTokens';
import { isExpanded, scrollBarState } from '../common/Responsive';
import { McChip } from '../common/McChip';
import { ClubHero } from '../view/ClubHero';
import { PlayerCard } from './PlayerCard';
import { PlayerInsight } from './PlayerInsight';
import { PlayerRenamePanel } from './PlayerRenamePanel';
import { FirstHint } from '../common/FirstHint';

const POSITION_GROUPS: string[] = ['fw', 'mf', 'df', 'gk'];

@ComponentV2
export struct TeamDataPage {
  @Local s: AppStore = store();
  @Local category: string = 'goals';
  @Local showAllIn: boolean = false;
  @Local showAllOut: boolean = false;
  @Local cardOpen: boolean = false;
  @Local renameMode: boolean = false;
  @Local sheetMode: string = 'card';
  @Local openGroup: string = '';
  @Local insightPlayer: McExplorePlayer = {
    id: '', rawName: '', name: '', subName: '', clubId: '', clubName: '', league: '',
    position: '', positionGroup: '', value: 0, image: '', photoId: '', hasSeason: false,
    jersey: '', age: 0, foot: '', appearances: 0, goals: 0, assists: 0, starts: 0, slotName: '',
  };
  @Local picked: McPlayer = {};
  private clubCacheKey: string = '';
  private clubCacheList: McExplorePlayer[] = [];
  private renameTapAt: number = 0;

  @Monitor('s.homeId')
  onHomeChanged(): void {
    this.openGroup = '';
    this.cardOpen = false;
    this.insightPlayer = {
      id: '', rawName: '', name: '', subName: '', clubId: '', clubName: '', league: '',
      position: '', positionGroup: '', value: 0, image: '', photoId: '', hasSeason: false,
      jersey: '', age: 0, foot: '', appearances: 0, goals: 0, assists: 0, starts: 0, slotName: '',
    };
  }

  private openInsight(item: McExplorePlayer): void {
    this.insightPlayer = item;
    this.renameMode = false;
    this.sheetMode = 'insight';
    this.cardOpen = true;
  }

  private groupLabel(group: string): string {
    if (group === 'fw') {
      return t('前锋', 'Forwards');
    }
    if (group === 'mf') {
      return t('中场', 'Midfielders');
    }
    if (group === 'df') {
      return t('后卫', 'Defenders');
    }
    return t('门将', 'Goalkeepers');
  }

  private clubPlayers(): McExplorePlayer[] {
    const key = `${this.s.homeId}|${this.s.dataVersion}|${this.s.lang}|${JSON.stringify(this.s.customNames)}`;
    if (key === this.clubCacheKey) {
      return this.clubCacheList;
    }
    this.clubCacheKey = key;
    const all = this.s.explorePlayers();
    const out: McExplorePlayer[] = [];
    for (let i = 0; i < all.length; i++) {
      if (all[i].clubId === this.s.homeId) {
        out.push(all[i]);
      }
    }
    out.sort((a: McExplorePlayer, b: McExplorePlayer): number => {
      const na = Number.parseInt(a.jersey, 10);
      const nb = Number.parseInt(b.jersey, 10);
      const va = Number.isNaN(na) ? 999 : na;
      const vb = Number.isNaN(nb) ? 999 : nb;
      if (va !== vb) {
        return va - vb;
      }
      return a.name.localeCompare(b.name);
    });
    this.clubCacheList = out;
    return out;
  }

  private groupPlayers(group: string): McExplorePlayer[] {
    const all = this.clubPlayers();
    const out: McExplorePlayer[] = [];
    for (let i = 0; i < all.length; i++) {
      if (all[i].positionGroup === group) {
        out.push(all[i]);
      }
    }
    return out;
  }

  private playerPhoto(item: McExplorePlayer): string {
    const url = this.s.photoUrl(item.photoId);
    if (url.length > 0) {
      return url;
    }
    return item.image;
  }

  private openLeader(item: McLeader): void {
    this.sheetMode = 'card';
    this.picked = {
      id: item.id ?? '',
      name: item.name ?? '',
      jersey: item.jersey ?? '',
      position_name: item.position_name ?? '',
      photo_id: item.photo_id ?? '',
    };
    this.cardOpen = true;
  }

  private openTransfer(item: McTransfer): void {
    this.sheetMode = 'card';
    this.picked = {
      id: item.player_id ?? item.player ?? '',
      name: item.player ?? '',
      position_name: item.position ?? '',
      age: item.age,
    };
    this.cardOpen = true;
  }

  private openLeaderRename(item: McLeader): void {
    this.sheetMode = 'card';
    this.picked = {
      id: item.id ?? '',
      name: item.name ?? '',
      jersey: item.jersey ?? '',
      position_name: item.position_name ?? '',
      photo_id: item.photo_id ?? '',
    };
    this.renameMode = true;
    this.cardOpen = true;
  }

  private openTransferRename(item: McTransfer): void {
    this.sheetMode = 'card';
    this.picked = {
      id: item.player_id ?? item.player ?? '',
      name: item.player ?? '',
      position_name: item.position ?? '',
      age: item.age,
    };
    this.renameMode = true;
    this.cardOpen = true;
  }

  @Builder
  playerSheet() {
    Column() {
      if (this.renameMode) {
        PlayerRenamePanel({
          player: this.picked,
          onClose: () => {
            this.cardOpen = false;
            this.renameMode = false;
          },
        })
      } else if (this.sheetMode === 'insight') {
        Scroll() {
          Column() {
            PlayerInsight({ player: this.insightPlayer })
          }
          .width('100%')
        }
        .width('100%')
        .constraintSize({ maxHeight: 560 })
        .scrollBar(BarState.Auto)
      } else {
        PlayerCard({
          player: this.picked,
          season: this.picked,
        })
      }
    }
    .width('100%')
    .padding({ top: this.renameMode ? 8 : 16, bottom: this.renameMode ? 8 : 20 })
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  squadPlayerRow(item: McExplorePlayer) {
    Row({ space: 8 }) {
      if (this.playerPhoto(item).length > 0) {
        Image(this.playerPhoto(item))
          .width(30)
          .height(30)
          .borderRadius(15)
          .objectFit(ImageFit.Cover)
          .sourceSize({ width: 96, height: 96 })
      } else {
        Text(this.s.playerShort(item.id, item.rawName).substring(0, 1))
          .width(30)
          .height(30)
          .borderRadius(15)
          .fontSize(12)
          .fontColor(this.p().onAccent)
          .backgroundColor(this.p().accent)
          .textAlign(TextAlign.Center)
      }
      Column({ space: 2 }) {
        Row({ space: 5 }) {
          if (item.jersey.length > 0) {
            Text(`#${item.jersey}`)
              .fontSize(9)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().accent)
          }
          Text(this.s.playerName(item.id, item.rawName))
            .fontSize(12.5)
            .fontColor(this.p().ink)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width('100%')
        Text(`${posLabel(item.position)}${item.age > 0 ? ` · ${item.age} ${t('岁', 'yrs')}` : ''}${item.foot.length > 0 ? ` · ${this.footText(item.foot)}` : ''}`)
          .fontSize(9)
          .fontColor(this.p().muted)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (item.hasSeason) {
        Text(`${item.appearances}/${item.goals}/${item.assists}`)
          .fontSize(10.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().inkSoft)
        Text(t('出场/进/助', 'A/G/A'))
          .fontSize(8)
          .fontColor(this.p().muted)
      }
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
    .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.45) })
    .onClick(() => {
      this.openInsight(item);
    })
  }

  private footText(foot: string): string {
    if (foot === 'left') {
      return t('左脚', 'Left');
    }
    if (foot === 'right') {
      return t('右脚', 'Right');
    }
    return t('双脚', 'Both');
  }

  @Builder
  squadPlayersCard() {
    Column({ space: 8 }) {
      Row() {
        Text(t('主队球员', 'Squad players'))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
        Blank()
        Text(t('点击展开位置 · 点球员看雷达与生涯', 'Tap a position, then a player for radar & career'))
          .fontSize(8.5)
          .fontColor(this.p().muted)
      }
      .width('100%')
      FirstHint({ hintId: 'teamdata', text: t('提示：展开位置后点击球员可查看雷达与生涯，队内前三右侧「改名」可直接自定义叫法', 'Tip: expand a position and tap a player for radar & career; use Rename next to team leaders') })
      ForEach(POSITION_GROUPS, (group: string) => {
        Column({ space: 4 }) {
          Row() {
            Text(this.groupLabel(group))
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.openGroup === group ? this.p().accent : this.p().ink)
            Text(` · ${this.groupPlayers(group).length}`)
              .fontSize(10)
              .fontColor(this.p().muted)
            Blank()
            Text(this.openGroup === group ? t('收起', 'Less') : t('展开', 'Open'))
              .fontSize(9.5)
              .fontColor(this.p().accent)
          }
          .width('100%')
          .padding({ top: 8, bottom: 8 })
          .onClick(() => {
            this.openGroup = this.openGroup === group ? '' : group;
          })
          if (this.openGroup === group) {
            if (this.groupPlayers(group).length === 0) {
              Text(t('暂无该位置球员数据', 'No players in this group'))
                .fontSize(10)
                .fontColor(this.p().muted)
                .width('100%')
                .padding({ top: 6, bottom: 6 })
            } else {
              ForEach(this.groupPlayers(group), (item: McExplorePlayer) => {
                this.squadPlayerRow(item)
              }, (item: McExplorePlayer) => `squad-${item.id}`)
            }
          }
        }
        .width('100%')
        .padding({ left: 10, right: 10, top: 1, bottom: 1 })
        .backgroundColor(this.s.surfaceSoft())
        .borderRadius(10)
        .border({ width: 1, color: withAlpha(this.p().line, 0.7) })
      }, (group: string) => group)
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  aboutToAppear(): void {
    this.s.loadPhotos();
  }

  private colWidth(): string {
    return isExpanded(this.s.layout) ? '49%' : '100%';
  }

  private standing(key: string): McTeamStanding | undefined {
    const stats = this.s.teamStats(this.s.homeId);
    let map: Record<string, McTeamStanding> = {};
    if (stats !== undefined && stats.standings !== undefined) {
      map = stats.standings;
    }
    const base = map[key];
    if (key === 'domestic' || key === 'ucl') {
      const comp = key === 'domestic' ? this.s.leagueOfHome() : 'ucl';
      const rows = this.s.standings(comp);
      for (let i = 0; i < rows.length; i++) {
        if ((rows[i].team_id ?? '') === this.s.homeId) {
          const row = rows[i];
          const gp = Math.max(1, row.gp ?? 0);
          const merged: McTeamStanding = {
            comp: comp,
            name: base?.name ?? this.s.displayName(this.s.homeId),
            rank: row.rank ?? base?.rank ?? 0,
            pts: row.pts ?? base?.pts ?? 0,
            gp: row.gp ?? base?.gp ?? 0,
            w: row.w ?? base?.w ?? 0,
            d: row.d ?? base?.d ?? 0,
            l: row.l ?? base?.l ?? 0,
            gf: row.gf ?? base?.gf ?? 0,
            ga: row.ga ?? base?.ga ?? 0,
            gd: row.gd ?? base?.gd ?? 0,
            teams: base?.teams,
            gf90: (row.gf ?? 0) / gp,
            ga90: (row.ga ?? 0) / gp,
            winRate: ((row.w ?? 0) / gp) * 100,
            avg: base?.avg,
          };
          return merged;
        }
      }
    }
    return base;
  }

  private leaders(): McLeader[] {
    const stats = this.s.teamStats(this.s.homeId);
    if (stats === undefined) {
      return [];
    }
    const map = stats.leaders ?? {};
    return map[this.category] ?? [];
  }

  private transfers(direction: string): McTransfer[] {
    const team = this.s.transferTeam(this.s.homeId);
    if (team === undefined) {
      return [];
    }
    const all = team.transfers ?? [];
    const out: McTransfer[] = [];
    for (let i = 0; i < all.length; i++) {
      if ((all[i].direction ?? '') === direction) {
        out.push(all[i]);
      }
    }
    return out;
  }

  private marketValue(): number {
    const club = this.s.club(this.s.homeId);
    return club?.profile?.market_value ?? 0;
  }

  @Builder
  standingCard(key: string, title: string, tint: string) {
    Column({ space: 8 }) {
      Row() {
        Text(title)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(tint)
        Blank()
        Text(compLabel(this.standing(key)?.comp ?? key))
          .fontSize(10)
          .fontColor(this.p().muted)
      }
      .width('100%')
      if (this.standing(key) !== undefined) {
        Row({ space: 4 }) {
          Column({ space: 2 }) {
            Text(`${this.standing(key)?.rank ?? 0}`)
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.p().ink)
            Text(t('排名', 'Rank'))
              .fontSize(9)
              .fontColor(this.p().muted)
          }
          .width(52)

          Column({ space: 2 }) {
            Text(`${this.standing(key)?.pts ?? 0}`)
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor(tint)
            Text(t('积分', 'Points'))
              .fontSize(9)
              .fontColor(this.p().muted)
          }
          .width(52)

          Column({ space: 3 }) {
            Text(`${this.standing(key)?.gp ?? 0}${t(' 场', ' games')}`)
              .fontSize(12)
              .fontColor(this.p().ink)
            Text(`${this.standing(key)?.w ?? 0}${t('胜', 'W')} ${this.standing(key)?.d ?? 0}${t('平', 'D')} ${this.standing(key)?.l ?? 0}${t('负', 'L')}`)
              .fontSize(10)
              .fontColor(this.p().inkSoft)
            Text(`${this.standing(key)?.gf ?? 0}:${this.standing(key)?.ga ?? 0} · ${t('净', 'GD')} ${(this.standing(key)?.gd ?? 0) > 0 ? '+' : ''}${this.standing(key)?.gd ?? 0}`)
              .fontSize(10)
              .fontColor(this.p().muted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')

        Row({ space: 10 }) {
          Text(`${t('场均进球', 'Goals/game')} ${(this.standing(key)?.gf90 ?? 0).toFixed(2)}`)
            .fontSize(10)
            .fontColor(this.p().inkSoft)
          Text(`${t('场均失球', 'Conceded')} ${(this.standing(key)?.ga90 ?? 0).toFixed(2)}`)
            .fontSize(10)
            .fontColor(this.p().inkSoft)
          Text(`${t('胜率', 'Win rate')} ${(this.standing(key)?.winRate ?? 0).toFixed(0)}%`)
            .fontSize(10)
            .fontColor(this.p().inkSoft)
        }
        .width('100%')

        Text(t(
          `联赛均值：场均进球 ${(this.standing(key)?.avg?.gf90 ?? 0).toFixed(2)} · 失球 ${(this.standing(key)?.avg?.ga90 ?? 0).toFixed(2)} · 胜率 ${(this.standing(key)?.avg?.winRate ?? 0).toFixed(0)}%`,
          `League avg: ${(this.standing(key)?.avg?.gf90 ?? 0).toFixed(2)} gf · ${(this.standing(key)?.avg?.ga90 ?? 0).toFixed(2)} ga · ${(this.standing(key)?.avg?.winRate ?? 0).toFixed(0)}% win`))
          .fontSize(9)
          .fontColor(this.p().muted)
          .width('100%')
      } else {
        Text(t('暂无该赛事数据', 'No data for this competition'))
          .fontSize(11)
          .fontColor(this.p().muted)
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor(this.s.surfaceSoft())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(12)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  leaderRow(item: McLeader, tint: string) {
    Row({ space: 10 }) {
      if (this.s.photoUrl(item.photo_id ?? '').length > 0) {
        Image(this.s.photoUrl(item.photo_id ?? '')).width(30).height(30).borderRadius(15).objectFit(ImageFit.Cover)
        .sourceSize({ width: 96, height: 96 })
      } else {
        Text(this.s.playerShort(item.id ?? '', item.name ?? '').substring(0, 1))
          .width(30)
          .height(30)
          .borderRadius(15)
          .fontSize(12)
          .fontColor(this.p().onAccent)
          .backgroundColor(tint)
          .textAlign(TextAlign.Center)
      }
      Column({ space: 2 }) {
        Text(this.s.playerName(item.id ?? '', item.name ?? ''))
          .fontSize(13)
          .fontColor(this.p().ink)
        Text(`${posLabel(item.position_name ?? '')} · #${item.jersey ?? ''}`)
          .fontSize(9)
          .fontColor(this.p().muted)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (this.category === 'value') {
        Text(money(item.market ?? 0))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(tint)
      } else {
        Text(`${item.value ?? 0}`)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(tint)
      }
      Text(t('改名', 'Rename'))
        .fontSize(9)
        .fontColor(this.p().accent)
        .padding({ left: 7, right: 7, top: 6, bottom: 6 })
        .backgroundColor(this.p().accentSoft)
        .borderRadius(8)
        .constraintSize({ minWidth: 34, minHeight: 30 })
        .onClick(() => {
          this.renameTapAt = Date.now();
          this.openLeaderRename(item);
        })
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .onClick(() => {
      if (Date.now() - this.renameTapAt < 300) {
        return;
      }
      this.renameMode = false;
      this.openLeader(item);
    })
    .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction((event: GestureEvent) => {
      this.openLeaderRename(item);
    }))
  }

  @Builder
  transferRow(item: McTransfer, incoming: boolean) {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text(this.s.playerName(item.player_id ?? item.player ?? '', item.player ?? ''))
          .fontSize(12)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(`${posLabel(item.position ?? '')} · ${this.s.clubName(item.other_club ?? '')}`)
          .fontSize(9)
          .fontColor(this.p().muted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text((item.type ?? '').length > 0 ? transferTypeLabel(item.type ?? '') : (incoming ? t('转入', 'In') : t('转出', 'Out')))
        .fontSize(9)
        .fontColor(incoming ? this.p().info : this.p().muted)
      if (item.fee !== undefined && item.fee !== null) {
        Text(money(item.fee))
          .fontSize(10)
          .fontColor(this.p().inkSoft)
      } else if ((item.market_value ?? 0) > 0) {
        Text(money(item.market_value ?? 0))
          .fontSize(10)
          .fontColor(this.p().muted)
      }
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
    .onClick(() => {
      this.renameMode = false;
      this.openTransfer(item);
    })
    .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction((event: GestureEvent) => {
      this.openTransferRename(item);
    }))
  }

  build() {
    Scroll() {
      Row() {
        Blank()
        Column({ space: 10 }) {
        ClubHero()
        Column({ space: 4 }) {
          Text(t('主队数据', 'Team data'))
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().ink)
          Text(`${teamName(this.s.homeTeam())} · ${t('总身价', 'Squad value')} ${money(this.marketValue())}`)
            .fontSize(11)
            .fontColor(this.p().muted)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding(this.tk().cardPadding)
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.cardEffect())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(16)
        .border({ width: 1, color: this.s.edgeColor() })

        this.standingCard('domestic', t('国内联赛', 'Domestic league'), this.p().accent)
        this.standingCard('ucl', t('欧冠联赛阶段', 'Champions League'), this.p().info)

        Column({ space: 8 }) {
          Row() {
            Text(t('队内前三', 'Team leaders'))
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().ink)
            Blank()
            Text(money(this.marketValue()))
              .fontSize(11)
              .fontColor(this.p().accent)
          }
          .width('100%')
          Scroll() {
            Row({ space: 6 }) {
              McChip({
                label: t('进球', 'Goals'),
                active: this.category === 'goals',
                compactMode: true,
                onTap: () => {
                  this.category = 'goals';
                },
              })
              McChip({
                label: t('助攻', 'Assists'),
                active: this.category === 'assists',
                compactMode: true,
                onTap: () => {
                  this.category = 'assists';
                },
              })
              McChip({
                label: t('黄牌', 'Yellow'),
                active: this.category === 'yellow',
                compactMode: true,
                onTap: () => {
                  this.category = 'yellow';
                },
              })
              McChip({
                label: t('红牌', 'Red'),
                active: this.category === 'red',
                compactMode: true,
                onTap: () => {
                  this.category = 'red';
                },
              })
              McChip({
                label: t('身价', 'Value'),
                active: this.category === 'value',
                compactMode: true,
                onTap: () => {
                  this.category = 'value';
                },
              })
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
          ForEach(this.leaders(), (item: McLeader) => {
            this.leaderRow(item, this.p().accent)
          }, (item: McLeader) => `${this.category}-${item.id ?? ''}`)
        }
        .width('100%')
        .padding(this.tk().cardPadding)
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.cardEffect())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(16)
        .border({ width: 1, color: this.s.edgeColor() })

        this.squadPlayersCard()

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Start }) {
          Column({ space: 6 }) {
            Row() {
              Text(`${t('转入', 'Transfers in')} · ${this.transfers('in').length}`)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.p().info)
              Blank()
              if (this.transfers('in').length > 8) {
                Text(this.showAllIn ? t('收起', 'Less') : t('全部', 'All'))
                  .fontSize(10)
                  .fontColor(this.p().accent)
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
                  .onClick(() => {
                    this.showAllIn = !this.showAllIn;
                  })
              }
            }
            .width('100%')
            ForEach(this.transfers('in').slice(0, this.showAllIn ? 100 : 8), (item: McTransfer) => {
              this.transferRow(item, true)
            }, (item: McTransfer) => `in-${item.player ?? ''}-${item.other_club ?? ''}`)
          }
          .width(this.colWidth())
          .padding(this.tk().cardPadding)
          .margin({ top: 4 })
          .backgroundColor(this.s.surface())
          .backgroundEffect(this.s.cardEffect())
          .backgroundBlurStyle(this.s.cardBlur())
          .borderRadius(16)
          .border({ width: 1, color: this.s.edgeColor() })

          Column({ space: 6 }) {
            Row() {
              Text(`${t('转出', 'Transfers out')} · ${this.transfers('out').length}`)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.p().muted)
              Blank()
              if (this.transfers('out').length > 8) {
                Text(this.showAllOut ? t('收起', 'Less') : t('全部', 'All'))
                  .fontSize(10)
                  .fontColor(this.p().accent)
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
                  .onClick(() => {
                    this.showAllOut = !this.showAllOut;
                  })
              }
            }
            .width('100%')
            ForEach(this.transfers('out').slice(0, this.showAllOut ? 100 : 8), (item: McTransfer) => {
              this.transferRow(item, false)
            }, (item: McTransfer) => `out-${item.player ?? ''}-${item.other_club ?? ''}`)
          }
          .width(this.colWidth())
          .padding(this.tk().cardPadding)
          .margin({ top: 4 })
          .backgroundColor(this.s.surface())
          .backgroundEffect(this.s.cardEffect())
          .backgroundBlurStyle(this.s.cardBlur())
          .borderRadius(16)
          .border({ width: 1, color: this.s.edgeColor() })
        }
        .width('100%')

        Blank().height(16)
      }
      .width('100%')
      .constraintSize({ maxWidth: 960 })
      .padding({ left: 16, right: 16, top: 12 + this.s.contentTop, bottom: 12 + this.s.contentBottom })
      }
      .width('100%')
    }
    .scrollBar(scrollBarState(this.s.layout))
    .onDidScroll((xOffset: number, yOffset: number, state: ScrollState) => {
      if (Math.abs(xOffset) + Math.abs(yOffset) > 0.3) {
        this.s.noteScrollStart();
      }
    })
    .onScrollStop(() => {
      this.s.noteScrollStop();
    })
    .width('100%')
    .height('100%')
    .bindSheet($$this.cardOpen, this.playerSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: Color.Transparent,
    })
  }
}
