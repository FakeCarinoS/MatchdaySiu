import { AppStore, store } from '../model/Store';
import { McPalette, withAlpha } from './Theme';
import { tapFeedback } from './Haptic';

@ComponentV2
export struct McActionButton {
  @Param label: string = '';
  @Param active: boolean = false;
  @Event onTap: () => void = () => {
  };
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  build() {
    Text(this.label)
      .fontSize(11.5)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.active ? Color.White : this.p().inkSoft)
      .textAlign(TextAlign.Center)
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .constraintSize({ minHeight: 38, minWidth: 52 })
      .backgroundColor(this.active ? this.p().accent : this.p().chip)
      .borderRadius(14)
      .border({ width: 1, color: this.active ? withAlpha('#FFFFFF', 0.3) : this.s.edgeColor() })
      .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
      .accessibilityGroup(true)
      .accessibilityText(this.label)
      .accessibilityLevel('yes')
      .onClick(() => {
        tapFeedback();
        this.onTap();
      })
  }
}
