import { AppStore, store } from '../model/Store';
import { McPalette, palette, withAlpha } from './Theme';
import { tapFeedback } from './Haptic';

@ComponentV2
export struct McChip {
  @Param label: string = '';
  @Param active: boolean = false;
  @Param variant: string = 'pill';
  @Param tone: string = '';
  @Param compactMode: boolean = false;
  @Event onTap: () => void = () => {
  };
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private toneColor(): string {
    return this.tone.length > 0 ? this.tone : this.p().accent;
  }

  private fontSize(): number {
    return this.compactMode ? 11 : 12;
  }

  private horizontalPad(): number {
    return this.compactMode ? 10 : 12;
  }

  private verticalPad(): number {
    return this.compactMode ? 8 : 9;
  }

  private cornerRadius(): number {
    return this.variant === 'segment' ? 9 : 20;
  }

  private shadowColor(): string {
    return withAlpha(this.toneColor(), this.active ? 0.42 : 0.12);
  }

  build() {
    Text(this.label)
      .fontSize(this.fontSize())
      .fontWeight(this.active ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(this.active ? this.p().onAccent : this.p().inkSoft)
      .padding({ left: this.horizontalPad(), right: this.horizontalPad(), top: this.verticalPad(), bottom: this.verticalPad() })
      .backgroundColor(this.active ? this.toneColor() : this.p().chip)
      .borderRadius(this.cornerRadius())
      .border({
        width: this.active ? 1 : 1,
        color: this.active ? withAlpha(this.p().onAccent, 0.34) : withAlpha(this.p().ink, 0.06),
      })
      .shadow({
        radius: this.active ? 12 : 0,
        color: this.shadowColor(),
        offsetY: this.active ? 4 : 0,
      })
      .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.9 })
      .hoverEffect(HoverEffect.Auto)
      .animation({ duration: 200, curve: Curve.FastOutSlowIn })
      .accessibilityGroup(true)
      .accessibilityText(this.label)
      .accessibilityLevel('yes')
      .onClick(() => {
        tapFeedback();
        this.onTap();
      })
  }
}

@ComponentV2
export struct McChipRow {
  @Param labels: string[] = [];
  @Param actives: boolean[] = [];
  @Param variant: string = 'pill';
  @Event onPick: (index: number) => void = () => {
  };
  @Local s: AppStore = store();

  build() {
    Row({ space: 6 }) {
      ForEach(this.labels, (label: string, index: number) => {
        McChip({
          label: label,
          active: this.actives[index] ?? false,
          variant: this.variant,
          onTap: () => {
            this.onPick(index);
          },
        })
      }, (label: string, index: number) => `${index}-${label}`)
    }
  }
}
