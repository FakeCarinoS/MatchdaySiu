import { AppStore, store } from '../model/Store';
import { moduleLabel, moduleShort } from '../common/I18n';
import { McPalette, withAlpha, motionCurve } from '../common/Theme';
import { moduleIcon } from '../common/Icons';

@ComponentV2
export struct FloatingDock {
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private items(): string[] {
    return this.s.dockList();
  }

  private slotWidth(): number {
    return 58;
  }

  private capsuleHeight(): number {
    return this.s.dockCollapsed ? 44 : 62;
  }

  private dockWidth(): number {
    return this.slotWidth() * this.items().length + 16;
  }

  @Builder
  dockItem(key: string) {
    Column({ space: this.s.dockCollapsed ? 0 : 2 }) {
      SymbolGlyph(moduleIcon(key, this.s.module === key))
        .fontSize(this.s.dockCollapsed ? 19 : 20)
        .fontColor([this.s.module === key ? Color.White : this.p().inkSoft])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
        .animation({ duration: 240, curve: motionCurve() })
      Text(moduleShort(key))
        .fontSize(this.s.dockCollapsed ? 9 : 10)
        .fontWeight(this.s.module === key ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(this.s.module === key ? Color.White : this.p().inkSoft)
        .textAlign(TextAlign.Center)
        .maxLines(1)
    }
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .borderRadius(18)
    .backgroundColor(this.s.module === key ? withAlpha(this.p().accent, 0.6) : Color.Transparent)
    .animation({ duration: 280, curve: motionCurve() })
    .accessibilityGroup(true)
    .accessibilityText(moduleLabel(key))
    .accessibilityLevel('yes')
    .onClick(() => {
      if (this.s.module !== key) {
        this.s.module = key;
      }
    })
  }

  build() {
    Row() {
      Row() {
        ForEach(this.items(), (key: string) => {
          this.dockItem(key)
        }, (key: string) => key)
      }
      .width(this.dockWidth())
      .height(this.capsuleHeight())
      .padding({ left: 4, right: 4, top: 2, bottom: 2 })
      .justifyContent(FlexAlign.SpaceEvenly)
      .alignItems(VerticalAlign.Center)
      .backgroundColor(withAlpha(this.p().card, this.s.frosted ? 0.78 : 0.96))
      .backgroundBlurStyle(this.s.cardBlur())
      .borderRadius(this.capsuleHeight() / 2)
      .border({ width: 1, color: this.s.edgeColor() })
      .shadow({ radius: 18, color: withAlpha('#04170F', 0.16), offsetX: 0, offsetY: 6 })
      .animation({ duration: 280, curve: motionCurve() })
    }
    .width('100%')
    .height(this.capsuleHeight() + 20)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
  }
}
