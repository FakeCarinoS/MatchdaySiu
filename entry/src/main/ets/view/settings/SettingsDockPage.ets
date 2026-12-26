import { AppStore, store } from '../../model/Store';
import { MODULES } from '../../model/StoreConfig';
import { moduleLabel, moduleShort, t } from '../../common/I18n';
import { McPalette, withAlpha } from '../../common/Theme';
import { McChip } from '../../common/McChip';

@ComponentV2
export struct SettingsDockPage {
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  @Builder
  sectionTitle(title: string, desc: string) {
    Column({ space: 3 }) {
      Text(title)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
      if (desc.length > 0) {
        Text(desc)
          .fontSize(10)
          .fontColor(this.p().muted)
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }

  build() {
    Column({ space: 10 }) {
      this.sectionTitle(t(`已选 ${this.s.dockList().length}/5`, `${this.s.dockList().length}/5 selected`),
        t('主页固定首位不可移除，其余顺序即底栏顺序', 'Home stays pinned first; the rest keep this order'))
      ForEach(this.s.dockList(), (key: string, index: number) => {
        Row({ space: 8 }) {
          Text(moduleShort(key))
            .fontSize(10)
            .fontColor(this.p().accent)
            .width(34)
          Text(moduleLabel(key))
            .fontSize(12)
            .fontColor(this.p().ink)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('↑')
            .fontSize(13)
            .fontColor(index <= 1 ? this.p().muted : this.p().inkSoft)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.s.dockMove(index, index - 1);
            })
          Text('↓')
            .fontSize(13)
            .fontColor(index === this.s.dockList().length - 1 ? this.p().muted : this.p().inkSoft)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.s.dockMove(index, index + 1);
            })
          Text('×')
            .fontSize(13)
            .fontColor((key === 'settings' || key === 'home') ? this.p().muted
              : (this.s.dockCanRemove() ? '#C0392B' : this.p().muted))
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              if (key === 'home') {
                this.toast(t('主页固定首位，不可移除', 'Home stays pinned first'));
                return;
              }
              if (key === 'settings') {
                this.toast(t('“我的”常驻底栏，不可移除', '"Me" stays pinned in the dock'));
                return;
              }
              if (!this.s.dockToggle(key)) {
                this.toast(t('底栏至少保留 2 个板块', 'Keep at least 2 sections'));
              }
            })
        }
        .width('100%')
        .padding({ top: 4, bottom: 4 })
        .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
      }, (key: string) => key)

      Text(t('其他板块', 'Other sections'))
        .fontSize(10)
        .fontColor(this.p().muted)
        .width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(MODULES, (key: string) => {
          Column() {
            McChip({
              label: moduleLabel(key),
              active: this.s.dockHas(key),
              compactMode: true,
              onTap: () => {
                if (this.s.dockHas(key)) {
                  if (!this.s.dockToggle(key)) {
                    this.toast(t('底栏至少保留 2 个板块', 'Keep at least 2 sections'));
                  }
                } else {
                  if (!this.s.dockToggle(key)) {
                    this.toast(t('底栏最多 5 个板块，请先移除一个', 'Dock holds up to 5 sections'));
                  }
                }
              },
            })
          }
          .margin({ right: 8, bottom: 8 })
        }, (key: string) => key)
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(18)
    .border({ width: 1, color: this.s.edgeColor() })
  }
}
