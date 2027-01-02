import { AppStore, store } from '../model/Store';
import { McPalette, palette, withAlpha } from './Theme';
import { tapFeedback } from './Haptic';

@ComponentV2
export struct McButton {
  @Param label: string = '';
  @Param kind: string = 'primary';
  @Param btnHeight: number = 34;
  @Param wide: boolean = false;
  @Param btnEnabled: boolean = true;
  @Event onTap: () => void = () => {
  };
  @Local s: AppStore = store();
  @Local pressed: boolean = false;

  private p(): McPalette {
    return this.s.themePalette();
  }

  private fill(): string {
    if (this.kind === 'ghost') {
      return withAlpha(this.p().ink, 0.06);
    }
    if (this.kind === 'danger') {
      return this.p().danger;
    }
    return this.p().accent;
  }

  private inkColor(): ResourceColor {
    return this.kind === 'ghost' ? this.p().ink : this.p().onAccent;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Text(this.label)
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.inkColor())
        .maxLines(1)
      if (this.pressed && this.kind !== 'ghost') {
        Column()
          .width('100%')
          .height('100%')
          .borderRadius(this.btnHeight / 2)
          .linearGradient({
            angle: 120,
            colors: [[withAlpha('#FFFFFF', 0.34), 0.0], [withAlpha('#FFFFFF', 0.0), 0.55]],
          })
      }
    }
    .height(this.btnHeight)
    .constraintSize({ minWidth: this.btnHeight * 2 })
    .width(this.wide ? '100%' : undefined)
    .padding({ left: 16, right: 16 })
    .backgroundColor(this.fill())
    .borderRadius(this.btnHeight / 2)
    .border({ width: 1, color: withAlpha(this.p().onAccent, this.kind === 'ghost' ? 0.1 : 0.26) })
    .shadow({
      radius: this.pressed ? 6 : 14,
      color: withAlpha(this.kind === 'danger' ? this.p().danger : this.p().accent, this.kind === 'ghost' ? 0 : 0.34),
      offsetY: this.pressed ? 1 : 5,
    })
    .scale({ x: this.pressed ? 0.96 : 1, y: this.pressed ? 0.96 : 1 })
    .opacity(this.btnEnabled ? 1 : 0.5)
    .animation({ duration: 160, curve: Curve.FastOutSlowIn })
    .onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) {
        this.pressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
    .accessibilityGroup(true)
    .accessibilityText(this.label)
    .accessibilityLevel('yes')
    .onClick(() => {
      if (this.btnEnabled) {
        tapFeedback();
        this.onTap();
      }
    })
  }
}

@ComponentV2
export struct McIconButton {
  @Param glyph: string = '';
  @Param btnSize: number = 34;
  @Param active: boolean = false;
  @Event onTap: () => void = () => {
  };
  @Local s: AppStore = store();
  @Local pressed: boolean = false;

  private p(): McPalette {
    return this.s.themePalette();
  }

  build() {
    Text(this.glyph)
      .fontSize(this.btnSize * 0.4)
      .fontColor(this.active ? this.p().onAccent : this.p().inkSoft)
      .textAlign(TextAlign.Center)
      .width(this.btnSize)
      .height(this.btnSize)
      .borderRadius(this.btnSize / 2)
      .backgroundColor(this.active ? this.p().accent : withAlpha(this.p().ink, 0.06))
      .border({ width: 1, color: withAlpha(this.p().onAccent, 0.18) })
      .scale({ x: this.pressed ? 0.88 : 1, y: this.pressed ? 0.88 : 1 })
      .animation({ duration: 140, curve: Curve.FastOutSlowIn })
      .hoverEffect(HoverEffect.Auto)
      .onTouch((event: TouchEvent) => {
        this.pressed = event.type === TouchType.Down;
      })
      .accessibilityGroup(true)
      .accessibilityText(this.glyph)
      .accessibilityLevel('yes')
      .onClick(() => {
        tapFeedback();
        this.onTap();
      })
  }
}
