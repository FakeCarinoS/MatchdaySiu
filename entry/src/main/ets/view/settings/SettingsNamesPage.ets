import { AppStore, store } from '../../model/Store';
import { t } from '../../common/I18n';
import { McPalette } from '../../common/Theme';
import { McButton } from '../../common/McButton';
import { McCard } from '../../common/McCard';
import { McEmptyState, McSectionHeader } from '../../common/McSettingRows';
import { McVisualTokens, visualTokens } from '../../common/VisualTokens';
import { McCustomNameView } from '../../model/Types';

@ComponentV2
export struct SettingsNamesPage {
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  build() {
    Column({ space: this.tk().sectionGap }) {
      McSectionHeader({
        title: t('球员叫法', 'Player names'),
        desc: t('仅保存在本机；在球员详情卡点“改叫法”添加，中英文界面都会使用该叫法',
          'Saved locally only; add from the Rename button on a player card. Used in both Chinese and English UI.'),
      })
      if (this.s.customNameList().length === 0) {
        McCard() {
          McEmptyState({
            title: t('还没有自定义叫法', 'No custom names yet'),
            desc: t('在阵容或主队数据里点开球员，点击名字旁的“改叫法”即可添加',
              'Open a player in Squad or Team data and tap Rename next to the name to add one'),
          })
        }
      } else {
        McCard() {
          Column({ space: 2 }) {
            ForEach(this.s.customNameList(), (item: McCustomNameView) => {
              Row({ space: 8 }) {
                Column({ space: 2 }) {
                  Text(item.display)
                    .fontSize(this.tk().body)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.p().ink)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(item.source.length > 0 ? item.source : item.aliasKey)
                    .fontSize(this.tk().tiny)
                    .fontColor(this.p().muted)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Text(t('恢复默认', 'Use default'))
                  .fontSize(this.tk().caption)
                  .fontColor(this.p().accent)
                  .padding({ left: 8, right: 8, top: 5, bottom: 5 })
                  .backgroundColor(this.p().accentSoft)
                  .borderRadius(this.tk().chipRadius)
                  .onClick(() => {
                    this.s.clearCustomPlayerName(item.id, item.source);
                    this.toast(t('已恢复默认叫法', 'Default name restored'));
                  })
              }
              .width('100%')
              .constraintSize({ minHeight: this.tk().rowMinHeight })
              .padding({ top: this.tk().rowPaddingY, bottom: this.tk().rowPaddingY })
            }, (item: McCustomNameView) => `${item.id}|${item.aliasKey}|${item.updatedAt}`)
          }
          .width('100%')
        }

        McCard() {
          Row({ space: 8 }) {
            McButton({
              label: t('恢复全部默认叫法', 'Restore all default names'),
              kind: 'danger',
              btnHeight: this.tk().inputHeight,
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
    }
    .width('100%')
    .padding({ bottom: 12 + this.s.contentBottom })
  }
}
