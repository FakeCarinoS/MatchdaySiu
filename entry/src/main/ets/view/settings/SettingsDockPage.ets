import { AppStore, store } from '../../model/Store';
import { HOME_CARDS, McLayoutPreset, MODULES } from '../../model/StoreConfig';
import { moduleLabel, moduleShort, t } from '../../common/I18n';
import { McPalette, withAlpha } from '../../common/Theme';
import { McChip } from '../../common/McChip';
import { McCard } from '../../common/McCard';
import { McChoiceItem, McChoiceRow, McSectionHeader, McSwitchRow } from '../../common/McSettingRows';
import { McVisualTokens, visualTokens } from '../../common/VisualTokens';

@ComponentV2
export struct SettingsDockPage {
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

  private cardTitle(key: string): string {
    if (key === 'next') {
      return t('下一场', 'Next match');
    }
    if (key === 'last') {
      return t('最近战绩', 'Recent form');
    }
    if (key === 'standing') {
      return t('积分榜位置', 'League standing');
    }
    if (key === 'scorers') {
      return t('射手榜', 'Top scorers');
    }
    if (key === 'squad') {
      return t('主队阵容', 'Squad');
    }
    if (key === 'quick') {
      return t('快捷入口', 'Shortcuts');
    }
    return key;
  }

  private dockModeItems(): McChoiceItem[] {
    return [
      { value: 'smart', label: t('智能收纳', 'Smart') },
      { value: 'orb', label: t('仅悬浮球', 'Orb only') },
      { value: 'dock', label: t('仅底栏', 'Dock only') },
    ];
  }

  private presetDesc(preset: McLayoutPreset): string {
    return this.s.resolvedLang() === 'en' ? preset.descEn : preset.descZh;
  }

  private presetName(preset: McLayoutPreset): string {
    return this.s.resolvedLang() === 'en' ? preset.nameEn : preset.nameZh;
  }

  @Builder
  presetChips() {
    Column({ space: this.tk().sectionGap }) {
      McSectionHeader({
        title: t('布局预设', 'Layout presets'),
        desc: t('默认、观赛、极简方案会套用首页卡片、导航模式与快捷入口组合；手动调整后标记为自定义',
          'Default, matchday and minimal presets apply home cards, dock mode and shortcuts; manual tweaks become Custom'),
      })
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.s.layoutPresetsList(), (preset: McLayoutPreset) => {
          Column() {
            McChip({
              label: this.presetName(preset),
              active: this.s.layoutPreset === preset.id,
              compactMode: true,
              onTap: () => {
                if (this.s.applyLayoutPreset(preset.id)) {
                  this.toast(`${t('已应用布局预设：', 'Layout preset applied: ')}${this.presetName(preset)}`);
                }
              },
            })
          }
          .margin({ right: 8, bottom: 8 })
        }, (preset: McLayoutPreset) => preset.id)
        Column() {
          McChip({
            label: t('自定义', 'Custom'),
            active: this.s.layoutPreset === 'custom',
            compactMode: true,
            onTap: () => {
              this.toast(t('手动调整下方项目即会自动进入自定义布局', 'Adjusting items below switches to Custom automatically'));
            },
          })
        }
        .margin({ right: 8, bottom: 8 })
      }
      .width('100%')
      ForEach(this.s.layoutPresetsList(), (preset: McLayoutPreset) => {
        if (this.s.layoutPreset === preset.id) {
          Text(this.presetDesc(preset))
            .fontSize(this.tk().tiny)
            .fontColor(this.p().muted)
            .width('100%')
        }
      }, (preset: McLayoutPreset) => preset.id)
    }
    .width('100%')
  }

  @Builder
  homeCardsSection() {
    Column({ space: this.tk().sectionGap }) {
      McSectionHeader({
        title: `${t('首页卡片', 'Home cards')} (${this.s.homeCardList().length}/${HOME_CARDS.length})`,
        desc: t('顺序即首页显示顺序，至少保留 1 张卡片', 'Order matches the home page; keep at least one card'),
      })
      ForEach(this.s.homeCardList(), (key: string, index: number) => {
        Row({ space: 8 }) {
          Column()
            .width(this.tk().iconBox * 0.6)
            .height(this.tk().iconBox * 0.6)
            .borderRadius(this.tk().iconBox * 0.3)
            .backgroundColor(withAlpha(this.p().accent, 0.16))
          Text(this.cardTitle(key))
            .fontSize(this.tk().body)
            .fontColor(this.p().ink)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('↑')
            .fontSize(this.tk().sectionTitle)
            .fontColor(index === 0 ? this.p().muted : this.p().inkSoft)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.s.homeCardMove(index, index - 1);
            })
          Text('↓')
            .fontSize(this.tk().sectionTitle)
            .fontColor(index === this.s.homeCardList().length - 1 ? this.p().muted : this.p().inkSoft)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.s.homeCardMove(index, index + 1);
            })
          Text('×')
            .fontSize(this.tk().sectionTitle)
            .fontColor(this.s.homeCardList().length <= 1 ? this.p().muted : this.p().danger)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              if (this.s.homeCardList().length <= 1) {
                this.toast(t('至少保留 1 张首页卡片', 'Keep at least one home card'));
                return;
              }
              this.s.homeCardToggle(key, false);
            })
        }
        .width('100%')
        .constraintSize({ minHeight: this.tk().rowMinHeight })
        .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
      }, (key: string) => `hc-${key}`)
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(HOME_CARDS, (key: string) => {
          if (!this.s.homeCardHas(key)) {
            Column() {
              McChip({
                label: `+ ${this.cardTitle(key)}`,
                active: false,
                compactMode: true,
                onTap: () => {
                  this.s.homeCardToggle(key, true);
                },
              })
            }
            .margin({ right: 8, bottom: 8 })
          }
        }, (key: string) => `hc-add-${key}`)
      }
      .width('100%')
      if (this.s.homeCardList().length < HOME_CARDS.length) {
        Text(t('点击上方卡片可重新显示', 'Tap a card above to show it again'))
          .fontSize(this.tk().tiny)
          .fontColor(this.p().muted)
          .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  quickSection() {
    Column({ space: this.tk().sectionGap }) {
      McSectionHeader({
        title: `${t('快捷入口', 'Shortcuts')} (${this.s.quickVisible().length}/${this.s.quickKeys().length})`,
        desc: t('顺序与显隐同时作用于首页快捷入口卡片', 'Order and visibility apply to the home shortcuts card'),
      })
      ForEach(this.s.quickOrderList(), (key: string, index: number) => {
        Row({ space: 8 }) {
          Text(moduleShort(key))
            .fontSize(this.tk().caption)
            .fontColor(this.s.quickHidden.indexOf(key) >= 0 ? this.p().muted : this.p().accent)
            .width(40)
          Text(moduleLabel(key))
            .fontSize(this.tk().body)
            .fontColor(this.s.quickHidden.indexOf(key) >= 0 ? this.p().muted : this.p().ink)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('↑')
            .fontSize(this.tk().sectionTitle)
            .fontColor(index === 0 ? this.p().muted : this.p().inkSoft)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.s.quickMove(index, index - 1);
            })
          Text('↓')
            .fontSize(this.tk().sectionTitle)
            .fontColor(index === this.s.quickOrderList().length - 1 ? this.p().muted : this.p().inkSoft)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.s.quickMove(index, index + 1);
            })
          Text(this.s.quickHidden.indexOf(key) >= 0 ? t('显示', 'Show') : t('隐藏', 'Hide'))
            .fontSize(this.tk().caption)
            .fontColor(this.s.quickHidden.indexOf(key) >= 0 ? this.p().accent : this.p().muted)
            .padding({ left: 6, right: 6, top: 4, bottom: 4 })
            .width(48)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.s.quickToggle(key);
            })
        }
        .width('100%')
        .constraintSize({ minHeight: this.tk().rowMinHeight })
        .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
      }, (key: string) => `q-${key}`)
    }
    .width('100%')
  }

  @Builder
  dockSection() {
    Column({ space: this.tk().sectionGap }) {
      McSectionHeader({
        title: t('导航栏形态', 'Navigation style'),
        desc: t('选择底栏、悬浮球或随滚动自动切换', 'Choose dock only, floating ball only, or auto switch on scroll'),
      })
      McChoiceRow({
        items: this.dockModeItems(),
        selected: this.s.dockMode,
        onPick: (value: string) => {
          this.s.dockMode = value;
          this.s.dockCollapsed = false;
          this.s.markLayoutCustom();
          this.s.saveSettings();
        },
      })
      Text(this.s.dockMode === 'orb'
        ? t('仅显示悬浮球，点击悬浮球向左上/右上弧形展开板块菜单',
          'Only the floating ball is shown; tap it to fan out sections toward the screen center')
        : (this.s.dockMode === 'dock'
          ? t('始终显示底部完整导航栏，滚动时不会隐藏',
            'The full dock stays visible and never hides while scrolling')
          : t('上下滑动时底栏收起为悬浮球，点击悬浮球恢复底栏',
            'Scroll to hide the dock into a floating ball; tap the ball to restore the dock')))
        .fontSize(this.tk().tiny)
        .fontColor(this.p().muted)
        .width('100%')
      McSwitchRow({
        label: t('智感握姿跟随左右手', 'Follow operating hand'),
        desc: t('悬浮球自动靠向当前操作手一侧，设备不支持时默认右侧',
          'The floating ball follows the hand you use; defaults to the right when unsupported'),
        rowValue: this.s.dockGrip,
        onChanged: (value: boolean) => {
          this.s.dockGrip = value;
          this.s.markLayoutCustom();
          this.s.saveSettings();
        },
      })

      McSectionHeader({
        title: `${t('已选', 'Selected')} ${this.s.dockList().length}/5`,
        desc: t('主页固定首位不可移除，“我的”常驻末位；其余顺序即底栏/侧边导航顺序',
          'Home stays pinned first and Me stays last; the rest keep this order'),
      })
      ForEach(this.s.dockList(), (key: string, index: number) => {
        Row({ space: 8 }) {
          Text(moduleShort(key))
            .fontSize(this.tk().caption)
            .fontColor(this.p().accent)
            .width(34)
          Text(moduleLabel(key))
            .fontSize(this.tk().body)
            .fontColor(this.p().ink)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('↑')
            .fontSize(this.tk().sectionTitle)
            .fontColor(index <= 1 ? this.p().muted : this.p().inkSoft)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.s.dockMove(index, index - 1);
            })
          Text('↓')
            .fontSize(this.tk().sectionTitle)
            .fontColor(index === this.s.dockList().length - 1 ? this.p().muted : this.p().inkSoft)
            .width(28)
            .height(28)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.s.dockMove(index, index + 1);
            })
          Text('×')
            .fontSize(this.tk().sectionTitle)
            .fontColor((key === 'settings' || key === 'home') ? this.p().muted
              : (this.s.dockCanRemove() ? this.p().danger : this.p().muted))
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
        .constraintSize({ minHeight: this.tk().rowMinHeight })
        .border({ width: { bottom: 1 }, color: withAlpha(this.p().line, 0.6) })
      }, (key: string) => key)

      Text(t('其他板块', 'Other sections'))
        .fontSize(this.tk().caption)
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
  }

  build() {
    Column({ space: this.tk().sectionGap }) {
      McCard() {
        Column({ space: this.tk().sectionGap }) {
          this.presetChips()
          Row({ space: 8 }) {
            Text(t('恢复默认布局', 'Restore default layout'))
              .fontSize(this.tk().small)
              .fontColor(this.p().accent)
              .padding({ left: 8, right: 8, top: 5, bottom: 5 })
              .backgroundColor(this.p().accentSoft)
              .borderRadius(this.tk().chipRadius)
              .onClick(() => {
                this.s.applyLayoutPreset('default');
                this.toast(t('已恢复默认布局', 'Default layout restored'));
              })
            Text(t('恢复默认快捷入口', 'Reset shortcuts'))
              .fontSize(this.tk().small)
              .fontColor(this.p().inkSoft)
              .padding({ left: 8, right: 8, top: 5, bottom: 5 })
              .backgroundColor(this.p().chip)
              .borderRadius(this.tk().chipRadius)
              .onClick(() => {
                this.s.quickReset();
                this.toast(t('快捷入口已恢复默认', 'Shortcuts restored'));
              })
          }
          .width('100%')
        }
        .width('100%')
      }
      McCard() {
        Column({ space: this.tk().sectionGap }) {
          this.homeCardsSection()
        }
        .width('100%')
      }
      McCard() {
        Column({ space: this.tk().sectionGap }) {
          this.quickSection()
        }
        .width('100%')
      }
      McCard() {
        Column({ space: this.tk().sectionGap }) {
          this.dockSection()
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding({ bottom: 12 + this.s.contentBottom })
  }
}
