import { AppStore, store } from '../model/Store';
import { McPalette } from '../common/Theme';
import { compLabel, t } from '../common/I18n';

@ComponentV2
export struct ClubHero {
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  build() {
    Row({ space: 10 }) {
      Image($rawfile(this.s.logoPath(this.s.homeId)))
        .sourceSize({ width: 96, height: 96 })
        .width(40)
        .height(40)
        .objectFit(ImageFit.Contain)
      Column({ space: 2 }) {
        Text(this.s.displayName(this.s.homeId))
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(`${compLabel(this.s.leagueOfHome())} · ${t('第', 'Rank ')}${this.s.homeTeam()?.rank ?? 0} · ${this.s.homeTeam()?.pts ?? 0}${t('分', ' pts')}`)
          .fontSize(11)
          .fontColor(this.p().muted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Button(t('切换主队', 'Switch club'))
        .fontSize(11)
        .height(30)
        .padding({ left: 12, right: 12 })
        .backgroundColor(this.p().chip)
        .fontColor(this.p().inkSoft)
        .border({ width: 1, color: this.s.edgeColor() })
        .stateEffect(true)
        .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.92 })
        .onClick(() => {
          this.s.teamPicker = true;
        })
    }
    .width('100%')
    .padding({ top: 4, bottom: 2 })
    .accessibilityGroup(true)
  }
}
