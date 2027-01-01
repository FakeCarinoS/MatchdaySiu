import { AppStore, store } from '../../model/Store';
import { t } from '../../common/I18n';
import { McPalette } from '../../common/Theme';
import { McCacheEntry } from '../../model/Types';
import { McButton } from '../../common/McButton';
import { askExportScope, exportHomeIcs } from '../../service/IcsExport';

@ComponentV2
export struct SettingsDataPage {
  @Event onCacheChanged: () => void = () => {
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
      : (scope === 'settings' ? t('重置所有设置', 'Reset all settings') : t('清除全部数据', 'Clear all data'));
    const message = scope === 'appearance'
      ? t('将重置主题、字体、玻璃材质、壁纸与底栏/首页布局，不会改动主队、收藏、已读与缓存。',
        'Resets theme, font size, glass, wallpaper and dock/home layout. Club, saves, read state and cache are kept.')
      : (scope === 'settings'
        ? t('将重置外观及语言、通知、联网配置、主队、昵称头像、关注与收藏，不会删除缓存。',
          'Resets appearance plus language, notifications, live config, home team, profile, following and saves. Cache is kept.')
        : t('将重置所有设置并删除缓存、已读记录与自定义壁纸，操作不可撤销。',
          'Resets all settings and deletes cache, read state and custom wallpaper. This cannot be undone.'));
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

  build() {
    Column({ space: 10 }) {
      this.sectionTitle(t('存储与缓存', 'Storage'), `${t('当前占用', 'In use')} ${this.totalText}`)
      ForEach(this.s.cacheEntries(), (entry: McCacheEntry) => {
        Row() {
          Text(this.cacheLabel(entry.key))
            .fontSize(11)
            .fontColor(this.p().inkSoft)
          Blank()
          Text(this.fmtSize(entry.size))
            .fontSize(10)
            .fontColor(this.p().muted)
          Text(t('清理', 'Clear'))
            .fontSize(10)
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
      }, (entry: McCacheEntry) => `${entry.key}-${entry.size}`)
      Row({ space: 8 }) {
        McButton({
          label: t('清除联网缓存', 'Clear live cache'),
          kind: 'danger',
          onTap: () => {
            this.s.clearCache('live');
            this.cacheTick++;
            this.refreshCacheText();
            this.onCacheChanged();
            this.toast(t('联网缓存已清理', 'Live cache cleared'));
          },
        })
        Text(`${t('已清理', 'Cleared')} ${this.cacheTick}${t(' 次', ' times')}`)
          .fontSize(10)
          .fontColor(this.p().muted)
          .layoutWeight(1)
      }
      .width('100%')

      Row() {
        Text(t('导出赛程 .ics', 'Export .ics'))
          .fontSize(12)
          .fontColor(this.p().ink)
        Blank()
        Text(t('导出', 'Export'))
          .fontSize(12)
          .fontColor(this.p().accent)
          .padding({ left: 6, right: 6, top: 4, bottom: 4 })
          .onClick(() => {
            this.exportIcs();
          })
      }
      .width('100%')
      Row() {
        Column({ space: 2 }) {
          Text(t('恢复默认外观', 'Reset appearance'))
            .fontSize(12)
            .fontColor(this.p().ink)
          Text(t('主题、字体、玻璃、壁纸、底栏与首页布局', 'Theme, font, glass, wallpaper, dock and home layout'))
            .fontSize(9)
            .fontColor(this.p().muted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(t('恢复', 'Reset'))
          .fontSize(12)
          .fontColor(this.p().accent)
          .padding({ left: 6, right: 6, top: 4, bottom: 4 })
          .onClick(() => {
            this.confirmReset('appearance');
          })
      }
      .width('100%')
      Row() {
        Column({ space: 2 }) {
          Text(t('重置所有设置', 'Reset all settings'))
            .fontSize(12)
            .fontColor(this.p().ink)
          Text(t('外观 + 语言、通知、联网、主队、昵称、关注与收藏', 'Appearance plus language, alerts, live, club, profile, following and saves'))
            .fontSize(9)
            .fontColor(this.p().muted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(t('重置', 'Reset'))
          .fontSize(12)
          .fontColor(this.p().accent)
          .padding({ left: 6, right: 6, top: 4, bottom: 4 })
          .onClick(() => {
            this.confirmReset('settings');
          })
      }
      .width('100%')
      Row() {
        Column({ space: 2 }) {
          Text(t('清除全部数据', 'Clear all data'))
            .fontSize(12)
            .fontColor('#C0392B')
          Text(t('设置 + 联网缓存 + 已读记录 + 自定义壁纸，不可撤销', 'Settings + live cache + read state + custom wallpaper; irreversible'))
            .fontSize(9)
            .fontColor(this.p().muted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(t('清除', 'Clear'))
          .fontSize(12)
          .fontColor('#C0392B')
          .padding({ left: 6, right: 6, top: 4, bottom: 4 })
          .onClick(() => {
            this.confirmReset('all');
          })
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
