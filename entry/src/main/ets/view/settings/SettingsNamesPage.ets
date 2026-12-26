import { AppStore, store } from '../../model/Store';
import { t } from '../../common/I18n';
import { McPalette } from '../../common/Theme';
import { McButton } from '../../common/McButton';
import { McCustomNameView } from '../../model/Types';

@ComponentV2
export struct SettingsNamesPage {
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
      this.sectionTitle(t('球员叫法', 'Player names'),
        t('仅保存在本机；在球员详情卡点“改叫法”添加，中英文界面都会使用该叫法',
          'Saved locally only; add from the Rename button on a player card. Used in both Chinese and English UI.'))
      if (this.s.customNameList().length === 0) {
        Column({ space: 6 }) {
          Text(t('还没有自定义叫法', 'No custom names yet'))
            .fontSize(13)
            .fontColor(this.p().inkSoft)
          Text(t('在阵容或主队数据里点开球员，点击名字旁的“改叫法”即可添加',
            'Open a player in Squad or Team data and tap Rename next to the name to add one'))
            .fontSize(10)
            .fontColor(this.p().muted)
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .padding(24)
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.cardEffect())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(18)
        .border({ width: 1, color: this.s.edgeColor() })
      } else {
        Column({ space: 2 }) {
          ForEach(this.s.customNameList(), (item: McCustomNameView) => {
            Row({ space: 8 }) {
              Column({ space: 2 }) {
                Text(item.display)
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.p().ink)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(item.source.length > 0 ? item.source : item.aliasKey)
                  .fontSize(9)
                  .fontColor(this.p().muted)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Text(t('恢复默认', 'Use default'))
                .fontSize(10)
                .fontColor(this.p().accent)
                .padding({ left: 8, right: 8, top: 5, bottom: 5 })
                .backgroundColor(this.p().accentSoft)
                .borderRadius(10)
                .onClick(() => {
                  this.s.clearCustomPlayerName(item.id, item.source);
                  this.toast(t('已恢复默认叫法', 'Default name restored'));
                })
            }
            .width('100%')
            .padding({ top: 8, bottom: 8 })
          }, (item: McCustomNameView) => `${item.id}|${item.aliasKey}|${item.updatedAt}`)
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 6, bottom: 6 })
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.cardEffect())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(18)
        .border({ width: 1, color: this.s.edgeColor() })

        Row({ space: 8 }) {
          McButton({
            label: t('恢复全部默认叫法', 'Restore all default names'),
            kind: 'danger',
            onTap: () => {
              this.getUIContext().showAlertDialog({
                title: t('恢复全部默认叫法', 'Restore all default names'),
                message: t('将清除所有自定义球员叫法，操作不可撤销。',
                  'All custom player display names will be removed. This cannot be undone.'),
                buttons: [
                  {
                    value: t('取消', 'Cancel'),
                    action: () => {
                    },
                  },
                  {
                    value: t('确认', 'Confirm'),
                    action: () => {
                      this.s.clearAllCustomNames();
                      this.toast(t('已恢复全部默认叫法', 'All default names restored'));
                    },
                  },
                ],
              });
            },
          })
        }
        .width('100%')
      }
    }
    .width('100%')
  }
}
