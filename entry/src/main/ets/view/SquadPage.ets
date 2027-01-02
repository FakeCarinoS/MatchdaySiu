import { McPlayer, McSquadTeam } from '../model/Types';
import { AppStore, store } from '../model/Store';
import { posLabel, t } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { McVisualTokens, visualTokens } from '../common/VisualTokens';
import { scrollBarState } from '../common/Responsive';
import { McChip } from '../common/McChip';
import { PlayerCard } from './PlayerCard';
import { PlayerRenamePanel } from './PlayerRenamePanel';
import { ClubHero } from '../view/ClubHero';

@ComponentV2
export struct SquadPage {
  @Local s: AppStore = store();
  @Local tab: string = 'common';
  @Local pinnedId: string = '';
  @Local pinnedBench: boolean = false;
  @Local pressId: string = '';
  @Local renameOpen: boolean = false;
  @Local renamePlayer: McPlayer = {};
  @Local pitchW: number = 0;
  @Local pitchH: number = 0;
  @Local cardH: number = 190;
  @Local benchW: number = 0;
  @Local benchH: number = 0;
  private pressAt: number = 0;
  private static readonly CARD_W: number = 214;
  private static readonly EMPTY: McPlayer = {};

  private shortName(player: McPlayer): string {
    return this.s.playerShort(player.id ?? '', player.name ?? '');
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  aboutToAppear(): void {
    this.s.prefetchPhotos(this.photoIds());
  }

  private photoIds(): string[] {
    const squad = this.squad();
    const out: string[] = [];
    if (squad === undefined) {
      return out;
    }
    const groups: McPlayer[][] = [];
    groups.push(squad.common_starters ?? []);
    groups.push(squad.last_match?.starters ?? []);
    groups.push(squad.last_match?.subs ?? []);
    for (let g = 0; g < groups.length; g++) {
      const list = groups[g];
      for (let i = 0; i < list.length; i++) {
        const pid = list[i].photo_id ?? '';
        if (pid.length > 0) {
          out.push(pid);
        }
      }
    }
    return out;
  }

  private squad(): McSquadTeam | undefined {
    return this.s.squad(this.s.homeId);
  }

  private players(): McPlayer[] {
    const squad = this.squad();
    if (squad === undefined) {
      return [];
    }
    if (this.tab === 'last') {
      return squad.last_match?.starters ?? [];
    }
    return squad.common_starters ?? [];
  }

  private subs(): McPlayer[] {
    const squad = this.squad();
    if (squad === undefined) {
      return [];
    }
    return squad.last_match?.subs ?? [];
  }

  private formation(): string {
    const squad = this.squad();
    if (squad === undefined) {
      return '';
    }
    return this.tab === 'last' ? (squad.last_match?.formation ?? '') : (squad.common_formation ?? '');
  }

  private subLine(): string {
    const squad = this.squad();
    if (squad === undefined) {
      return '';
    }
    if (this.tab === 'last') {
      const meta = squad.last_match?.meta;
      if (meta === undefined) {
        return '';
      }
      const day = (meta.date_cst ?? '').split(' ')[0];
      const venue = (meta.is_home ?? false) ? t('主场', 'home') : t('客场', 'away');
      const subs = (squad.last_match?.subs ?? []).length;
      return `${day} · ${meta.comp_name ?? ''} · ${venue} · ${t('11 名首发 + ', '11 starters + ')}${subs}${t(' 名替补', ' subs')}`;
    }
    const matches = squad.common_matches ?? 0;
    if (matches <= 0) {
      return t('每个位置取本季出场分钟最多的一人', 'One player per role, picked by season minutes');
    }
    return t(`按本季 ${matches} 场已完赛（联赛 + 杯赛 + 欧冠）· 每个位置取该位置出场分钟最多的一人`,
      `From ${matches} finished matches (league + cup + UCL) · one player per role by minutes`);
  }

  private footLine(): string {
    return t('点按球员圆圈：年龄 · 惯用脚 · 本季该位置分钟 · 出场/进球/助攻',
      'Tap a circle: age · foot · role minutes · apps/goals/assists');
  }

  private photo(id: string): string {
    return this.s.photoUrl(id);
  }

  private playerX(player: McPlayer): string {
    const x = player.x ?? 50;
    const clamped = x < 4 ? 4 : (x > 96 ? 96 : x);
    const pct = (20 + 6.8 * clamped) / 720 * 100;
    return `${pct}%`;
  }

  private playerY(player: McPlayer): string {
    const y = player.y ?? 50;
    const clamped = y < 6 ? 6 : (y > 94 ? 94 : y);
    const pct = (55 + 10.5 * clamped) / 1160 * 100;
    return `${pct}%`;
  }

  private activePlayer(): McPlayer | undefined {
    const id = this.pinnedId.length > 0 ? this.pinnedId : this.pressId;
    if (id.length === 0) {
      return undefined;
    }
    let found: McPlayer | undefined = undefined;
    this.players().forEach((item: McPlayer) => {
      if ((item.id ?? '') === id) {
        found = item;
      }
    });
    this.subs().forEach((item: McPlayer) => {
      if ((item.id ?? '') === id) {
        found = item;
      }
    });
    return found;
  }

  private benchActive(): boolean {
    const id = this.pinnedId;
    if (id.length === 0 || !this.pinnedBench) {
      return false;
    }
    return this.benchIndex(id) >= 0;
  }

  private benchIndex(id: string): number {
    const list = this.subs();
    for (let i = 0; i < list.length; i++) {
      if ((list[i].id ?? '') === id) {
        return i;
      }
    }
    return -1;
  }

  private benchColumns(): number {
    return this.benchW >= 380 ? 5 : 4;
  }

  private benchCellW(): number {
    const width = this.benchW > 0 ? this.benchW : 328;
    return width / this.benchColumns();
  }

  private benchRowHeight(): number {
    return 74;
  }

  private benchCardLeft(index: number): number {
    const cell = this.benchCellW();
    const perRow = this.benchColumns();
    const col = index % perRow;
    const centerX = col * cell + cell / 2;
    return this.clampBenchLeft(centerX - SquadPage.CARD_W / 2);
  }

  private clampBenchLeft(value: number): number {
    const width = this.benchW > 0 ? this.benchW : 328;
    const max = Math.max(6, width - SquadPage.CARD_W - 6);
    return Math.min(max, Math.max(6, value));
  }

  private benchCardTop(index: number): number {
    const perRow = this.benchColumns();
    const row = Math.floor(index / perRow);
    const top = row * this.benchRowHeight();
    const bottom = top + this.benchRowHeight();
    const height = this.benchH > 0 ? this.benchH : 160;
    const below = bottom + 6;
    if (below + this.cardH <= height) {
      return below;
    }
    const above = top - this.cardH - 6;
    if (above >= 0) {
      return above;
    }
    return Math.max(0, height - this.cardH - 4);
  }

  private anchorX(player: McPlayer): number {
    const x = Math.min(96, Math.max(4, player.x ?? 50));
    return this.pitchW * (20 + 6.8 * x) / 720;
  }

  private anchorY(player: McPlayer): number {
    const y = Math.min(94, Math.max(6, player.y ?? 50));
    return this.pitchH * (55 + 10.5 * y) / 1160;
  }

  private clampLeft(value: number): number {
    const width = this.pitchW > 0 ? this.pitchW : 328;
    const max = Math.max(8, width - SquadPage.CARD_W - 8);
    return Math.min(max, Math.max(8, value));
  }

  private clampTop(value: number): number {
    const height = this.pitchH > 0 ? this.pitchH : 528;
    const max = Math.max(8, height - this.cardH - 8);
    return Math.min(max, Math.max(8, value));
  }

  private overlapCount(left: number, top: number, selfId: string): number {
    const right = left + SquadPage.CARD_W;
    const bottom = top + this.cardH;
    let count = 0;
    this.players().forEach((item: McPlayer) => {
      if ((item.id ?? '') === selfId) {
        return;
      }
      const cx = this.anchorX(item);
      const cy = this.anchorY(item);
      const hitX = cx + 34 > left && cx - 34 < right;
      const hitY = cy + 36 > top && cy - 36 < bottom;
      if (hitX && hitY) {
        count++;
      }
    });
    return count;
  }

  private cardLeft(player: McPlayer): number {
    return this.bestPosition(player)[0];
  }

  private cardTop(player: McPlayer): number {
    return this.bestPosition(player)[1];
  }

  private bestPosition(player: McPlayer): number[] {
    const w = SquadPage.CARD_W;
    const h = this.cardH;
    const width = this.pitchW > 0 ? this.pitchW : 328;
    const height = this.pitchH > 0 ? this.pitchH : 528;
    const ax = this.anchorX(player);
    const ay = this.anchorY(player);
    const gap = 30;
    const candidates: number[][] = [
      [ax - w / 2, ay - gap - h],
      [ax - w / 2, ay + gap],
      [ax - gap - w, ay - h / 2],
      [ax + gap, ay - h / 2],
    ];
    let best: number[] = [this.clampLeft(ax - w / 2), this.clampTop(ay + gap)];
    let bestScore = Number.MAX_SAFE_INTEGER;
    let bestDistance = Number.MAX_SAFE_INTEGER;
    for (let i = 0; i < candidates.length; i++) {
      const rawLeft = candidates[i][0];
      const rawTop = candidates[i][1];
      const fits = rawLeft >= 6 && rawLeft + w <= width - 6 && rawTop >= 6 && rawTop + h <= height - 6;
      if (!fits) {
        continue;
      }
      const score = this.overlapCount(rawLeft, rawTop, player.id ?? '');
      const cx = rawLeft + w / 2;
      const cy = rawTop + h / 2;
      const distance = Math.abs(cx - ax) + Math.abs(cy - ay);
      if (score < bestScore || (score === bestScore && distance < bestDistance)) {
        best = [rawLeft, rawTop];
        bestScore = score;
        bestDistance = distance;
      }
    }
    if (bestScore === Number.MAX_SAFE_INTEGER) {
      const fallbackTop = ay > height * 0.5 ? ay - gap - h : ay + gap;
      best = [this.clampLeft(ax - w / 2), this.clampTop(fallbackTop)];
    }
    return best;
  }

  private clearPopover(): void {
    this.pinnedId = '';
    this.pinnedBench = false;
    this.pressId = '';
  }

  private openRename(player: McPlayer): void {
    this.renamePlayer = player;
    this.renameOpen = true;
  }

  private togglePin(player: McPlayer, fromBench: boolean): void {
    const id = player.id ?? '';
    const same = this.pinnedId === id && this.pinnedBench === fromBench;
    this.pinnedId = same ? '' : id;
    this.pinnedBench = this.pinnedId.length > 0 ? fromBench : false;
    this.pressId = '';
  }

  detail(player: McPlayer): void {
    const lines: string[] = [];
    lines.push(`${t('号码', 'No.')} ${player.jersey ?? '-'} · ${posLabel(player.position_name ?? '')}`);
    lines.push(`${t('年龄', 'Age')} ${player.age ?? '-'} · ${t('惯用脚', 'Foot')} ${player.foot ?? '-'}`);
    lines.push(`${t('出场', 'Apps')} ${player.appearances ?? 0} · ${t('首发', 'Starts')} ${player.starts ?? 0}`);
    lines.push(`${t('进球', 'Goals')} ${player.goals ?? 0} · ${t('助攻', 'Assists')} ${player.assists ?? 0}`);
    this.getUIContext().showAlertDialog({
      title: this.s.playerName(player.id ?? '', player.name ?? ''),
      message: lines.join('\n'),
      confirm: { value: t('关闭', 'Close'), action: () => {} },
    });
  }

  @Builder
  playerChip(player: McPlayer) {
    Column({ space: 3 }) {
      Stack({ alignContent: Alignment.BottomEnd }) {
        if (this.photo(player.photo_id ?? '').length > 0) {
          Image(this.photo(player.photo_id ?? ''))
            .sourceSize({ width: 96, height: 96 })
            .width(38)
            .height(38)
            .borderRadius(19)
            .objectFit(ImageFit.Cover)
            .border({ width: 2, color: withAlpha(this.p().onAccent, 0.9) })
        } else {
          Text(this.s.playerShort(player.id ?? '', player.name ?? '').substring(0, 1))
            .width(38)
            .height(38)
            .borderRadius(19)
            .fontSize(this.tk().sectionTitle)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().onAccent)
            .backgroundColor(this.p().accent)
            .border({ width: 2, color: withAlpha(this.p().onAccent, 0.9) })
            .textAlign(TextAlign.Center)
        }
        Text(player.jersey ?? '')
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().onAccent)
          .backgroundColor(this.p().scrim)
          .borderRadius(8)
          .padding({ left: 5, right: 5, top: 1, bottom: 1 })
          .offset({ x: 3, y: 3 })
      }
      Text(this.shortName(player))
        .fontSize(9)
        .fontColor(this.p().heroInk)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width(62)
        .textAlign(TextAlign.Center)
        .padding({ left: 4, right: 4, top: 1, bottom: 1 })
        .backgroundColor(withAlpha(this.p().heroBg, 0.72))
        .borderRadius(5)
    }
    .width(64)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.92 })
    .onHover((isHover: boolean) => {
      if (isHover) {
        this.pressId = player.id ?? '';
      } else if ((player.id ?? '') === this.pressId) {
        this.pressId = '';
      }
    })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressAt = Date.now();
        this.pressId = player.id ?? '';
      } else if (event.type === TouchType.Up) {
        const quick = Date.now() - this.pressAt < 300;
        this.pressId = '';
        if (quick) {
          this.togglePin(player, false);
        }
      } else if (event.type === TouchType.Cancel) {
        this.pressId = '';
      }
    })
    .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction((event: GestureEvent) => {
      this.openRename(player);
    }))
  }

  private seasonOf(player: McPlayer): McPlayer {
    const squad = this.squad();
    if (squad === undefined) {
      return SquadPage.EMPTY;
    }
    const id = player.id ?? '';
    let found: McPlayer = SquadPage.EMPTY;
    (squad.common_starters ?? []).forEach((item: McPlayer) => {
      if ((item.id ?? '') === id) {
        found = item;
      }
    });
    return found;
  }

  private activePlayerOrEmpty(): McPlayer {
    const found = this.activePlayer();
    if (found !== undefined) {
      return found;
    }
    return SquadPage.EMPTY;
  }

  @Builder
  pitch() {
    Stack({ alignContent: Alignment.TopStart }) {
      Image($r('app.media.pitch'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Fill)
        .draggable(false)
        .onClick(() => {
          this.clearPopover();
        })
      if (this.s.resolvedDark()) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.p().scrim)
          .onClick(() => {
            this.clearPopover();
          })
      }
      ForEach(this.players(), (player: McPlayer) => {
        Column() {
          this.playerChip(player)
        }
        .width(64)
        .position({ x: this.playerX(player), y: this.playerY(player) })
        .translate({ x: '-50%', y: '-50%' })
        .transition(TransitionEffect.OPACITY.animation({ duration: 200, curve: Curve.FastOutSlowIn })
          .combine(TransitionEffect.scale({ x: 0.86, y: 0.86 }).animation({ duration: 220, curve: Curve.FastOutSlowIn })))
      }, (player: McPlayer) => `${this.tab}:${player.id ?? ''}:${player.x ?? 0}:${player.y ?? 0}`)

      if (this.activePlayer() !== undefined && !this.benchActive()) {
        Stack() {
          PlayerCard({
            player: this.activePlayerOrEmpty(),
            season: this.seasonOf(this.activePlayerOrEmpty()),
          })
        }
        .width(SquadPage.CARD_W)
        .position({
          x: this.cardLeft(this.activePlayerOrEmpty()),
          y: this.cardTop(this.activePlayerOrEmpty()),
        })
        .onAreaChange((oldArea: Area, newArea: Area) => {
          const height = Number(newArea.height);
          if (height > 0 && Math.abs(height - this.cardH) > 0.5) {
            this.cardH = height;
          }
        })
        .zIndex(10)
        .hitTestBehavior(HitTestMode.BLOCK_HIERARCHY)
        .onClick(() => {
        })
        .transition(TransitionEffect.OPACITY.animation({ duration: 120, curve: Curve.FastOutSlowIn }))
      }
    }
    .width('100%')
    .constraintSize({ maxWidth: 460 })
    .aspectRatio(720 / 1160)
    .clip(true)
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
    .onAreaChange((oldArea: Area, newArea: Area) => {
      const width = Number(newArea.width);
      const height = Number(newArea.height);
      if (width > 0 && height > 0) {
        this.pitchW = width;
        this.pitchH = height;
      }
    })
  }

  @Builder
  benchChip(player: McPlayer) {
    Column({ space: 3 }) {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Text(player.jersey ?? '')
          .width(34)
          .height(34)
          .borderRadius(17)
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().onAccent)
          .textAlign(TextAlign.Center)
          .backgroundColor(this.p().accent)
          .border({ width: 2, color: withAlpha(this.p().onAccent, 0.9) })
          .shadow({ radius: 6, color: this.p().shadow, offsetY: 2 })
        if (player.came_on ?? false) {
          Text('↑')
            .fontSize(9)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().onAccent)
            .width(14)
            .height(14)
            .borderRadius(7)
            .textAlign(TextAlign.Center)
            .backgroundColor(this.p().success)
            .offset({ x: 3, y: 2 })
        }
      }
      Text(this.s.playerShort(player.id ?? '', player.name ?? ''))
        .fontSize(9.5)
        .fontColor(this.p().ink)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width(66)
        .textAlign(TextAlign.Center)
    }
    .width('25%')
    .padding({ top: 5, bottom: 5 })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
    .onClick(() => {
      this.togglePin(player, true);
    })
    .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction((event: GestureEvent) => {
      this.openRename(player);
    }))
  }

  @Builder
  benchSection() {
    Column({ space: 6 }) {
      Row() {
        Text(`${t('替补席', 'Bench')} · ${this.subs().length} ${t('人', 'players')}`)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
        Blank()
        Text(t('↑ 本场替补登场', '↑ came on'))
          .fontSize(9)
          .fontColor(this.p().muted)
      }
      .width('100%')

      Stack({ alignContent: Alignment.TopStart }) {
        Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Start }) {
          ForEach(this.subs(), (player: McPlayer) => {
            this.benchChip(player)
          }, (player: McPlayer) => player.id ?? '')
        }
        .width('100%')
        .onAreaChange((oldArea: Area, newArea: Area) => {
          const width = Number(newArea.width);
          const height = Number(newArea.height);
          if (width > 0 && height > 0) {
            this.benchW = width;
            this.benchH = height;
          }
        })

        if (this.benchActive() && this.activePlayer() !== undefined) {
          Stack() {
            PlayerCard({
              player: this.activePlayerOrEmpty(),
              season: this.seasonOf(this.activePlayerOrEmpty()),
            })
          }
          .width(SquadPage.CARD_W)
          .position({
            x: this.benchCardLeft(this.benchIndex(this.pinnedId)),
            y: this.benchCardTop(this.benchIndex(this.pinnedId)),
          })
          .onAreaChange((oldArea: Area, newArea: Area) => {
            const height = Number(newArea.height);
            if (height > 0 && Math.abs(height - this.cardH) > 0.5) {
              this.cardH = height;
            }
          })
          .zIndex(10)
          .hitTestBehavior(HitTestMode.BLOCK_HIERARCHY)
          .onClick(() => {
          })
          .transition(TransitionEffect.OPACITY.animation({ duration: 120, curve: Curve.FastOutSlowIn }))
        }
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 12, bottom: 12 })
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(16)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  build() {
    Scroll() {
      Column({ space: 10 }) {
        ClubHero()
        Column({ space: 8 }) {
          Row() {
            Column({ space: 2 }) {
              Text(t('主队阵容', 'Squad & formation'))
                .fontSize(22)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.p().ink)
              Text(`${this.formation()}`)
                .fontSize(11)
                .fontColor(this.p().muted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          Row({ space: 8 }) {
            McChip({
              label: t('常规首发', 'Common XI'),
              active: this.tab === 'common',
              variant: 'segment',
              onTap: () => {
                this.clearPopover();
                this.getUIContext().animateTo({ duration: 280, curve: Curve.FastOutSlowIn }, () => {
                  this.tab = 'common';
                });
              },
            })
            McChip({
              label: t('上一场首发', 'Last match XI'),
              active: this.tab === 'last',
              variant: 'segment',
              onTap: () => {
                this.clearPopover();
                this.getUIContext().animateTo({ duration: 280, curve: Curve.FastOutSlowIn }, () => {
                  this.tab = 'last';
                });
              },
            })
          }
          Text(this.subLine())
            .fontSize(10)
            .fontColor(this.p().muted)
            .width('100%')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
        .padding(this.tk().cardPadding)
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.cardEffect())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(16)
        .border({ width: 1, color: this.s.edgeColor() })

        this.pitch()

        Text(this.footLine())
          .fontSize(10)
          .fontColor(this.p().inkSoft)
          .textAlign(TextAlign.Center)
          .padding({ left: 12, right: 12, top: 5, bottom: 5 })
          .borderRadius(9)
          .backgroundColor(withAlpha(this.p().heroBg, 0.34))

        if (this.tab === 'last' && this.subs().length > 0) {
          this.benchSection()
        }
        Blank().height(16)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12 + this.s.contentTop, bottom: 12 + this.s.contentBottom })
    }
    .scrollBar(scrollBarState(this.s.layout))
    .onDidScroll((xOffset: number, yOffset: number, state: ScrollState) => {
      if (Math.abs(xOffset) + Math.abs(yOffset) > 0.3) {
        this.clearPopover();
        this.s.noteScrollStart();
      }
    })
    .onScrollStop(() => {
      this.s.noteScrollStop();
    })
    .width('100%')
    .height('100%')
    .bindSheet($$this.renameOpen, this.renameSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.s.surface(),
    })
  }

  @Builder
  renameSheet() {
    PlayerRenamePanel({
      player: this.renamePlayer,
      onClose: () => {
        this.renameOpen = false;
      },
    })
  }
}
