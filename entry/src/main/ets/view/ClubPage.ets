import { McHonor } from '../model/Types';
import { AppStore, store } from '../model/Store';
import { money, t, teamName } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { McVisualTokens, visualTokens } from '../common/VisualTokens';
import { scrollBarState } from '../common/Responsive';
import { ClubHero } from '../view/ClubHero';

@ComponentV2
export struct ClubPage {
  @Local s: AppStore = store();
  @Local showAll: boolean = false;

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private honors(): McHonor[] {
    const club = this.s.club(this.s.homeId);
    return club?.honors ?? [];
  }

  private officialName(): string {
    const profile = this.s.club(this.s.homeId)?.profile;
    const raw = profile?.official_name ?? '';
    if (raw.length === 0) {
      return '-';
    }
    const local = this.s.clubName(raw);
    if (this.s.resolvedLang() === 'zh' && local === raw) {
      return this.s.displayName(this.s.homeId);
    }
    return local;
  }

  private countryCity(): string {
    const profile = this.s.club(this.s.homeId)?.profile;
    const country = this.s.countryName(profile?.country ?? '');
    const city = this.s.cityName(profile?.city ?? '');
    return `${country.length > 0 ? country : '-'} · ${city.length > 0 ? city : '-'}`;
  }

  private stadiumText(): string {
    const profile = this.s.club(this.s.homeId)?.profile;
    const raw = profile?.stadium ?? '';
    const name = raw.length > 0 ? this.s.stadiumName(raw) : '-';
    return `${name} (${profile?.capacity ?? 0})`;
  }

  @Builder
  infoRow(label: string, value: string) {
    Row() {
      Text(label).fontSize(11).fontColor(this.p().muted).width(96)
      Text(value)
        .fontSize(12)
        .fontColor(this.p().ink)
        .layoutWeight(1)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
    .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
  }

  @Builder
  honorRow(item: McHonor, index: number) {
    Row({ space: 10 }) {
      Text(`${index + 1}`)
        .fontSize(11)
        .fontColor(this.p().muted)
        .width(20)
        .textAlign(TextAlign.Center)
      Column({ space: 2 }) {
        Text(item.title ?? '')
          .fontSize(12)
          .fontColor(this.p().ink)
          .maxLines(2)
        Text((item.years ?? []).slice(0, 8).join(' · '))
          .fontSize(9)
          .fontColor(this.p().muted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(`${item.count ?? 0}`)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().accent)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
  }

  build() {
    Scroll() {
      Row() {
        Blank()
        Column({ space: 10 }) {
        ClubHero()
        Row({ space: 12 }) {
          Image($rawfile(this.s.logoPath(this.s.homeId)))
          .sourceSize({ width: 96, height: 96 })
            .width(58)
            .height(58)
            .objectFit(ImageFit.Contain)
          Column({ space: 3 }) {
            Text(teamName(this.s.homeTeam()))
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.p().ink)
            Text(this.officialName() === '-' ? '' : this.officialName())
              .fontSize(10)
              .fontColor(this.p().muted)
            Row({ space: 6 }) {
              ForEach(this.s.club(this.s.homeId)?.profile?.colors ?? [], (color: string) => {
                Rect().width(12).height(12).radius(6).fill(color)
              }, (color: string) => color)
            }
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')
        .padding(this.tk().cardPadding)
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.cardEffect())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(16)
        .border({ width: 1, color: this.s.edgeColor() })

        Column({ space: 0 }) {
          Text(t('俱乐部资料', 'Club profile'))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().ink)
            .width('100%')
            .padding({ bottom: 6 })
          this.infoRow(t('全称', 'Official name'), this.officialName())
          this.infoRow(t('国家 / 城市', 'Country / city'), this.countryCity())
          this.infoRow(t('主场', 'Stadium'), this.stadiumText())
          this.infoRow(t('主教练', 'Coach'),
            this.s.coachName(this.s.club(this.s.homeId)?.profile?.coach?.id ?? '',
              this.s.club(this.s.homeId)?.profile?.coach?.name ?? '-'))
          this.infoRow(t('阵容', 'Squad'), `${this.s.club(this.s.homeId)?.profile?.squad?.size ?? 0} · ${t('平均年龄', 'Avg age')} ${this.s.club(this.s.homeId)?.profile?.squad?.averageAge ?? 0}`)
          this.infoRow(t('总身价', 'Market value'), money(this.s.club(this.s.homeId)?.profile?.market_value ?? 0))
          this.infoRow(t('官网', 'Website'), this.s.club(this.s.homeId)?.profile?.website ?? '-')
        }
        .width('100%')
        .padding(this.tk().cardPadding)
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.cardEffect())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(16)
        .border({ width: 1, color: this.s.edgeColor() })

        Column({ space: 0 }) {
          Row() {
            Text(t('荣誉室', 'Honours'))
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().ink)
            Blank()
            if (this.honors().length > 8) {
              Text(this.showAll ? t('收起', 'Less') : t('展开', 'All'))
                .fontSize(10)
                .fontColor(this.p().accent)
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
                .onClick(() => {
                  this.showAll = !this.showAll;
                })
            }
          }
          .width('100%')
          .padding({ bottom: 4 })
          ForEach(this.honors().slice(0, this.showAll ? 100 : 8), (item: McHonor, index: number) => {
            this.honorRow(item, index)
          }, (item: McHonor, index: number) => `${item.title ?? ''}-${index}`)
        }
        .width('100%')
        .padding(this.tk().cardPadding)
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.cardEffect())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(16)
        .border({ width: 1, color: this.s.edgeColor() })
        Blank().height(16)
      }
      .width('100%')
      .constraintSize({ maxWidth: 960 })
      .padding({ left: 16, right: 16, top: 12 + this.s.contentTop, bottom: 12 + this.s.contentBottom })
        Blank()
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
  }
}
