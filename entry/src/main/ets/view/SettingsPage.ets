import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { uiMaterial } from '@kit.ArkUI';
import { AppStore, MODULES, store } from '../model/Store';
import { compLabel, moduleLabel, moduleShort, t } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { IMMERSIVE_STYLE_NAMES, immersiveComputeLevel, immersiveMaterial, immersiveStyleLabel, immersiveSupported } from '../common/Immersive';
import { refreshLive, testLiveSource } from '../service/Live';
import { scrollBarState } from '../common/Responsive';
import { McChip } from '../common/McChip';
import { McButton } from '../common/McButton';
import { McCacheEntry, McCustomNameView } from '../model/Types';
import { pushNotice } from '../service/Notify';
import { syncMatchReminders } from '../service/Reminder';
import { moduleIcon } from '../common/Icons';
import { askExportScope, exportHomeIcs } from '../service/IcsExport';
import {
  APP_AUTHOR,
  APP_BUILD,
  APP_DESIGN_PROJECT,
  APP_DESIGN_URL,
  APP_DESIGNER,
  APP_ISSUES_URL,
  APP_LICENSE,
  APP_LICENSE_URL,
  APP_NAME,
  APP_RELEASES_URL,
  APP_REPO_URL,
  APP_VERSION,
} from '../common/AppInfo';

@ComponentV2
export struct SettingsPage {
  @Param page: string = 'root';
  @Event onBack: () => void = () => {
  };
  @Event onClose: () => void = () => {
  };
  @Event onNavigate: (next: string) => void = (next: string) => {
  };
  @Local s: AppStore = store();
  @Local cacheTick: number = 0;
  @Local totalText: string = '';
  @Local testState: string = '';

  private p(): McPalette {
    return this.s.themePalette();
  }

  private mat(): uiMaterial.ImmersiveMaterial {
    return immersiveMaterial(this.s.imStyle, false, false);
  }

  private immersiveDeviceText(): string {
    if (!immersiveSupported()) {
      return t('设备不支持沉浸光感，自动降级为普通磨砂',
        'Immersive light is unsupported here; falls back to frosted glass.');
    }
    const level = immersiveComputeLevel();
    if (level === 0) {
      return t('已支持 · 高算力设备（折射与流光最完整）', 'Supported · high compute (full refraction)');
    }
    if (level === 1) {
      return t('已支持 · 中算力设备', 'Supported · mid compute');
    }
    return t('已支持 · 低算力设备（材质降级为纯色）', 'Supported · low compute (solid fallback)');
  }

  aboutToAppear(): void {
    setTimeout(() => {
      this.refreshCacheText();
    }, 0);
    if (this.page === 'theme') {
      this.s.lookAt = 0;
    } else if (this.page === 'wallpaper') {
      this.s.lookAt = 1;
    } else if (this.page === 'material') {
      this.s.lookAt = 2;
    }
    this.lookAt = this.s.lookAt;
  }

  private refreshCacheText(): void {
    this.totalText = this.fmtSize(this.s.cacheTotal());
  }

  private cacheLabel(key: string): string {
    if (key === 'live') {
      return t('联网缓存 live.json', 'Live cache (live.json)');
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

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private async testNotice(): Promise<void> {
    const ctx = this.s.context();
    if (ctx === undefined) {
      return;
    }
    const ok = await pushNotice(ctx, t('FC_tools 测试通知', 'FC_tools test notice'),
      t('这是一条来自 MatchdaySiu 的示例提醒。', 'A sample alert from MatchdaySiu.'));
    this.toast(ok ? t('通知已发送', 'Notice sent') : t('未发送（权限未授予或处于免打扰）', 'Not sent (permission or quiet hours)'));
  }

  private applyStrength(value: number): void {
    const v = Math.round(value);
    this.s.glassStrength = v;
    this.s.glass = v <= 35 ? 1 : (v <= 75 ? 2 : 3);
    this.s.saveSettings();
  }

  private pageTitle(): string {
    if (this.page === 'look') {
      return t('主题与语言', 'Theme & language');
    }
    if (this.page === 'theme') {
      return t('主题与语言', 'Theme & language');
    }
    if (this.page === 'wallpaper') {
      return t('壁纸与主队', 'Wallpaper');
    }
    if (this.page === 'material') {
      return t('磨砂与材质', 'Frosted glass');
    }
    if (this.page === 'notify') {
      return t('通知与提醒', 'Notifications');
    }
    if (this.page === 'dock') {
      return t('底部导航栏', 'Bottom navigation');
    }
    if (this.page === 'data') {
      return t('数据与存储', 'Data & storage');
    }
    if (this.page === 'live') {
      return t('数据更新', 'Data updates');
    }
    if (this.page === 'names') {
      return t('球员叫法', 'Player names');
    }
    if (this.page === 'about') {
      return t('关于', 'About');
    }
    return t('设置中心', 'Settings');
  }

  async pickBackground(): Promise<void> {
    const ctx = this.s.context();
    if (ctx === undefined) {
      return;
    }
    try {
      const options = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      const viewPicker = new photoAccessHelper.PhotoViewPicker();
      const result = await viewPicker.select(options);
      if (result.photoUris.length === 0) {
        return;
      }
      const dest = ctx.filesDir + '/background.img';
      const srcFile = fileIo.openSync(result.photoUris[0], fileIo.OpenMode.READ_ONLY);
      const dstFile = fileIo.openSync(dest, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
      fileIo.copyFileSync(srcFile.fd, dstFile.fd);
      fileIo.closeSync(srcFile);
      fileIo.closeSync(dstFile);
      this.s.setBackground(dest);
      this.toast(t('壁纸已更新', 'Wallpaper updated'));
    } catch (error) {
      this.toast(t('选择图片失败', 'Failed to pick image'));
    }
  }

  clearBackground(): void {
    const ctx = this.s.context();
    if (ctx !== undefined) {
      try {
        fileIo.unlinkSync(ctx.filesDir + '/background.img');
      } catch (error) {
        this.s.liveNote = '';
      }
    }
    this.s.bgUri = '';
    if (this.s.theme === 'wall') {
      this.s.refreshWallAccent('');
    }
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

  private providerSummary(): string {
    const mode = this.s.provider === 'espn'
      ? t('仅 ESPN', 'ESPN only')
      : (this.s.provider === 'mirror' ? t('镜像优先', 'Mirror first') : t('自动降级', 'Auto fallback'));
    if (!this.s.netRefresh) {
      return `${t('已关闭', 'Off')} · ${mode}`;
    }
    return `${mode} · ${this.s.refreshMinutes}${t(' 分钟', ' min')}`;
  }

  private notifySummary(): string {
    let on = 0;
    if (this.s.notifyMatch) {
      on += 1;
    }
    if (this.s.notifyScore) {
      on += 1;
    }
    if (this.s.notifyNews) {
      on += 1;
    }
    return `${on}/3 ${t('开启', 'on')}`;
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
            this.toast(t('已重置', 'Reset done'));
          },
        },
      ],
    });
  }

  @Builder
  sizeChip(scale: number, label: string) {
    McChip({
      label: label,
      active: Math.abs(this.s.fontScale - scale) < 0.001,
      compactMode: true,
      onTap: () => {
        this.s.setFontScale(scale);
      },
    })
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

  @Builder
  inputRow(label: string, value: string, hint: string, onChanged: (text: string) => void) {
    Row({ space: 8 }) {
      Text(label)
        .fontSize(11)
        .fontColor(this.p().inkSoft)
        .width(78)
      TextInput({ text: value, placeholder: hint })
        .height(36)
        .fontSize(12)
        .layoutWeight(1)
        .backgroundColor(this.p().cardSoft)
        .onChange(onChanged)
    }
    .width('100%')
  }

  @Builder
  switchRow(label: string, desc: string, value: boolean, onChanged: (v: boolean) => void) {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text(label)
          .fontSize(12)
          .fontColor(this.p().ink)
        if (desc.length > 0) {
          Text(desc)
            .fontSize(9)
            .fontColor(this.p().muted)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: value })
        .systemMaterial(this.mat())
        .selectedColor(this.p().accent)
        .onChange(onChanged)
    }
    .width('100%')
    .padding({ top: 3, bottom: 3 })
  }

  @Builder
  entryRow(icon: string, title: string, desc: string, target: string) {
    Row({ space: 10 }) {
      Column() {
        SymbolGlyph(moduleIcon(icon, true))
          .fontSize(16)
          .fontColor([this.p().accent])
      }
      .width(30)
      .height(30)
      .justifyContent(FlexAlign.Center)
      .borderRadius(10)
      .backgroundColor(this.p().accentSoft)
      Text(title)
        .fontSize(13)
        .fontColor(this.p().ink)
        .layoutWeight(1)
      if (desc.length > 0) {
        Text(desc)
          .fontSize(10)
          .fontColor(this.p().muted)
          .maxLines(1)
      }
      Text('›')
        .fontSize(15)
        .fontColor(this.p().muted)
    }
    .width('100%')
    .padding({ top: 9, bottom: 9 })
    .onClick(() => {
      this.onNavigate(target);
    })
  }

  @Builder
  rootPage() {
    Column({ space: 10 }) {
      this.sectionTitle(t('外观', 'Appearance'), '')
      Column({ space: 2 }) {
        this.entryRow('look', t('主题与语言', 'Theme & language'), t('配色、语言、字体', 'Palette, language, text'), 'theme')
        this.entryRow('wallpaper', t('壁纸与主队', 'Wallpaper & club'), this.s.bgUri.length > 0 ? t('已设壁纸', 'Custom photo') : t('默认渐变', 'Default'), 'wallpaper')
        this.entryRow('material', t('磨砂与材质', 'Frosted glass'), `${this.s.glassStrength}%`, 'material')
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 6, bottom: 6 })
      .backgroundColor(this.s.surface())
      .backgroundEffect(this.s.cardEffect())
      .backgroundBlurStyle(this.s.cardBlur())
      .borderRadius(18)
      .border({ width: 1, color: this.s.edgeColor() })

      this.sectionTitle(t('导航与通知', 'Navigation & alerts'), '')
      Column({ space: 2 }) {
        this.entryRow('dock', t('底部导航栏', 'Bottom navigation'), t(`${this.s.dockList().length} 项`, `${this.s.dockList().length} items`), 'dock')
        this.entryRow('notify', t('通知与提醒', 'Notifications & alerts'), this.notifySummary(), 'notify')
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 6, bottom: 6 })
      .backgroundColor(this.s.surface())
      .backgroundEffect(this.s.cardEffect())
      .backgroundBlurStyle(this.s.cardBlur())
      .borderRadius(18)
      .border({ width: 1, color: this.s.edgeColor() })

      this.sectionTitle(t('数据', 'Data'), '')
      Column({ space: 2 }) {
        this.entryRow('squad', t('球员叫法', 'Player names'),
          `${this.s.customNameList().length} ${t('项自定义', 'custom')}`, 'names')
        this.entryRow('live', t('数据更新', 'Data updates'), this.providerSummary(), 'live')
        this.entryRow('data', t('数据与存储', 'Data & storage'), this.totalText, 'data')
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 6, bottom: 6 })
      .backgroundColor(this.s.surface())
      .backgroundEffect(this.s.cardEffect())
      .backgroundBlurStyle(this.s.cardBlur())
      .borderRadius(18)
      .border({ width: 1, color: this.s.edgeColor() })

      this.sectionTitle(t('关于', 'About'), '')
      Column({ space: 2 }) {
        this.entryRow('about', t('关于 MatchdaySiu', 'About MatchdaySiu'), `v${APP_VERSION}`, 'about')
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 6, bottom: 6 })
      .backgroundColor(this.s.surface())
      .backgroundEffect(this.s.cardEffect())
      .backgroundBlurStyle(this.s.cardBlur())
      .borderRadius(18)
      .border({ width: 1, color: this.s.edgeColor() })

      Text(t('所有修改即时生效并自动保存', 'Changes apply instantly and are saved'))
        .fontSize(9)
        .fontColor(this.p().muted)
        .width('100%')
        .textAlign(TextAlign.Center)
        .padding({ top: 4 })
    }
    .width('100%')
  }

  @Builder
  themePage() {
    Column({ space: 10 }) {
      this.sectionTitle(t('语言', 'Language'),
        `${t('当前生效：', 'Active: ')}${this.s.resolvedLang() === 'zh' ? '简体中文' : 'English'}`)
      Row({ space: 6 }) {
        McChip({
          label: this.s.text('lang_follow_system', '跟随系统', 'Follow system'),
          active: this.s.lang === 'system',
          compactMode: true,
          onTap: () => {
            this.s.lang = 'system';
            this.s.saveSettings();
            syncMatchReminders();
          },
        })
        McChip({
          label: this.s.text('lang_zh', '简体中文', '简体中文'),
          active: this.s.lang === 'zh',
          compactMode: true,
          onTap: () => {
            this.s.lang = 'zh';
            this.s.saveSettings();
            syncMatchReminders();
          },
        })
        McChip({
          label: this.s.text('lang_en', 'English', 'English'),
          active: this.s.lang === 'en',
          compactMode: true,
          onTap: () => {
            this.s.lang = 'en';
            this.s.saveSettings();
            syncMatchReminders();
          },
        })
      }
      .width('100%')

      this.sectionTitle(t('配色', 'Palette'), t('深色主题下自动切换状态栏图标颜色', 'Status bar icons follow the theme'))
      Row({ space: 8 }) {
        this.themeCard('paper', t('云白 · 蓝', 'Cloud'), '#F1F3F5', '#FFFFFF', '#0A59F7')
        this.themeCard('mist', t('青碧 · 绿', 'Teal'), '#EDF3F2', '#FFFFFF', '#0F766E')
        this.themeCard('night', t('夜幕 · 深', 'Night'), '#000000', '#1C1C1E', '#4C8DFF')
      }
      .width('100%')
      Row({ space: 8 }) {
        this.themeCard('sand', t('米黄 · 暖', 'Sand'), '#F6F1E4', '#FFFCF4', '#A8761E')
        this.themeCard('fog', t('雾灰 · 冷', 'Fog'), '#EEF0F2', '#FFFFFF', '#4A6B8A')
      }
      .width('100%')

      this.swatchCard()

      this.wallCard()

      this.sectionTitle(t('字号', 'Text size'), t('整页文字等比缩放，立即生效', 'Scales all text in the app instantly'))
      Row({ space: 8 }) {
        this.sizeChip(0.9, t('小', 'Small'))
        this.sizeChip(1, t('标准', 'Default'))
        this.sizeChip(1.1, t('大', 'Large'))
        this.sizeChip(1.2, t('特大', 'Largest'))
      }
      .width('100%')

      this.switchRow(t('主题跟随系统', 'Follow system theme'), '', this.s.autoTheme, (value: boolean) => {
        this.s.autoTheme = value;
        this.s.saveSettings();
      })
    }
    .width('100%')
    .padding(14)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(18)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  swatchCard() {
    Column({ space: 8 }) {
      Row() {
        Text(t('自定义底色', 'Custom background'))
          .fontSize(12)
          .fontColor(this.s.theme === 'custom' ? this.p().accent : this.p().ink)
        Blank()
        if (this.s.theme === 'custom') {
          Text(t('使用中', 'Active'))
            .fontSize(9)
            .fontColor(this.p().accent)
        }
      }
      .width('100%')

      Row({ space: 8 }) {
        this.swatch('#EEF3E8')
        this.swatch('#F3EFE7')
        this.swatch('#E9EEF7')
        this.swatch('#F2E9EE')
        this.swatch('#E7F1EC')
        this.swatch('#ECECEF')
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(this.p().cardSoft)
    .borderRadius(14)
  }

  @Builder
  swatch(hex: string) {
    Column()
      .width(30)
      .height(30)
      .borderRadius(15)
      .backgroundColor(hex)
      .border({
        width: this.s.theme === 'custom' && this.s.customBg === hex ? 2 : 1,
        color: this.s.theme === 'custom' && this.s.customBg === hex ? this.p().accent : this.p().line,
      })
      .onClick(() => {
        this.s.customBg = hex;
        this.s.theme = 'custom';
        this.s.saveSettings();
      })
  }

  @Builder
  wallCard() {
    Row({ space: 10 }) {
      Column()
        .width(22)
        .height(22)
        .borderRadius(11)
        .backgroundColor(this.s.wallAccent)
      Column({ space: 2 }) {
        Text(t('壁纸取色', 'Color from wallpaper'))
          .fontSize(12)
          .fontColor(this.s.theme === 'wall' ? this.p().accent : this.p().ink)
        Text(t('从壁纸提取主色生成配色', 'Derive the palette from your wallpaper'))
          .fontSize(9)
          .fontColor(this.p().muted)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (this.s.theme === 'wall') {
        Text(t('使用中', 'Active'))
          .fontSize(9)
          .fontColor(this.p().accent)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(8)
      }
      if (this.s.bgUri.length === 0) {
        Text(t('未设壁纸', 'No wallpaper'))
          .fontSize(9)
          .fontColor(this.p().muted)
      }
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 8, bottom: 8 })
    .borderRadius(12)
    .backgroundColor(this.p().cardSoft)
    .border({
      width: this.s.theme === 'wall' ? 2 : 1,
      color: this.s.theme === 'wall' ? this.p().accent : this.p().line,
    })
    .onClick(() => {
      if (this.s.bgUri.length === 0) {
        this.toast(t('请先选择一张壁纸', 'Pick a wallpaper first'));
        return;
      }
      this.s.refreshWallAccent(this.s.bgUri);
      this.s.theme = 'wall';
      this.s.saveSettings();
    })
  }

  @Builder
  themeCard(key: string, label: string, bg: string, card: string, accent: string) {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        Column()
          .width('100%')
          .height(44)
          .backgroundColor(bg)
        Column()
          .width('100%')
          .height(20)
          .backgroundColor(card)
          .borderRadius(6)
          .margin({ top: 8, left: 8, right: 8 })
        Row({ space: 4 }) {
          Column()
            .width(10)
            .height(10)
            .borderRadius(5)
            .backgroundColor(accent)
          Column()
            .width(24)
            .height(4)
            .borderRadius(2)
            .backgroundColor(withAlpha(this.s.theme === key ? accent : '#8A9199', 0.5))
        }
        .margin({ top: 15, left: 13 })
      }
      .width('100%')
      .height(44)
      .clip(true)
      .borderRadius(10)
      .border({
        width: this.s.theme === key ? 2 : 1,
        color: this.s.theme === key ? this.p().accent : this.p().line,
      })

      Text(label)
        .fontSize(10)
        .fontColor(this.s.theme === key ? this.p().accent : this.p().inkSoft)
        .maxLines(1)
    }
    .layoutWeight(1)
    .onClick(() => {
      this.s.theme = key;
      this.s.saveSettings();
    })
  }

  @Builder
  wallpaperPage() {
    Column({ space: 10 }) {
      Row({ space: 10 }) {
        Image($rawfile(this.s.logoPath(this.s.homeId)))
          .sourceSize({ width: 96, height: 96 })
          .width(34)
          .height(34)
          .objectFit(ImageFit.Contain)
        Column({ space: 2 }) {
          Text(this.s.displayName(this.s.homeId))
            .fontSize(13)
            .fontColor(this.p().ink)
          Text(compLabel(this.s.leagueOfHome()))
            .fontSize(9)
            .fontColor(this.p().muted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(t('切换主队', 'Switch'))
          .fontSize(11)
          .fontColor(this.p().accent)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(10)
          .onClick(() => {
            this.s.teamPicker = true;
          })
      }
      .width('100%')

      Row({ space: 8 }) {
        McChip({
          label: this.s.bgUri.length > 0 ? t('更换壁纸', 'Change wallpaper') : t('选择壁纸', 'Pick wallpaper'),
          active: false,
          onTap: () => {
            this.pickBackground();
          },
        })
        if (this.s.bgUri.length > 0) {
          McChip({
            label: t('清除壁纸', 'Clear'),
            active: false,
            tone: '#C0392B',
            onTap: () => {
              this.clearBackground();
            },
          })
        }
      }
      .width('100%')

      if (this.s.bgUri.length > 0) {
        this.sectionTitle(t('壁纸遮罩', 'Wallpaper veil'), t('遮罩越强，文字越清晰，照片越淡', 'Stronger veil = clearer text, softer photo'))
        Row({ space: 8 }) {
          Slider({ value: this.s.bgVeilStrength, min: 0, max: 100, step: 2 })
            .layoutWeight(1)
            .systemMaterial(this.mat())
            .selectedColor(this.p().accent)
            .onChange((value: number) => {
              this.s.bgVeilStrength = Math.round(value);
              this.s.saveSettings();
            })
          Text(`${this.s.bgVeilStrength}%`)
            .fontSize(10)
            .fontColor(this.p().muted)
            .width(36)
            .textAlign(TextAlign.End)
        }
        .width('100%')
      }

      this.switchRow(t('光晕', 'Ambient glow'), t('壁纸上叠加柔和圆形光斑；默认关闭以保持画面干净',
        'Soft colour blobs over the wallpaper; off by default for a clean look'), this.s.glow, (value: boolean) => {
        this.s.glow = value;
        this.s.saveSettings();
      })
    }
    .width('100%')
    .padding(14)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(18)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  materialPage() {
    Column({ space: 10 }) {
      this.switchRow(t('磨玻璃界面', 'Frosted glass'), '', this.s.frosted, (value: boolean) => {
        this.s.frosted = value;
        this.s.saveSettings();
      })
      if (this.s.frosted) {
        Row({ space: 8 }) {
          McChip({
            label: t('细腻', 'Fine'),
            active: this.s.glassStrength > 0 && this.s.glassStrength <= 35,
            compactMode: true,
            variant: 'segment',
            onTap: () => {
              this.applyStrength(30);
            },
          })
          McChip({
            label: t('标准', 'Standard'),
            active: this.s.glassStrength > 35 && this.s.glassStrength <= 75,
            compactMode: true,
            variant: 'segment',
            onTap: () => {
              this.applyStrength(62);
            },
          })
          McChip({
            label: t('强烈', 'Intense'),
            active: this.s.glassStrength > 75,
            compactMode: true,
            variant: 'segment',
            onTap: () => {
              this.applyStrength(90);
            },
          })
          Blank()
          Text(`${this.s.glassStrength}%`)
            .fontSize(10)
            .fontColor(this.p().muted)
        }
        .width('100%')

        Row({ space: 8 }) {
          Text(t('强度', 'Strength'))
            .fontSize(11)
            .fontColor(this.p().inkSoft)
            .width(40)
          Slider({ value: this.s.glassStrength, min: 0, max: 100, step: 2 })
            .layoutWeight(1)
            .systemMaterial(this.mat())
            .selectedColor(this.p().accent)
            .onChange((value: number) => {
              this.applyStrength(value);
            })
        }
        .width('100%')

        Row({ space: 8 }) {
          Text(t('渲染路线', 'Render path'))
            .fontSize(11)
            .fontColor(this.p().inkSoft)
            .width(64)
          McChip({
            label: t('合成层', 'Layered'),
            active: this.s.effectMode === 'synthetic',
            compactMode: true,
            variant: 'segment',
            onTap: () => {
              this.s.effectMode = 'synthetic';
              this.s.saveSettings();
            },
          })
          McChip({
            label: t('原生材质', 'Native'),
            active: this.s.effectMode === 'native',
            compactMode: true,
            variant: 'segment',
            onTap: () => {
              this.s.effectMode = 'native';
              this.s.saveSettings();
            },
          })
          Blank()
        }
        .width('100%')

        Row({ space: 8 }) {
          Text(t('卡片透明', 'Card alpha'))
            .fontSize(11)
            .fontColor(this.p().inkSoft)
            .width(64)
          Slider({ value: this.s.cardOpacity, min: 50, max: 100, step: 2 })
            .layoutWeight(1)
            .systemMaterial(this.mat())
            .selectedColor(this.p().accent)
            .onChange((value: number) => {
              this.s.cardOpacity = Math.round(value);
              this.s.saveSettings();
            })
          Text(`${this.s.cardOpacity}%`)
            .fontSize(9)
            .fontColor(this.p().muted)
            .width(34)
            .textAlign(TextAlign.End)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(18)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  immersiveCard() {
    Column({ space: 10 }) {
      this.sectionTitle(t('沉浸光感', 'Immersive light'),
        t('系统级光影材质：底栏与半模态面板自动获得透底折射、边缘高光与光感反馈。',
          'System light material for dock and sheets: refraction, edge highlight, light feedback.'))
      Row({ space: 8 }) {
        Text(t('设备状态', 'Device'))
          .fontSize(11)
          .fontColor(this.p().inkSoft)
          .width(56)
        Text(this.immersiveDeviceText())
          .fontSize(10)
          .fontColor(this.p().ink)
          .layoutWeight(1)
          .maxLines(2)
      }
      .width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(IMMERSIVE_STYLE_NAMES, (name: string, index: number) => {
          Column() {
            McChip({
              label: t(`${immersiveStyleLabel(index)}`, name),
              active: this.s.imStyle === index,
              compactMode: true,
              variant: 'segment',
              onTap: () => {
                this.s.imStyle = index;
                this.s.saveSettings();
              },
            })
          }
          .margin({ right: 8, bottom: 8 })
        }, (name: string) => name)
      }
      .width('100%')
      Text(t('超薄 / 薄 适合悬浮导航；厚 / 超厚 适合弹窗与半模态。',
        'ULTRA_THIN / THIN for floating navigation; THICK / ULTRA_THICK for dialogs and sheets.'))
        .fontSize(9)
        .fontColor(this.p().muted)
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

  @Builder
  notifyPage() {
    Column({ space: 10 }) {
      this.switchRow(t('主队赛程写入系统日历提醒', 'Home fixtures in system calendar'),
        t('同步主队赛程到系统日历并设置开球提醒，需要日历权限', 'Syncs home fixtures to the system calendar with kick-off reminders; needs calendar permission'),
        this.s.notifyMatch, (value: boolean) => {
          this.s.notifyMatch = value;
          this.s.saveSettings();
        })
      this.switchRow(t('比分变化通知', 'Score change alerts'),
        t('应用在前台刷新时，主队比分或比赛状态变化会发送通知', 'When refreshing in the foreground, alerts on home-team score or status changes'),
        this.s.notifyScore, (value: boolean) => {
          this.s.notifyScore = value;
          this.s.saveSettings();
        })
      this.switchRow(t('新闻推送', 'News alerts'),
        t('应用在前台刷新时，发现新的主队动态会发送通知', 'When refreshing in the foreground, alerts on new home-team stories'),
        this.s.notifyNews, (value: boolean) => {
          this.s.notifyNews = value;
          this.s.saveSettings();
        })
      Row({ space: 8 }) {
        Text(t('免打扰', 'Quiet hours'))
          .fontSize(11)
          .fontColor(this.p().inkSoft)
        Slider({ value: this.s.quietStart, min: 0, max: 23, step: 1 })
          .layoutWeight(1)
          .systemMaterial(this.mat())
          .selectedColor(this.p().accent)
          .onChange((value: number) => {
            this.s.quietStart = Math.round(value);
            this.s.saveSettings();
          })
        Slider({ value: this.s.quietEnd, min: 0, max: 23, step: 1 })
          .layoutWeight(1)
          .systemMaterial(this.mat())
          .selectedColor(this.p().accent)
          .onChange((value: number) => {
            this.s.quietEnd = Math.round(value);
            this.s.saveSettings();
          })
        Text(`${this.s.quietStart}:00-${this.s.quietEnd}:00`)
          .fontSize(9)
          .fontColor(this.p().muted)
      }
      .width('100%')
      Text(t('免打扰仅对应用内通知生效，不影响系统日历提醒', 'Quiet hours only affect in-app notifications, not system calendar reminders'))
        .fontSize(9)
        .fontColor(this.p().muted)
        .width('100%')
      Row({ space: 8 }) {
        McButton({
          label: t('发送测试通知', 'Send test'),
          kind: 'ghost',
          onTap: () => {
            this.testNotice();
          },
        })
        Text(t('通知权限需在系统弹窗中允许', 'Allow the system prompt'))
          .fontSize(10)
          .fontColor(this.p().muted)
          .layoutWeight(1)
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

  @Builder
  dockPage() {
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

  @Builder
  livePage() {
    Column({ space: 10 }) {
      this.switchRow(t('启动时自动更新', 'Update on launch'),
        t('仅在前台启动/手动刷新时请求数据，失败自动保留内嵌快照', 'Requests data on foreground launch or manual refresh; falls back to the snapshot on failure'),
        this.s.netRefresh, (value: boolean) => {
          this.s.netRefresh = value;
          this.s.saveSettings();
        })
      this.sectionTitle(t('数据源', 'Source'),
        t('切换数据源会清除实时缓存；自动与镜像优先会在失败时切换候选地址',
          'Switching clears the live cache; auto and mirror-first fall back to the other candidate'))
      Row({ space: 8 }) {
        McChip({
          label: t('自动降级', 'Auto fallback'),
          active: this.s.provider === 'auto',
          onTap: () => {
            this.s.switchProvider('auto');
          },
        })
        McChip({
          label: t('仅 ESPN', 'ESPN only'),
          active: this.s.provider === 'espn',
          onTap: () => {
            this.s.switchProvider('espn');
          },
        })
        McChip({
          label: t('镜像优先', 'Mirror first'),
          active: this.s.provider === 'mirror',
          onTap: () => {
            this.s.switchProvider('mirror');
          },
        })
      }
      .width('100%')
      if (this.s.provider !== 'espn') {
        this.inputRow(
          this.s.provider === 'mirror' ? t('镜像根地址', 'Mirror root') : t('备用镜像根地址', 'Fallback mirror root'),
          this.s.mirror,
          'https://your-mirror.example.com',
          (value: string) => {
            this.s.mirror = value;
            this.s.saveSettings();
          })
      }
      Row({ space: 8 }) {
        McButton({
          label: t('测试连接', 'Test connection'),
          kind: 'ghost',
          onTap: () => {
            this.testState = t('测试中…', 'Testing…');
            testLiveSource().then((result: string) => {
              this.testState = result === 'ok' ? t('连接成功', 'Connection OK') : t('连接失败', 'Connection failed');
              this.toast(this.testState);
            });
          },
        })
        Text(this.testState.length > 0 ? this.testState : t('使用当前数据源检查一次积分榜接口', 'Check one standings request with the current source'))
          .fontSize(10)
          .fontColor(this.p().muted)
          .layoutWeight(1)
      }
      .width('100%')
      Row({ space: 8 }) {
        Text(t('刷新间隔', 'Interval'))
          .fontSize(11)
          .fontColor(this.p().inkSoft)
        Slider({ value: this.s.refreshMinutes, min: 5, max: 60, step: 5 })
          .layoutWeight(1)
          .systemMaterial(this.mat())
          .selectedColor(this.p().accent)
          .onChange((value: number) => {
            this.s.refreshMinutes = Math.round(value);
            this.s.saveSettings();
          })
        Text(`${this.s.refreshMinutes}${t(' 分钟', ' min')}`)
          .fontSize(10)
          .fontColor(this.p().muted)
      }
      .width('100%')
      Text(this.s.dataStampText())
        .fontSize(9)
        .fontColor(this.p().muted)
        .width('100%')
      Row({ space: 8 }) {
        McButton({
          label: this.s.refreshing ? t('更新中…', 'Updating…') : t('立即刷新', 'Refresh now'),
          btnEnabled: !this.s.refreshing,
          onTap: () => {
            refreshLive(true);
          },
        })
        Text(this.s.liveNote.length > 0 ? this.s.liveNote : t('使用内嵌快照', 'Bundled snapshot'))
          .fontSize(10)
          .fontColor(this.p().muted)
          .layoutWeight(1)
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

  @Builder
  namesPage() {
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

  @Builder
  dataPage() {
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

  private openUrl(url: string): void {
    const ctx = this.s.context();
    if (ctx === undefined) {
      return;
    }
    ctx.openLink(url).catch(() => {
      this.toast(t('无法打开链接', 'Cannot open link'));
    });
  }

  @Builder
  aboutRow(label: string, value: string) {
    Row({ space: 8 }) {
      Text(label)
        .fontSize(11)
        .fontColor(this.p().muted)
      Blank()
      Text(value)
        .fontSize(11)
        .fontColor(this.p().ink)
        .textAlign(TextAlign.End)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
  }

  @Builder
  aboutLink(label: string, value: string, url: string) {
    Column({ space: 2 }) {
      Text(label)
        .fontSize(11)
        .fontColor(this.p().muted)
      Text(value)
        .fontSize(11)
        .fontColor(this.p().accent)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      this.openUrl(url);
    })
  }

  @Builder
  aboutPage() {
    Column({ space: 10 }) {
      Column({ space: 8 }) {
        Row({ space: 10 }) {
          Image($rawfile(this.s.logoPath(this.s.homeId)))
            .sourceSize({ width: 120, height: 120 })
            .width(48)
            .height(48)
            .objectFit(ImageFit.Contain)
          Column({ space: 2 }) {
            Text(APP_NAME)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.p().ink)
            Text(`${t('HarmonyOS 原生版', 'HarmonyOS native')} · ${t('足球赛程与主队中心', 'football fixtures & club hub')}`)
              .fontSize(10)
              .fontColor(this.p().inkSoft)
            Text(`v${APP_VERSION} (${APP_BUILD})`)
              .fontSize(10)
              .fontColor(this.p().muted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')
        Divider()
          .color(this.s.edgeColor())
          .strokeWidth(1)
        this.aboutRow(t('版本', 'Version'), `v${APP_VERSION} · build ${APP_BUILD}`)
        this.aboutRow(t('数据快照', 'Snapshot'),
          `${this.s.snapshot.generator_version ?? ''} · ${this.s.snapshot.season ?? ''}`)
        this.aboutRow(t('生成时间', 'Generated'), `${this.s.snapshot.generated_local ?? ''} (UTC+8)`)
        this.aboutRow(t('赛程总数', 'Total fixtures'), `${this.s.snapshot.total_matches ?? 0}`)
        this.aboutRow(t('数据来源', 'Data source'), 'ESPN')
        this.aboutRow(t('开源协议', 'License'), APP_LICENSE)
        Row() {
          Text(t('查看许可证全文 ›', 'View license ›'))
            .fontSize(11)
            .fontColor(this.p().accent)
            .copyOption(CopyOptions.LocalDevice)
            .onClick(() => {
              this.openUrl(APP_LICENSE_URL);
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

      Column({ space: 6 }) {
        Text(t('项目信息', 'Project'))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
          .width('100%')
        this.aboutRow(t('作者', 'Author'), APP_AUTHOR)
        this.aboutLink(t('界面与交互设计参考', 'UI & interaction design reference'),
          `${APP_DESIGNER} · ${APP_DESIGN_PROJECT}`, APP_DESIGN_URL)
        this.aboutLink(t('项目地址', 'Repository'), APP_REPO_URL, APP_REPO_URL)
        this.aboutLink(t('问题反馈', 'Issues'), APP_ISSUES_URL, APP_ISSUES_URL)
        this.aboutLink(t('检查更新', 'Releases'), APP_RELEASES_URL, APP_RELEASES_URL)
      }
      .width('100%')
      .padding(14)
      .backgroundColor(this.s.surface())
      .backgroundEffect(this.s.cardEffect())
      .backgroundBlurStyle(this.s.cardBlur())
      .borderRadius(18)
      .border({ width: 1, color: this.s.edgeColor() })

      Text(t('数据与声明', 'Data & disclaimer'))
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().ink)
        .width('100%')
      Text(t('内嵌数据为 2026/27 赛季编译期快照，联网更新通过 ESPN 公开接口获取，结果仅保存在本机沙箱。',
        'Bundled data is a 2026/27 season snapshot; live updates use public ESPN endpoints and stay in local storage.'))
        .fontSize(10)
        .fontColor(this.p().inkSoft)
      Text(t('球队名称、队徽、联赛标志、球员照片与新闻内容版权归 ESPN、各俱乐部、联赛及相关权利人所有，本应用仅用于学习与个人使用。',
        'Team names, crests, league logos, player photos and news remain the property of ESPN, clubs, leagues and their rights holders. This app is for learning and personal use only.'))
        .fontSize(10)
        .fontColor(this.p().muted)
      Text(t('界面与交互设计参考自 HyperPML 的 MatchdaySiuuu（HTML 版），感谢原作者的工作。',
        'UI and interaction design are inspired by MatchdaySiuuu (HTML version) by HyperPML. Many thanks to the original author.'))
        .fontSize(10)
        .fontColor(this.p().muted)
      Text(t('本应用为学习与个人使用项目，数据可能随赛季更新而变化。',
        'A learning and personal-use project; data may change as the season progresses.'))
        .fontSize(10)
        .fontColor(this.p().muted)
    }
    .width('100%')
  }

  @Builder
  header() {
    Row({ space: 8 }) {
      Row() {
        Text('‹')
          .fontSize(22)
          .fontColor(this.p().ink)
      }
      .width(34)
      .height(34)
      .justifyContent(FlexAlign.Center)
      .borderRadius(17)
      .backgroundColor(withAlpha(this.p().card, 0.5))
      .onClick(() => {
        if (this.page === 'root') {
          this.onClose();
        } else {
          this.onBack();
        }
      })
      Text(this.pageTitle())
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ bottom: 4 })
  }

  @Local lookAt: number = 0;

  @Builder
  lookTabs() {
    Row({ space: 6 }) {
      McChip({
        label: t('主题', 'Theme'),
        active: this.lookAt === 0,
        compactMode: true,
        variant: 'segment',
        onTap: () => {
          this.lookAt = 0;
          this.s.lookAt = 0;
        },
      })
      McChip({
        label: t('壁纸与主队', 'Wallpaper'),
        active: this.lookAt === 1,
        compactMode: true,
        variant: 'segment',
        onTap: () => {
          this.lookAt = 1;
          this.s.lookAt = 1;
        },
      })
      McChip({
        label: t('材质与玻璃', 'Material'),
        active: this.lookAt === 2,
        compactMode: true,
        variant: 'segment',
        onTap: () => {
          this.lookAt = 2;
          this.s.lookAt = 2;
        },
      })
    }
    .width('100%')
  }

  @Builder
  lookShell() {
    Stack({ alignContent: Alignment.Top }) {
      Column()
        .width('100%')
        .height(this.s.contentTop + 86)
        .linearGradient({
          angle: 180,
          colors: [
            [withAlpha(this.p().bg, 1.0), 0.0],
            [withAlpha(this.p().bg, 0.86), 0.62],
            [withAlpha(this.p().bg, 0.0), 1.0],
          ],
        })
        .hitTestBehavior(HitTestMode.None)

      Column({ space: 8 }) {
        this.header()
        this.lookTabs()
        Swiper() {
          Scroll() {
            Column() {
              this.themePage()
            }
            .width('100%')
            .padding({ bottom: 12 + this.s.contentBottom })
          }
          .scrollBar(BarState.Off)
          .align(Alignment.Top)
          .width('100%')
          .height('100%')

          Scroll() {
            Column() {
              this.wallpaperPage()
            }
            .width('100%')
            .padding({ bottom: 12 + this.s.contentBottom })
          }
          .scrollBar(BarState.Off)
          .align(Alignment.Top)
          .width('100%')
          .height('100%')

          Scroll() {
            Column({ space: 10 }) {
              this.materialPage()
              this.immersiveCard()
            }
            .width('100%')
            .padding({ bottom: 12 + this.s.contentBottom })
          }
          .scrollBar(BarState.Off)
          .align(Alignment.Top)
          .width('100%')
          .height('100%')
        }
        .index(this.lookAt)
        .indicator(false)
        .loop(false)
        .onChange((index: number) => {
          this.lookAt = index;
          this.s.lookAt = index;
        })
        .layoutWeight(1)
        .width('100%')
      }
      .width('100%')
      .constraintSize({ maxWidth: 760 })
      .padding({ left: 16, right: 16, top: 10 + this.s.contentTop })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  body() {
    if (this.page === 'notify') {
      this.notifyPage()
    } else if (this.page === 'dock') {
      this.dockPage()
    } else if (this.page === 'live') {
      this.livePage()
    } else if (this.page === 'data') {
      this.dataPage()
    } else if (this.page === 'names') {
      this.namesPage()
    } else if (this.page === 'about') {
      this.aboutPage()
    } else {
      this.rootPage()
    }
  }

  @Builder
  scrollShell() {
    Stack({ alignContent: Alignment.Top }) {
      Column()
        .width('100%')
        .height(this.s.contentTop + 86)
        .linearGradient({
          angle: 180,
          colors: [
            [withAlpha(this.p().bg, 1.0), 0.0],
            [withAlpha(this.p().bg, 0.86), 0.62],
            [withAlpha(this.p().bg, 0.0), 1.0],
          ],
        })
        .hitTestBehavior(HitTestMode.None)

      Scroll() {
        Column({ space: 10 }) {
          this.header()
          this.body()
          Blank().height(20)
        }
        .width('100%')
        .constraintSize({ maxWidth: 760 })
        .padding({ left: 16, right: 16, top: 10 + this.s.contentTop, bottom: 12 + this.s.contentBottom })
      }
      .scrollBar(scrollBarState(this.s.layout))
      .align(Alignment.Top)
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }

  build() {
    if (this.isLook()) {
      this.lookShell()
    } else {
      this.scrollShell()
    }
  }

  private isLook(): boolean {
    return this.page === 'look' || this.page === 'theme' || this.page === 'wallpaper' || this.page === 'material';
  }
}
