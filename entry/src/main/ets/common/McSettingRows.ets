import { uiMaterial } from '@kit.ArkUI';
import { AppStore, store } from '../model/Store';
import { McPalette, withAlpha } from './Theme';
import { McVisualTokens, visualTokens } from './VisualTokens';
import { immersiveMaterial } from './Immersive';
import { moduleIcon } from './Icons';
import { McChip } from './McChip';

export interface McChoiceItem {
  value: string;
  label: string;
}

@ComponentV2
export struct McSectionHeader {
  @Param title: string = '';
  @Param desc: string = '';
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tokens(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  build() {
    Column({ space: 3 }) {
      Text(this.title)
        .fontSize(this.tokens().sectionTitle)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
      if (this.desc.length > 0) {
        Text(this.desc)
          .fontSize(this.tokens().caption)
          .fontColor(this.p().muted)
          .lineHeight(this.tokens().caption * 1.35 * this.tokens().lineHeightScale)
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }
}

@ComponentV2
export struct McPageHeader {
  @Param title: string = '';
  @Event onBack: () => void = () => {
  };
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tokens(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  build() {
    Row({ space: this.tokens().itemGap }) {
      Row() {
        Text('‹')
          .fontSize(this.tokens().title + 5)
          .fontColor(this.p().ink)
      }
      .width(34)
      .height(34)
      .justifyContent(FlexAlign.Center)
      .borderRadius(17)
      .backgroundColor(withAlpha(this.p().card, 0.5))
      .onClick(() => {
        this.onBack();
      })
      Text(this.title)
        .fontSize(this.tokens().title)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ bottom: 4 })
  }
}

@ComponentV2
export struct McSwitchRow {
  @Param label: string = '';
  @Param desc: string = '';
  @Param rowValue: boolean = false;
  @Event onChanged: (checked: boolean) => void = (checked: boolean) => {
  };
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tokens(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private mat(): uiMaterial.ImmersiveMaterial {
    return immersiveMaterial(this.s.imStyle, false, false);
  }

  build() {
    Row({ space: this.tokens().itemGap }) {
      Column({ space: 2 }) {
        Text(this.label)
          .fontSize(this.tokens().body)
          .fontColor(this.p().ink)
        if (this.desc.length > 0) {
          Text(this.desc)
            .fontSize(this.tokens().tiny)
            .fontColor(this.p().muted)
            .lineHeight(this.tokens().tiny * 1.35 * this.tokens().lineHeightScale)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: this.rowValue })
        .systemMaterial(this.mat())
        .selectedColor(this.p().accent)
        .onChange((checked: boolean) => {
          this.onChanged(checked);
        })
    }
    .width('100%')
    .constraintSize({ minHeight: this.tokens().rowMinHeight })
    .padding({ top: this.tokens().rowPaddingY, bottom: this.tokens().rowPaddingY })
  }
}

@ComponentV2
export struct McEntryRow {
  @Param icon: string = '';
  @Param title: string = '';
  @Param desc: string = '';
  @Param summary: string = '';
  @Event onTap: () => void = () => {
  };
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tokens(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  build() {
    Row({ space: this.tokens().itemGap + 2 }) {
      Column() {
        SymbolGlyph(moduleIcon(this.icon.length > 0 ? this.icon : 'about', true))
          .fontSize(this.tokens().iconBox * 0.54)
          .fontColor([this.p().accent])
      }
      .width(this.tokens().iconBox)
      .height(this.tokens().iconBox)
      .justifyContent(FlexAlign.Center)
      .borderRadius(this.tokens().chipRadius)
      .backgroundColor(this.p().accentSoft)
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(this.tokens().body)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.desc.length > 0) {
          Text(this.desc)
            .fontSize(this.tokens().tiny)
            .fontColor(this.p().muted)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (this.summary.length > 0) {
        Text(this.summary)
          .fontSize(this.tokens().caption)
          .fontColor(this.p().muted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      Text('›')
        .fontSize(this.tokens().sectionTitle)
        .fontColor(this.p().muted)
    }
    .width('100%')
    .constraintSize({ minHeight: this.tokens().rowMinHeight })
    .padding({ top: this.tokens().rowPaddingY, bottom: this.tokens().rowPaddingY })
    .onClick(() => {
      this.onTap();
    })
  }
}

@ComponentV2
export struct McChoiceRow {
  @Param label: string = '';
  @Param desc: string = '';
  @Param items: McChoiceItem[] = [];
  @Param selected: string = '';
  @Event onPick: (value: string) => void = (value: string) => {
  };
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tokens(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  build() {
    Column({ space: this.tokens().itemGap }) {
      if (this.label.length > 0) {
        Column({ space: 2 }) {
          Text(this.label)
            .fontSize(this.tokens().body)
            .fontColor(this.p().ink)
          if (this.desc.length > 0) {
            Text(this.desc)
              .fontSize(this.tokens().tiny)
              .fontColor(this.p().muted)
          }
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
      }
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.items, (item: McChoiceItem) => {
          Column() {
            McChip({
              label: item.label,
              active: this.selected === item.value,
              compactMode: true,
              onTap: () => {
                this.onPick(item.value);
              },
            })
          }
          .margin({ right: 8, bottom: 6 })
        }, (item: McChoiceItem) => `${item.value}-${item.label}`)
      }
      .width('100%')
    }
    .width('100%')
    .padding({ top: 2, bottom: 2 })
  }
}

@ComponentV2
export struct McInputRow {
  @Param label: string = '';
  @Param inputValue: string = '';
  @Param hint: string = '';
  @Event onChanged: (text: string) => void = (text: string) => {
  };
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tokens(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  build() {
    Row({ space: this.tokens().itemGap }) {
      Text(this.label)
        .fontSize(this.tokens().small)
        .fontColor(this.p().inkSoft)
        .width(78)
      TextInput({ text: this.inputValue, placeholder: this.hint })
        .height(this.tokens().inputHeight)
        .fontSize(this.tokens().body)
        .layoutWeight(1)
        .backgroundColor(this.p().cardSoft)
        .borderRadius(this.tokens().chipRadius)
        .onChange((text: string) => {
          this.onChanged(text);
        })
    }
    .width('100%')
    .constraintSize({ minHeight: this.tokens().rowMinHeight })
  }
}

@ComponentV2
export struct McSliderRow {
  @Param label: string = '';
  @Param sliderValue: number = 0;
  @Param minValue: number = 0;
  @Param maxValue: number = 100;
  @Param sliderStep: number = 1;
  @Param valueText: string = '';
  @Event onChanged: (value: number) => void = (value: number) => {
  };
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tokens(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private mat(): uiMaterial.ImmersiveMaterial {
    return immersiveMaterial(this.s.imStyle, false, false);
  }

  build() {
    Row({ space: this.tokens().itemGap }) {
      Text(this.label)
        .fontSize(this.tokens().small)
        .fontColor(this.p().inkSoft)
        .width(64)
      Slider({ value: this.sliderValue, min: this.minValue, max: this.maxValue, step: this.sliderStep })
        .layoutWeight(1)
        .systemMaterial(this.mat())
        .selectedColor(this.p().accent)
        .onChange((value: number) => {
          this.onChanged(value);
        })
      if (this.valueText.length > 0) {
        Text(this.valueText)
          .fontSize(this.tokens().caption)
          .fontColor(this.p().muted)
          .width(42)
          .textAlign(TextAlign.End)
      }
    }
    .width('100%')
    .constraintSize({ minHeight: this.tokens().rowMinHeight })
  }
}

@ComponentV2
export struct McEmptyState {
  @Param title: string = '';
  @Param desc: string = '';
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tokens(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  build() {
    Column({ space: 6 }) {
      Text(this.title)
        .fontSize(this.tokens().body)
        .fontColor(this.p().inkSoft)
      if (this.desc.length > 0) {
        Text(this.desc)
          .fontSize(this.tokens().caption)
          .fontColor(this.p().muted)
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .padding(this.tokens().cardPadding + 6)
    .alignItems(HorizontalAlign.Center)
  }
}
