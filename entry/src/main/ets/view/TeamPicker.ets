import { AppStore, store } from '../model/Store';
import { McTeamRef } from '../model/Types';
import { compLabel, t, teamName } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { scrollBarState } from '../common/Responsive';
import { McChip } from '../common/McChip';

@ComponentV2
export struct TeamPicker {
  @Local s: AppStore = store();
  @Local query: string = '';
  @Local league: string = 'all';
  @Param close: () => void = () => {};

  private p(): McPalette {
    return this.s.themePalette();
  }

  private listKey: string = '';
  private listCache: McTeamRef[] = [];

  private leagueKeys(): string[] {
    const out: string[] = [];
    const all = this.s.teams();
    for (let i = 0; i < all.length; i++) {
      const key = all[i].league ?? '';
      if (key.length > 0 && out.indexOf(key) < 0) {
        out.push(key);
      }
    }
    return out;
  }

  private list(): McTeamRef[] {
    const all = this.s.teams();
    const key = `${this.query}|${this.league}|${this.s.homeId}|${all.length}`;
    if (key === this.listKey) {
      return this.listCache;
    }
    const q = this.query.trim().toLowerCase();
    const out: McTeamRef[] = [];
    for (let i = 0; i < all.length; i++) {
      const team = all[i];
      if (this.league !== 'all' && (team.league ?? '') !== this.league) {
        continue;
      }
      if (q.length === 0) {
        out.push(team);
        continue;
      }
      const zh = (team.name ?? '').toLowerCase();
      const en = (team.name_en ?? '').toLowerCase();
      const abbr = (team.abbr ?? '').toLowerCase();
      if (zh.indexOf(q) >= 0 || en.indexOf(q) >= 0 || abbr.indexOf(q) >= 0) {
        out.push(team);
      }
    }
    this.listKey = key;
    this.listCache = out;
    return out;
  }

  build() {
    Column({ space: 10 }) {
      Row() {
        Text(t('切换主队', 'Switch club'))
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().ink)
        Blank()
        Text(`${this.list().length} ${t('支球队', 'clubs')}`)
          .fontSize(10)
          .fontColor(this.p().muted)
          .padding({ right: 34 })
      }
      .width('100%')

      TextInput({ text: this.query, placeholder: this.s.text('search_club_placeholder', '搜索球队名称或缩写', 'Search club name or abbreviation') })
        .height(38)
        .fontSize(13)
        .backgroundColor(this.p().cardSoft)
        .onChange((value: string) => {
          this.query = value;
        })

      Scroll() {
        Row({ space: 6 }) {
          McChip({
            label: t('全部', 'All'),
            active: this.league === 'all',
            compactMode: true,
            onTap: () => {
              this.league = 'all';
            },
          })
          ForEach(this.leagueKeys(), (key: string) => {
            McChip({
              label: compLabel(key),
              active: this.league === key,
              compactMode: true,
              onTap: () => {
                this.league = key;
              },
            })
          }, (key: string) => key)
        }
        .padding({ left: 2, right: 2 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      if (this.list().length === 0) {
        Column({ space: 4 }) {
          Text(t('没有匹配的球队', 'No club found'))
            .fontSize(13)
            .fontColor(this.p().inkSoft)
          Text(t('试试中文名、英文名或缩写', 'Try a Chinese name, English name or abbreviation'))
            .fontSize(10)
            .fontColor(this.p().muted)
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 6 }) {
          ForEach(this.list(), (team: McTeamRef) => {
            ListItem() {
              Row({ space: 10 }) {
                Image($rawfile(this.s.logoPath(this.s.teamIdOf(team))))
                .sourceSize({ width: 96, height: 96 })
                  .width(30)
                  .height(30)
                  .objectFit(ImageFit.Contain)
                Column({ space: 2 }) {
                  Text(teamName(team))
                    .fontSize(14)
                    .fontColor(this.p().ink)
                  Text(`${compLabel(team.league ?? '')} · ${t('第', 'Rank ')}${team.rank ?? 0} · ${team.pts ?? 0}${t('分', ' pts')}`)
                    .fontSize(10)
                    .fontColor(this.p().muted)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                if (this.s.homeId === this.s.teamIdOf(team)) {
                  Text(t('当前', 'Current'))
                    .fontSize(10)
                    .fontColor(this.p().onAccent)
                    .padding({ left: 8, right: 8, top: 2, bottom: 2 })
                    .backgroundColor(this.p().accent)
                    .borderRadius(10)
                }
              }
              .width('100%')
              .padding(8)
              .backgroundColor(this.s.surface())
              .borderRadius(10)
              .border({ width: 1, color: this.p().line })
              .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
              .hoverEffect(HoverEffect.Auto)
              .onClick(() => {
                this.s.setHome(this.s.teamIdOf(team));
                this.close();
              })
            }
          }, (team: McTeamRef) => this.s.teamIdOf(team))
        }
        .layoutWeight(1)
        .lanes(this.s.layout === 'compact' ? 1 : 2, 6)
        .cachedCount(8)
        .scrollBar(scrollBarState(this.s.layout))
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor(this.s.surface())
  }
}
