import { AppStore, store } from '../../model/Store';
import { t } from '../../common/I18n';
import { McPalette } from '../../common/Theme';
import { McCacheEntry } from '../../model/Types';
import { McButton } from '../../common/McButton';
import { McCard } from '../../common/McCard';
import { McEntryRow, McSectionHeader } from '../../common/McSettingRows';
import { McVisualTokens, visualTokens } from '../../common/VisualTokens';
import { askExportScope, exportHomeIcs } from '../../service/IcsExport';

@ComponentV2
export struct SettingsDataPage {
  @Event onCacheChanged: () => void = () => {
  };
  @Event onNavigate: (next: string) => void = (next: string) => {
  };
  @Local s: AppStore = store();
  @Local cacheTick: number = 0;
  @Local totalText: string = '';

  aboutToAppear(): void {
    setTimeout(() => {
      this.refreshCacheText();
    }, 0);
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private refreshCacheText(): void {
    this.totalText = this.fmtSize(this.s.cacheTotal());
  }

  private cacheLabel(key: string): string {
    if (key === 'live') {
      return t('联网缓存 live.json', 'Live cache (live.json)');
    }
    if (key === 'feed') {
      return t('每日快照 feed.json', 'Daily snapshot (feed.json)');
    }
    if (key === 'background') {
      return t('自定义背景图', 'Custom background');
    }
    if (key === 'export') {
      return t('导出文件 .ics', 'Exported .ics');
    }
    if (key === 'photos') {
      return t('球员照片缓存', 'Player photo cache');
    }
    return key;
  }

  private fmtSize(bytes: number): string {
    if (bytes <= 0) {
      return '0 KB';
    }
    if (bytes < 1024 * 1024) {
      return `${Math.max(1, Math.round(bytes / 1024))} KB`;
    }
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }

  async exportIcs(): Promise<void> {
    askExportScope(this.getUIContext(), (includePast: boolean) => {
      this.runExport(includePast);
    });
  }

  async runExport(includePast: boolean): Promise<void> {
    const result = await exportHomeIcs(this.s, includePast);
    if (result === 'ok') {
      this.toast(t('日历已导出', 'Calendar exported'));
    } else if (result === 'cancel') {
      this.toast(t('导出已取消', 'Export cancelled'));
    } else {
      this.toast(t('导出失败', 'Export failed'));
    }
  }

  private confirmReset(scope: string): void {
    const title = scope === 'appearance'
      ? t('恢复默认外观', 'Reset appearance')
      : (scope === 'layout'
        ? t('恢复默认布局', 'Reset layout')
        : (scope === 'settings' ? t('重置所有设置', 'Reset all settings') : t('清除全部数据', 'Clear all data')));
    const message = scope === 'appearance'
      ? t('将重置主题、外观模式、强调色、背景、材质、字号、密度与动效偏好，不会改动布局、主队、收藏、已读与缓存。',
        'Resets theme, appearance mode, accent, background, material, text size, density and motion. Layout, club, saves, read state and cache are kept.')
      : (scope === 'layout'
        ? t('将恢复首页卡片、导航模式/模块、快捷入口顺序与显隐；不会改动外观、收藏、已读与缓存。',
          'Restores home cards, navigation mode/modules and shortcut order/visibility. Appearance, saves, read state and cache are kept.')
        : (scope === 'settings'
          ? t('将重置外观、布局及语言、通知、联网配置、主队、昵称头像、关注与收藏，不会删除缓存。',
            'Resets appearance, layout plus language, notifications, live config, home team, profile, following and saves. Cache is kept.')
          : t('将重置所有设置并删除缓存、已读记录与自定义壁纸，操作不可撤销。',
            'Resets all settings and deletes cache, read state and custom wallpaper. This cannot be undone.')));
    this.getUIContext().showAlertDialog({
      title: title,
      message: message,
      buttons: [
        {
          value: t('取消', 'Cancel'),
          action: () => {
          },
        },
        {
          value: t('确认', 'Confirm'),
          action: () => {
            if (scope === 'appearance') {
              this.s.resetAppearance();
            } else if (scope === 'layout') {
              this.s.resetLayout();
            } else if (scope === 'settings') {
              this.s.resetAllSettings();
            } else {
              this.s.clearAllData();
            }
            this.cacheTick += 1;
            this.refreshCacheText();
            this.onCacheChanged();
            this.toast(t('已重置', 'Reset done'));
          },
        },
      ],
    });
  }

  @Builder
  resetRow(scope: string, title: string, desc: string, action: string, danger: boolean) {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text(title)
          .fontSize(this.tk().body)
          .fontColor(danger ? this.p().danger : this.p().ink)
        Text(desc)
          .fontSize(this.tk().tiny)
          .fontColor(this.p().muted)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(action)
        .fontSize(this.tk().small)
        .fontColor(danger ? this.p().danger : this.p().accent)
        .padding({ left: 8, right: 8, top: 5, bottom: 5 })
        .onClick(() => {
          this.confirmReset(scope);
        })
    }
    .width('100%')
    .constraintSize({ minHeight: this.tk().rowMinHeight })
    .padding({ top: this.tk().rowPaddingY, bottom: this.tk().rowPaddingY })
  }

  build() {
    Column({ space: this.tk().sectionGap }) {
      McCard() {
        Column({ space: 2 }) {
          McSectionHeader({
            title: t('存储与缓存', 'Storage'),
            desc: `${t('当前占用', 'In use')} ${this.totalText}`,
          })
          ForEach(this.s.cacheEntries(), (entry: McCacheEntry) => {
            Row() {
              Text(this.cacheLabel(entry.key))
                .fontSize(this.tk().small)
                .fontColor(this.p().inkSoft)
              Blank()
              Text(this.fmtSize(entry.size))
                .fontSize(this.tk().caption)
                .fontColor(this.p().muted)
              Text(t('清理', 'Clear'))
                .fontSize(this.tk().caption)
                .fontColor(this.p().accent)
                .padding({ left: 10, right: 4, top: 2, bottom: 2 })
                .onClick(() => {
                  this.s.clearCache(entry.key);
                  this.cacheTick++;
                  this.refreshCacheText();
                  this.onCacheChanged();
                })
            }
            .width('100%')
            .constraintSize({ minHeight: this.tk().rowMinHeight })
          }, (entry: McCacheEntry) => `${entry.key}-${entry.size}`)
          Row({ space: 8 }) {
            McButton({
              label: t('清除联网缓存', 'Clear live cache'),
              kind: 'danger',
              btnHeight: this.tk().inputHeight,
              onTap: () => {
                this.s.clearCache('live');
                this.cacheTick++;
                this.refreshCacheText();
                this.onCacheChanged();
                this.toast(t('联网缓存已清理', 'Live cache cleared'));
              },
            })
            Text(`${t('已清理', 'Cleared')} ${this.cacheTick}${t(' 次', ' times')}`)
              .fontSize(this.tk().caption)
              .fontColor(this.p().muted)
              .layoutWeight(1)
          }
          .width('100%')
        }
        .width('100%')
      }

      McCard() {
        Column({ space: 2 }) {
          McSectionHeader({ title: t('导出与备份', 'Export & backup'), desc: '' })
          McEntryRow({
            icon: 'data',
            title: t('导出赛程 .ics', 'Export .ics'),
            desc: t('按范围导出主队赛程日历文件', 'Export home fixtures to a calendar file by scope'),
            summary: '',
            onTap: () => {
              this.exportIcs();
            },
          })
          McEntryRow({
            icon: 'backup',
            title: t('配置备份与恢复', 'Backup & restore'),
            desc: t('导出或导入可移植设置文本，不包含个人数据与缓存',
              'Export or import portable settings text without personal data or cache'),
            summary: '',
            onTap: () => {
              this.onNavigate('backup');
            },
          })
        }
        .width('100%')
      }

      McCard() {
        Column({ space: 2 }) {
          McSectionHeader({
            title: t('重置范围', 'Reset scopes'),
            desc: t('外观与布局可分别重置，不影响收藏、已读、搜索历史、自定义叫法、直播链接与缓存',
              'Appearance and layout reset separately without touching saves, read state, search history, custom names, stream links or cache'),
          })
          this.resetRow('appearance', t('恢复默认外观', 'Reset appearance'),
            t('主题、强调色、背景、材质、字号、密度与动效', 'Theme, accent, background, material, text, density and motion'),
            t('恢复', 'Reset'), false)
          this.resetRow('layout', t('恢复默认布局', 'Reset layout'),
            t('首页卡片、导航模式/模块、快捷入口顺序与显隐', 'Home cards, navigation mode/modules, shortcut order and visibility'),
            t('恢复', 'Reset'), false)
          this.resetRow('settings', t('重置所有设置', 'Reset all settings'),
            t('外观 + 布局 + 语言、通知、联网、主队、昵称、关注与收藏', 'Appearance + layout + language, alerts, live, club, profile, following and saves'),
            t('重置', 'Reset'), false)
          this.resetRow('all', t('清除全部数据', 'Clear all data'),
            t('设置 + 联网缓存 + 已读记录 + 自定义壁纸，不可撤销', 'Settings + live cache + read state + custom wallpaper; irreversible'),
            t('清除', 'Clear'), true)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding({ bottom: 12 + this.s.contentBottom })
  }
}
