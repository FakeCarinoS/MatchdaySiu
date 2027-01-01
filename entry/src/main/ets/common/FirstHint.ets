import { AppStore, store } from '../model/Store';
import { McPalette, withAlpha } from './Theme';

@ComponentV2
export struct FirstHint {
  @Param hintId: string = '';
  @Param text: string = '';
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  build() {
    if (this.hintId.length > 0 && this.text.length > 0 && !this.s.hasHint(this.hintId)) {
      Row({ space: 8 }) {
        Text(this.text)
          .fontSize(10)
          .fontColor(this.p().inkSoft)
          .layoutWeight(1)
          .maxLines(2)
        Text('×')
          .width(30)
          .height(30)
          .textAlign(TextAlign.Center)
          .fontSize(15)
          .fontColor(this.p().muted)
          .accessibilityText('关闭提示')
          .accessibilityLevel('yes')
          .onClick(() => {
            this.s.markHintSeen(this.hintId);
          })
      }
      .width('100%')
      .padding({ left: 10, right: 4, top: 4, bottom: 4 })
      .backgroundColor(withAlpha(this.p().accent, 0.1))
      .borderRadius(10)
      .border({ width: 1, color: withAlpha(this.p().accent, 0.25) })
    }
  }
}
