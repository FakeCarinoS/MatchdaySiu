import { AppStore, store } from '../model/Store';
import { moduleLabel, moduleShort } from '../common/I18n';
import { McPalette, withAlpha, motionCurve } from '../common/Theme';
import { immersiveMaterial } from '../common/Immersive';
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

  private activeIndex(): number {
    const index = this.items().indexOf(this.s.module);
    return index < 0 ? 0 : index;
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
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .width('100%')
    .height('100%')
    .borderRadius(18)
    .backgroundColor(this.s.module === key ? withAlpha(this.p().accent, 0.6) : Color.Transparent)
    .animation({ duration: 280, curve: motionCurve() })
    .accessibilityGroup(true)
    .accessibilityText(moduleLabel(key))
    .accessibilityLevel('yes')
  }

  build() {
    Row() {
      Tabs({ barPosition: BarPosition.End, index: this.activeIndex() }) {
        ForEach(this.items(), (key: string) => {
          TabContent() {
          }.tabBar(this.dockItem(key))
        }, (key: string) => key)
      }
      .barMode(BarMode.Fixed)
      .barOverlap(true)
      .barHeight(this.capsuleHeight())
      .barBackgroundColor(Color.Transparent)
      .barFloatingStyle({
        barWidth: {
          smallBarWidth: this.dockWidth(),
          mediumBarWidth: this.dockWidth(),
          largeBarWidth: this.dockWidth(),
        },
        barSideMargin: 8,
        barBottomMargin: 4,
        maskColor: Color.Transparent,
        systemMaterial: immersiveMaterial(this.s.imStyle, true, true),
      })
      .width(this.dockWidth() + 16)
      .height(this.capsuleHeight() + 20)
      .onChange((index: number) => {
        const list = this.items();
        if (index < 0 || index >= list.length) {
          return;
        }
        if (index === this.activeIndex()) {
          return;
        }
        if (list[index] !== this.s.module) {
          this.s.module = list[index];
        }
      })
      .animation({ duration: 320, curve: motionCurve() })
    }
    .width('100%')
    .height(this.capsuleHeight() + 20)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
  }
}
