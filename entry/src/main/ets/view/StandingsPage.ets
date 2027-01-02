import { McStandingRow } from '../model/Types';
import { AppStore, store } from '../model/Store';
import { compLabel, t, teamName } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { McVisualTokens, visualTokens } from '../common/VisualTokens';
import { isExpanded, scrollBarState } from '../common/Responsive';
import { McChip } from '../common/McChip';
import { ClubHero } from '../view/ClubHero';
import { DataStatusBar } from '../common/DataStatusBar';

@ComponentV2
export struct StandingsPage {
  @Local s: AppStore = store();
  @Local comp: string = 'laliga';
  @Local nearOnly: boolean = false;

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private homeIndex(): number {
    const rows = this.s.standings(this.comp);
    for (let i = 0; i < rows.length; i++) {
      if ((rows[i].team_id ?? '') === this.s.homeId) {
        return i;
      }
    }
    return -1;
  }

  private canNear(): boolean {
    return this.s.standings(this.comp).length > 8 && this.homeIndex() >= 0;
  }

  private split(): boolean {
    if (this.nearOnly && this.canNear()) {
      return false;
    }
    return isExpanded(this.s.layout) && this.s.standings(this.comp).length > 12;
  }

  private chunk(part: number): McStandingRow[] {
    const rows = this.s.standings(this.comp);
    if (this.nearOnly && this.canNear()) {
      if (part !== 0) {
        return [];
      }
      const size = Math.min(5, rows.length);
      const start = Math.max(0, Math.min(this.homeIndex() - 2, rows.length - size));
      return rows.slice(start, start + size);
    }
    if (!this.split()) {
      return part === 0 ? rows : [];
    }
    const mid = Math.ceil(rows.length / 2);
    return part === 0 ? rows.slice(0, mid) : rows.slice(mid);
  }

  aboutToAppear(): void {
    const league = this.s.leagueOfHome();
    const saved = this.s.standingsComp;
    this.comp = saved.length > 0 && this.s.competitionKeys().indexOf(saved) >= 0
      ? saved : (league.length > 0 ? league : 'laliga');
    this.nearOnly = this.s.standingsNearOnly;
  }

  aboutToDisappear(): void {
    this.s.standingsComp = this.comp;
    this.s.standingsNearOnly = this.nearOnly;
  }

  @Monitor('comp', 'nearOnly')
  onStandingsStateChanged(): void {
    this.s.standingsComp = this.comp;
    this.s.standingsNearOnly = this.nearOnly;
  }

  private isUcl(): boolean {
    return this.comp === 'ucl';
  }

  private isChampionship(): boolean {
    return this.comp === 'eng2';
  }

  private total(): number {
    return this.s.standings(this.comp).length;
  }

  private zoneColor(rank: number): string {
    if (this.isUcl()) {
      if (rank <= 8) {
        return this.p().accent;
      }
      if (rank <= 24) {
        return this.p().info;
      }
      return this.p().danger;
    }
    const n = this.total();
    if (this.isChampionship()) {
      if (rank <= 2) {
        return this.p().accent;
      }
      if (rank <= 6) {
        return this.p().info;
      }
      if (n >= 18 && rank > n - 3) {
        return this.p().danger;
      }
      return withAlpha(this.p().ink, 0.35);
    }
    if (rank <= 4) {
      return this.p().accent;
    }
    if (rank === 5) {
      return this.p().info;
    }
    if (rank === 6) {
      return this.p().success;
    }
    if (n >= 18 && rank === n - 2) {
      return this.p().warning;
    }
    if (n >= 18 && rank > n - 2) {
      return this.p().danger;
    }
    return withAlpha(this.p().ink, 0.35);
  }

  private showZones(): void {
    if (this.isChampionship()) {
      this.getUIContext().showAlertDialog({
        title: t('分区说明', 'Zone legend'),
        message: t('1-2 名：直接升级\n3-6 名：升级附加赛\n22-24 名：降级',
          '1-2: automatic promotion\n3-6: promotion play-offs\n22-24: relegation'),
        confirm: {
          value: t('知道了', 'Got it'),
          action: () => {
          },
        },
      });
      return;
    }
    this.getUIContext().showAlertDialog({
      title: t('分区说明', 'Zone legend'),
      message: t('1-4 名：欧冠正赛\n5 名：欧联杯\n6 名：欧会杯资格赛\n倒数第 3 名：保级附加赛\n最后两名：直接降级',
        '1-4: UCL group stage\n5: Europa League\n6: Conference League qualifier\n3rd from bottom: relegation play-off\nBottom two: direct relegation'),
      confirm: {
        value: t('知道了', 'Got it'),
        action: () => {
        },
      },
    });
  }

  private showRules(): void {
    this.getUIContext().showAlertDialog({
      title: t('欧冠联赛阶段排序规则', 'UCL league phase tiebreakers'),
      message: t(
        '依次比较：①积分 ②净胜球 ③进球数 ④客场进球 ⑤胜场数 ⑥客场胜场数 ⑦纪律分 ⑧俱乐部系数。\n\n前 8 名直接晋级 16 强，9-24 名进入淘汰赛附加赛（9-16 为种子队），25-36 名淘汰。',
        'Order: 1) points 2) goal difference 3) goals scored 4) away goals 5) wins 6) away wins 7) disciplinary 8) club coefficient.\n\nTop 8 go straight to the round of 16, 9-24 enter the knockout play-offs (9-16 seeded), 25-36 are eliminated.'),
      confirm: {
        value: t('知道了', 'Got it'),
        action: () => {
        },
      },
    });
  }

  @Builder
  headerRow() {
    Row() {
      Text('#').width(28).fontSize(10).fontColor(this.p().muted)
      Text(t('球队', 'Club')).layoutWeight(1).fontSize(10).fontColor(this.p().muted)
      Text(t('场', 'P')).width(28).fontSize(10).fontColor(this.p().muted).textAlign(TextAlign.Center)
      Text(t('胜/平/负', 'W/D/L')).width(54).fontSize(10).fontColor(this.p().muted).textAlign(TextAlign.Center)
      Text(t('净', 'GD')).width(36).fontSize(10).fontColor(this.p().muted).textAlign(TextAlign.Center)
      Text(t('分', 'Pts')).width(36).fontSize(10).fontColor(this.p().muted).textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ left: 10, right: 12, top: 6, bottom: 6 })
  }

  @Builder
  row(item: McStandingRow) {
    Row() {
      Row() {
        Rect().width(3).height(18).fill(this.zoneColor(item.rank ?? 0)).radius(2)
        Text(`${item.rank ?? 0}`)
          .width(24)
          .fontSize(12)
          .fontColor(this.p().ink)
          .textAlign(TextAlign.Center)
      }
      .width(28)

      Row({ space: 8 }) {
        Image($rawfile(this.s.logoPath(item.team_id ?? ''))).width(22).height(22).objectFit(ImageFit.Contain)
        .sourceSize({ width: 96, height: 96 })
        Text(teamName(item))
          .fontSize(13)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(this.s.homeId === (item.team_id ?? '') ? this.p().accent : this.p().ink)
      }
      .layoutWeight(1)

      Text(`${item.gp ?? 0}`).width(28).fontSize(11).fontColor(this.p().inkSoft).textAlign(TextAlign.Center)
      Text(`${item.w ?? 0}/${item.d ?? 0}/${item.l ?? 0}`)
        .width(54)
        .fontSize(11)
        .fontColor(this.p().inkSoft)
        .textAlign(TextAlign.Center)
      Text(`${(item.gd ?? 0) > 0 ? '+' : ''}${item.gd ?? 0}`)
        .width(36)
        .fontSize(11)
        .fontColor(this.p().inkSoft)
        .textAlign(TextAlign.Center)
      Text(`${item.pts ?? 0}`)
        .width(36)
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .height(44)
    .padding({ left: 10, right: 12 })
    .backgroundColor(this.s.homeId === (item.team_id ?? '') ? this.p().accentSoft : Color.Transparent)
    .border({
      width: { top: this.isUcl() && ((item.rank ?? 0) === 9 || (item.rank ?? 0) === 25) ? 2 : 0 },
      color: withAlpha(this.p().ink, 0.28),
    })
  }

  build() {
    Column({ space: 10 }) {
      ClubHero()
      Column({ space: 8 }) {
        Row() {
          Column({ space: 2 }) {
            Text(t('赛事排名', 'Standings'))
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.p().ink)
            Text(this.isUcl()
            ? t('联赛阶段 · 36 队同榜 · 8 轮', 'League phase · 36 clubs · 8 rounds')
            : t('完整积分榜 · 主队行高亮', 'Full tables · your club highlighted'))
              .fontSize(11)
              .fontColor(this.p().muted)
            Row({ space: 6 }) {
              if (this.isUcl()) {
                Text(t('排序规则', 'Rules'))
                  .fontSize(9)
                  .fontColor(this.p().accent)
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .backgroundColor(this.p().accentSoft)
                  .borderRadius(8)
                  .onClick(() => {
                    this.showRules();
                  })
              }
              if (!this.isUcl() && this.total() >= 18) {
                Text(t('分区说明', 'Zones'))
                  .fontSize(9)
                  .fontColor(this.p().inkSoft)
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .backgroundColor(this.p().cardSoft)
                  .borderRadius(8)
                  .onClick(() => {
                    this.showZones();
                  })
              }
            }
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          if (this.canNear()) {
            Text(this.nearOnly ? t('完整榜', 'Full table') : t('主队附近', 'Near club'))
              .fontSize(10)
              .fontColor(this.nearOnly ? this.p().accent : this.p().inkSoft)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .backgroundColor(this.nearOnly ? withAlpha(this.p().accent, 0.14) : this.p().cardSoft)
              .borderRadius(11)
              .onClick(() => {
                this.nearOnly = !this.nearOnly;
              })
          }
        }
        .width('100%')
        DataStatusBar()

        Scroll() {
          Row({ space: 6 }) {
            ForEach(this.s.competitionKeys(), (key: string) => {
              McChip({
                label: compLabel(key),
                active: this.comp === key,
                onTap: () => {
                  this.comp = key;
                },
              })
            }, (key: string) => key)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
      }
      .width('100%')
      .padding(this.tk().cardPadding)
      .backgroundColor(this.s.surface())
      .backgroundEffect(this.s.cardEffect())
      .backgroundBlurStyle(this.s.cardBlur())
      .borderRadius(16)
      .border({ width: 1, color: this.s.edgeColor() })

      Row({ space: 8 }) {
        Column() {
          this.headerRow()
          List() {
            ForEach(this.chunk(0), (item: McStandingRow) => {
              ListItem() {
                this.row(item)
              }
            }, (item: McStandingRow) => `${this.comp}-${item.rank ?? 0}-${item.team_id ?? ''}`)
          }
          .divider({ strokeWidth: 1, color: withAlpha(this.p().line, 0.7) })
          .scrollBar(scrollBarState(this.s.layout))
          .onDidScroll((scrollOffset: number, state: ScrollState) => {
            if (Math.abs(scrollOffset) > 0.3) {
              this.s.noteScrollStart();
            }
          })
          .onScrollStop(() => {
            this.s.noteScrollStop();
          })
          .layoutWeight(1)
          .width('100%')
        }
        .layoutWeight(1)
        .height('100%')
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.cardEffect())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(16)
        .border({ width: 1, color: this.s.edgeColor() })

        if (this.split()) {
          Column() {
            this.headerRow()
            List() {
              ForEach(this.chunk(1), (item: McStandingRow) => {
                ListItem() {
                  this.row(item)
                }
              }, (item: McStandingRow) => `${this.comp}-${item.rank ?? 0}-${item.team_id ?? ''}`)
            }
            .divider({ strokeWidth: 1, color: withAlpha(this.p().line, 0.7) })
            .scrollBar(scrollBarState(this.s.layout))
            .onDidScroll((scrollOffset: number, state: ScrollState) => {
              if (Math.abs(scrollOffset) > 0.3) {
                this.s.noteScrollStart();
              }
            })
            .onScrollStop(() => {
              this.s.noteScrollStop();
            })
            .layoutWeight(1)
            .width('100%')
          }
          .layoutWeight(1)
          .height('100%')
          .backgroundColor(this.s.surface())
          .backgroundEffect(this.s.cardEffect())
          .backgroundBlurStyle(this.s.cardBlur())
          .borderRadius(16)
          .border({ width: 1, color: this.s.edgeColor() })
        }
      }
      .layoutWeight(1)
      .width('100%')
      .alignItems(VerticalAlign.Top)

      if (this.nearOnly && this.canNear()) {
        Text(t(`仅显示主队附近 5 队 · 点击展开完整 ${this.total()} 队积分榜`, `Showing 5 clubs near yours · tap for the full ${this.total()}`))
          .fontSize(10)
          .fontColor(this.p().accent)
          .width('100%')
          .textAlign(TextAlign.Center)
          .padding({ top: 6, bottom: 6 })
          .onClick(() => {
            this.nearOnly = false;
          })
      }

      Flex({ wrap: FlexWrap.Wrap }) {
        if (this.isUcl()) {
          Text(`● ${t('1-8 直接晋级16强', '1-8 direct to R16')}`).fontSize(9).fontColor(this.p().accent)
          Text(`● ${t('9-24 附加赛', '9-24 play-off')}`).fontSize(9).fontColor(this.p().info)
          Text(`● ${t('25-36 出局', '25-36 out')}`).fontSize(9).fontColor(this.p().danger)
        } else {
          Text(`● ${t('欧冠区', 'UCL')}`).fontSize(9).fontColor(this.p().accent).margin({ right: 8 })
          Text(`● ${t('欧联区', 'UEL')}`).fontSize(9).fontColor(this.p().info).margin({ right: 8 })
          Text(`● ${t('欧会杯', 'UECL')}`).fontSize(9).fontColor(this.p().success).margin({ right: 8 })
          if (this.total() >= 18) {
            Text(`● ${t('保级附加赛', 'Play-off')}`).fontSize(9).fontColor(this.p().warning).margin({ right: 8 })
          }
          Text(`● ${t('降级区', 'Relegation')}`).fontSize(9).fontColor(this.p().danger)
        }
        Blank()
        Text(t('数据为编译期快照', 'Bundled snapshot')).fontSize(9).fontColor(this.p().muted).margin({ left: 8 })
      }
      .width('100%')
      .padding({ left: 4, right: 4 })
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 12 + this.s.contentTop, bottom: 12 + this.s.contentBottom })
  }
}
