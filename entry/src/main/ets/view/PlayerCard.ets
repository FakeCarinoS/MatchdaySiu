import { McPlayer } from '../model/Types';
import { AppStore, store } from '../model/Store';
import { money, posLabel, t } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { PlayerRenamePanel } from './PlayerRenamePanel';

@ComponentV2
export struct PlayerCard {
  @Param player: McPlayer = {};
  @Param season: McPlayer = {};
  @Local s: AppStore = store();
  @Local nameOpen: boolean = false;

  private openNameEditor(): void {
    this.nameOpen = true;
  }

  @Builder
  nameSheet() {
    PlayerRenamePanel({
      player: this.player,
      onClose: () => {
        this.nameOpen = false;
      },
    })
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private seasonSource(): McPlayer {
    if (this.player.slot_minutes !== undefined) {
      return this.player;
    }
    return this.season;
  }

  private thousands(value: number): string {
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

  private positionLabel(): string {
    const source = this.seasonSource();
    if (source.slot_name !== undefined && source.slot_name.length > 0) {
      return source.slot_name;
    }
    return posLabel(this.player.position_name ?? '');
  }

  private footLabel(): string {
    if (this.player.foot === 'left') {
      return t('左脚', 'Left');
    }
    if (this.player.foot === 'right') {
      return t('右脚', 'Right');
    }
    return t('待补充', 'n/a');
  }

  private hasSlot(): boolean {
    const source = this.seasonSource();
    return source.slot_name !== undefined && source.slot_name.length > 0 && source.slot_minutes !== undefined;
  }

  private minutesText(): string {
    const source = this.seasonSource();
    const minutes = source.slot_minutes;
    if (minutes === undefined) {
      return '';
    }
    const prefix = source.slot_minutes_est ?? false ? '≈' : '';
    return `${prefix}${this.thousands(minutes)} ${t('分钟', 'min')}`;
  }

  private startsText(): string {
    const source = this.seasonSource();
    const starts = source.slot_starts ?? source.starts ?? this.player.starts ?? 0;
    return `${starts} ${t('次首发', 'starts')}`;
  }

  private isEstimated(): boolean {
    return this.seasonSource().slot_minutes_est ?? false;
  }

  private valueText(): string {
    const id = this.player.id ?? '';
    const value = this.s.playerValue(id);
    return value > 0 ? money(value) : '';
  }

  private yellowCards(): number {
    const hit = this.s.cardOf(this.player.id ?? '');
    return hit === undefined ? 0 : (hit.yellow ?? 0);
  }

  private redCards(): number {
    const hit = this.s.cardOf(this.player.id ?? '');
    return hit === undefined ? 0 : (hit.red ?? 0);
  }

  private hasCards(): boolean {
    return this.s.cardOf(this.player.id ?? '') !== undefined;
  }

  @Builder
  footPill(label: string, active: boolean) {
    Text(label)
      .fontSize(9)
      .fontColor(active ? this.p().onAccent : this.p().muted)
      .padding({ left: 7, right: 7, top: 3, bottom: 3 })
      .backgroundColor(active ? this.p().accent : this.s.surfaceSoft())
      .borderRadius(8)
      .border({ width: 1, color: active ? this.p().accent : this.p().line })
  }

  @Builder
  statCell(value: string, label: string) {
    Column({ space: 2 }) {
      Text(value)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
      Text(label)
        .fontSize(9)
        .fontColor(this.p().muted)
    }
    .layoutWeight(1)
    .padding({ top: 7, bottom: 6 })
    .borderRadius(10)
    .backgroundColor(this.s.surfaceSoft())
  }

  build() {
    Column({ space: 0 }) {
      Row({ space: 8 }) {
        Column({ space: 2 }) {
          Text(`${this.positionLabel()} · ${this.footLabel()}`)
            .fontSize(8.5)
            .fontColor(this.p().muted)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Row({ space: 4 }) {
            Text(this.s.playerName(this.player.id ?? '', this.player.name ?? ''))
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.p().ink)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            Text(t('改叫法', 'Rename'))
              .fontSize(9)
              .fontColor(this.p().accent)
              .padding({ left: 8, right: 8, top: 6, bottom: 6 })
              .backgroundColor(this.p().accentSoft)
              .borderRadius(8)
              .onClick(() => {
                this.openNameEditor();
              })
          }
          .width('100%')
          .height(34)
          .alignItems(VerticalAlign.Center)
          .onClick(() => {
            this.openNameEditor();
          })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(`#${this.player.jersey ?? '—'}`)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().onAccent)
          .padding({ left: 7, right: 7, top: 3, bottom: 3 })
          .backgroundColor(this.p().accent)
          .borderRadius(8)
      }
      .width('100%')
      .padding({ bottom: 8 })
      .border({ width: { bottom: 1 }, color: this.p().line })

      Row({ space: 6 }) {
        Text(`${this.player.age ?? '—'} ${t('岁', 'yrs')}`)
          .fontSize(10)
          .fontColor(this.p().inkSoft)
        Blank()
        Row({ space: 4 }) {
          this.footPill(t('左脚', 'L'), this.player.foot === 'left')
          this.footPill(t('右脚', 'R'), this.player.foot === 'right')
        }
      }
      .width('100%')
      .padding({ top: 8 })

      if (this.valueText().length > 0 || this.hasCards()) {
        Row({ space: 6 }) {
          if (this.valueText().length > 0) {
            Text(this.valueText())
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().ink)
            Text(t('身价', 'value'))
              .fontSize(8.5)
              .fontColor(this.p().muted)
          }
          Blank()
          if (this.hasCards()) {
            Text(`${this.yellowCards()}`)
              .fontSize(9)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.yellowCards() > 0 ? '#3B3020' : this.p().muted)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor(this.yellowCards() > 0 ? '#F3C445' : this.s.surfaceSoft())
              .borderRadius(6)
            Text(t('黄', 'Y'))
              .fontSize(8.5)
              .fontColor(this.p().muted)
            Text(`${this.redCards()}`)
              .fontSize(9)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.p().onAccent)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .backgroundColor(this.redCards() > 0 ? this.p().danger : this.p().scrim)
              .borderRadius(6)
            Text(t('红', 'R'))
              .fontSize(8.5)
              .fontColor(this.p().muted)
          }
        }
        .width('100%')
        .padding({ top: 6 })
      }

      if (this.hasSlot()) {
        Row({ space: 5 }) {
          Text(t('本季该位置', 'Season role'))
            .fontSize(9)
            .fontColor(this.p().muted)
          Blank()
          Text(this.minutesText())
            .fontSize(9.5)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().accent)
          Text(`/ ${this.startsText()}`)
            .fontSize(9)
            .fontColor(this.p().inkSoft)
            .maxLines(1)
        }
        .width('100%')
        .padding({ left: 8, right: 8, top: 6, bottom: 6 })
        .margin({ top: 8 })
        .borderRadius(9)
        .backgroundColor(this.s.surfaceSoft())
        .border({ width: 1, color: this.p().line })
      }

      Row({ space: 6 }) {
        this.statCell(`${this.player.appearances ?? 0}`, t('出场', 'Apps'))
        this.statCell(`${this.player.goals ?? 0}`, t('进球', 'Goals'))
        this.statCell(`${this.player.assists ?? 0}`, t('助攻', 'Assists'))
      }
      .width('100%')
      .padding({ top: 8 })

      Text(this.isEstimated()
        ? t('赛季累计 · 联赛 + 杯赛 + 欧冠 · ≈ 按出场估算', 'Season totals · league + cup + UCL · ≈ estimated')
        : t('赛季累计 · 联赛 + 杯赛 + 欧冠', 'Season totals · league + cup + UCL'))
        .fontSize(8.5)
        .fontColor(this.p().muted)
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ top: 7 })
    }
    .width(214)
    .padding({ left: 11, right: 11, top: 9, bottom: 8 })
    .backgroundColor(this.s.surfaceStrong())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(14)
    .border({ width: 1, color: this.s.edgeColor() })
    .shadow({ radius: 18, color: this.p().shadow, offsetY: 6 })
    .bindSheet($$this.nameOpen, this.nameSheet(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.s.surface(),
    })
  }
}
