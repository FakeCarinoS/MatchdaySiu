import { AppStore, store } from '../model/Store';
import { McPalette, withAlpha } from './Theme';
import { McVisualTokens, visualTokens } from './VisualTokens';

@ComponentV2
export struct McCard {
  @Param tone: string = 'normal';
  @Param clickable: boolean = false;
  @Param padExtra: number = 0;
  @Event onTap: () => void = () => {
  };
  @BuilderParam content: () => void = this.defaultContent;
  @Local s: AppStore = store();

  @Builder
  defaultContent() {
  }

  private tokens(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private cardBg(): string {
    if (this.tone === 'soft') {
      return this.s.surfaceSoft();
    }
    if (this.tone === 'strong') {
      return this.s.surfaceStrong();
    }
    if (this.tone === 'accent') {
      return withAlpha(this.p().accent, 0.12);
    }
    return this.s.surface();
  }

  private cardBorder(): string {
    if (this.tone === 'accent') {
      return withAlpha(this.p().accent, 0.4);
    }
    return this.s.edgeColor();
  }

  build() {
    Column({ space: this.tokens().itemGap }) {
      this.content()
    }
    .width('100%')
    .padding(this.tokens().cardPadding + this.padExtra)
    .backgroundColor(this.cardBg())
    .backgroundEffect(this.tone === 'strong' ? this.s.rowEffect() : this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(this.tokens().cardRadius)
    .border({ width: 1, color: this.cardBorder() })
    .onClick(() => {
      if (this.clickable) {
        this.onTap();
      }
    })
  }
}
