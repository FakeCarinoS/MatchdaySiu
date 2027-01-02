import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo } from '@kit.CoreFileKit';
import { uiMaterial } from '@kit.ArkUI';
import { AppStore, store } from '../model/Store';
import { compLabel, t } from '../common/I18n';
import {
  ACCENT_MODES,
  APPEARANCE_MODES,
  McAccentPreset,
  McPalette,
  ThemeSpec,
  accentPresets,
  sanitizeAccentHex,
  themeSpecs,
  withAlpha,
} from '../common/Theme';
import { IMMERSIVE_STYLE_NAMES, immersiveComputeLevel, immersiveMaterial, immersiveStyleLabel, immersiveSupported } from '../common/Immersive';
import { scrollBarState } from '../common/Responsive';
import { McChip } from '../common/McChip';
import { McButton } from '../common/McButton';
import { McCard } from '../common/McCard';
import {
  McChoiceItem,
  McChoiceRow,
  McEmptyState,
  McEntryRow,
  McPageHeader,
  McSectionHeader,
  McSliderRow,
  McSwitchRow,
} from '../common/McSettingRows';
import { syncMatchReminders } from '../service/Reminder';
import { APP_VERSION } from '../common/AppInfo';
import { McBgPreset, bgPresetById, bgPresets } from '../common/Backgrounds';
import { McSearchResult } from '../model/SettingSchema';
import { DENSITY_OPTIONS, LINE_HEIGHT_OPTIONS, McVisualTokens, visualTokens } from '../common/VisualTokens';
import { SettingsNotifyPage } from './settings/SettingsNotifyPage';
import { SettingsDockPage } from './settings/SettingsDockPage';
import { SettingsLivePage } from './settings/SettingsLivePage';
import { SettingsNamesPage } from './settings/SettingsNamesPage';
import { SettingsDataPage } from './settings/SettingsDataPage';
import { SettingsAboutPage } from './settings/SettingsAboutPage';
import { SettingsBackupPage } from './settings/SettingsBackupPage';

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
  @Local totalText: string = '';
  @Local query: string = '';
  @Local searchHits: McSearchResult[] = [];
  @Local lookAt: number = 0;

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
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

  aboutToDisappear(): void {
    this.s.flushPendingSettings();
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

  private applyStrength(value: number): void {
    const v = Math.round(value);
    this.s.glassStrength = v;
    this.s.glass = v <= 35 ? 1 : (v <= 75 ? 2 : 3);
    this.s.saveSettingsLazy();
  }

  private runSearch(value: string): void {
    this.query = value;
    this.searchHits = value.trim().length > 0 ? this.s.searchSettings(value) : [];
  }

  private pageTitle(): string {
    if (this.page === 'look' || this.page === 'theme') {
      return t('主题与外观', 'Theme & appearance');
    }
    if (this.page === 'wallpaper') {
      return t('背景与主队', 'Background & club');
    }
    if (this.page === 'material') {
      return t('材质与动效', 'Material & motion');
    }
    if (this.page === 'notify') {
      return t('通知与提醒', 'Notifications');
    }
    if (this.page === 'dock') {
      return t('布局与导航', 'Layout & navigation');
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
    if (this.page === 'backup') {
      return t('配置备份与恢复', 'Backup & restore');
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
      this.s.setBgSource('custom');
      this.toast(t('壁纸已更新', 'Wallpaper updated'));
    } catch (error) {
      this.toast(t('选择图片失败', 'Failed to pick image'));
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

  private appearanceItems(): McChoiceItem[] {
    const out: McChoiceItem[] = [];
    for (let i = 0; i < APPEARANCE_MODES.length; i++) {
      const mode = APPEARANCE_MODES[i];
      out.push({
        value: mode,
        label: mode === 'auto' ? t('跟随系统', 'Follow system')
          : (mode === 'dark' ? t('深色', 'Dark') : t('浅色', 'Light')),
      });
    }
    return out;
  }

  private accentItems(): McChoiceItem[] {
    const out: McChoiceItem[] = [];
    for (let i = 0; i < ACCENT_MODES.length; i++) {
      const mode = ACCENT_MODES[i];
      out.push({
        value: mode,
        label: mode === 'preset' ? t('预设色板', 'Preset')
          : (mode === 'club' ? t('主队主色', 'Club')
            : (mode === 'wall' ? t('壁纸取色', 'Wallpaper') : t('跟随主题', 'Theme'))),
      });
    }
    return out;
  }

  private bgSourceItems(): McChoiceItem[] {
    return [
      { value: 'theme', label: t('跟随主题', 'Theme') },
      { value: 'preset', label: t('背景预设', 'Preset') },
      { value: 'custom', label: t('自定义照片', 'Photo') },
    ];
  }

  private densityItems(): McChoiceItem[] {
    const out: McChoiceItem[] = [];
    for (let i = 0; i < DENSITY_OPTIONS.length; i++) {
      const id = DENSITY_OPTIONS[i];
      out.push({
        value: id,
        label: id === 'compact' ? t('紧凑', 'Compact')
          : (id === 'comfortable' ? t('舒适', 'Comfortable') : t('标准', 'Standard')),
      });
    }
    return out;
  }

  private lineHeightItems(): McChoiceItem[] {
    const out: McChoiceItem[] = [];
    for (let i = 0; i < LINE_HEIGHT_OPTIONS.length; i++) {
      const value = LINE_HEIGHT_OPTIONS[i];
      out.push({ value: `${value}`, label: `${value.toFixed(2)}x` });
    }
    return out;
  }

  private lineHeightValue(): string {
    if (this.s.lineHeightScale <= 1.08) {
      return '1';
    }
    if (this.s.lineHeightScale <= 1.22) {
      return '1.15';
    }
    return '1.3';
  }

  private specBg(spec: ThemeSpec): string {
    return this.s.resolvedDark() ? spec.dark.bg : spec.light.bg;
  }

  private specCard(spec: ThemeSpec): string {
    return this.s.resolvedDark() ? spec.dark.card : spec.light.card;
  }

  private specAccent(spec: ThemeSpec): string {
    return this.s.resolvedDark() ? spec.dark.accent : spec.light.accent;
  }

  private previewBgColor(): string {
    if (this.s.bgSource === 'preset') {
      return bgPresetById(this.s.bgPreset).preview;
    }
    return this.p().bg;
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
  searchRow(result: McSearchResult) {
    McEntryRow({
      icon: result.page,
      title: result.title,
      desc: `${result.groupLabel} · ${result.desc}`,
      summary: result.summary,
      onTap: () => {
        this.onNavigate(result.page);
      },
    })
  }

  @Builder
  searchResults() {
    McCard() {
      Column({ space: 2 }) {
        if (this.searchHits.length === 0) {
          McEmptyState({
            title: t('没有找到匹配的设置项', 'No matching settings'),
            desc: t('试试搜索“深色”“密度”“导航”“备份”等关键词', 'Try keywords like dark, density, navigation or backup'),
          })
        } else {
          Text(`${t('找到', 'Found')} ${this.searchHits.length} ${t('项', 'items')}`)
            .fontSize(this.tk().caption)
            .fontColor(this.p().muted)
            .width('100%')
          ForEach(this.searchHits, (result: McSearchResult) => {
            this.searchRow(result)
          }, (result: McSearchResult) => `${result.key}-${result.title}`)
        }
      }
      .width('100%')
    }
  }

  @Builder
  rootPage() {
    Column({ space: this.tk().sectionGap }) {
      Row({ space: 8 }) {
        TextInput({ text: this.query, placeholder: t('搜索设置项，如深色、密度、导航…', 'Search settings, e.g. dark, density, nav…') })
          .height(this.tk().inputHeight)
          .fontSize(this.tk().body)
          .layoutWeight(1)
          .backgroundColor(this.s.surfaceSoft())
          .borderRadius(this.tk().chipRadius)
          .onChange((value: string) => {
            this.runSearch(value);
          })
        if (this.query.length > 0) {
          Text(t('清除', 'Clear'))
            .fontSize(this.tk().caption)
            .fontColor(this.p().accent)
            .padding({ left: 8, right: 8, top: 6, bottom: 6 })
            .onClick(() => {
              this.runSearch('');
            })
        }
      }
      .width('100%')

      if (this.query.trim().length > 0) {
        this.searchResults()
      } else {
        McSectionHeader({ title: t('外观', 'Appearance'), desc: t('主题、背景、材质、密度与动效', 'Theme, background, material, density and motion') })
        McCard() {
          Column({ space: 2 }) {
            McEntryRow({
              icon: 'look',
              title: t('主题与外观', 'Theme & appearance'),
              desc: t('外观模式、强调色、字号', 'Appearance mode, accent, text size'),
              summary: this.s.settingSummaries()['theme'] ?? '',
              onTap: () => {
                this.onNavigate('theme');
              },
            })
            McEntryRow({
              icon: 'wallpaper',
              title: t('背景与主队', 'Background & club'),
              desc: t('背景预设、自定义照片、遮罩与氛围光', 'Presets, custom photo, veil and glow'),
              summary: this.s.settingSummaries()['bgSource'] ?? '',
              onTap: () => {
                this.onNavigate('wallpaper');
              },
            })
            McEntryRow({
              icon: 'material',
              title: t('材质与动效', 'Material & motion'),
              desc: t('毛玻璃、密度、行高、减弱动效与触感', 'Glass, density, line height, motion and haptics'),
              summary: this.s.settingSummaries()['density'] ?? '',
              onTap: () => {
                this.onNavigate('material');
              },
            })
          }
          .width('100%')
        }

        McSectionHeader({ title: t('布局与导航', 'Layout & navigation'), desc: t('首页卡片、快捷入口与导航栏', 'Home cards, shortcuts and navigation') })
        McCard() {
          Column({ space: 2 }) {
            McEntryRow({
              icon: 'dock',
              title: t('布局与导航', 'Layout & navigation'),
              desc: t('布局预设、首页卡片、快捷入口、导航模块', 'Presets, home cards, shortcuts, dock modules'),
              summary: this.s.layoutPresetLabel(this.s.layoutPreset),
              onTap: () => {
                this.onNavigate('dock');
              },
            })
          }
          .width('100%')
        }

        McSectionHeader({ title: t('通知与数据', 'Notifications & data'), desc: t('提醒、联网刷新、缓存与球员叫法', 'Alerts, refresh, cache and player names') })
        McCard() {
          Column({ space: 2 }) {
            McEntryRow({
              icon: 'notify',
              title: t('通知与提醒', 'Notifications & alerts'),
              desc: t('开赛、比分、新闻、实况窗与免打扰', 'Kickoff, score, news, Live View and quiet hours'),
              summary: this.notifySummary(),
              onTap: () => {
                this.onNavigate('notify');
              },
            })
            McEntryRow({
              icon: 'live',
              title: t('数据更新', 'Data updates'),
              desc: t('数据源、镜像、代理与刷新间隔', 'Source, mirror, proxy and refresh interval'),
              summary: this.providerSummary(),
              onTap: () => {
                this.onNavigate('live');
              },
            })
            McEntryRow({
              icon: 'squad',
              title: t('球员叫法', 'Player names'),
              desc: t('自定义球员显示名称', 'Custom player display names'),
              summary: `${this.s.customNameList().length} ${t('项自定义', 'custom')}`,
              onTap: () => {
                this.onNavigate('names');
              },
            })
            McEntryRow({
              icon: 'data',
              title: t('数据与存储', 'Data & storage'),
              desc: t('缓存、导出与分范围重置', 'Cache, export and scoped reset'),
              summary: this.totalText,
              onTap: () => {
                this.onNavigate('data');
              },
            })
          }
          .width('100%')
        }

        McSectionHeader({ title: t('备份与关于', 'Backup & about'), desc: '' })
        McCard() {
          Column({ space: 2 }) {
            McEntryRow({
              icon: 'backup',
              title: t('配置备份与恢复', 'Backup & restore'),
              desc: t('导出或导入可移植设置文本', 'Export or import portable settings text'),
              summary: '',
              onTap: () => {
                this.onNavigate('backup');
              },
            })
            McEntryRow({
              icon: 'about',
              title: t('关于 MatchdaySiu', 'About MatchdaySiu'),
              desc: t('版本、数据快照与开源信息', 'Version, snapshot and open source'),
              summary: `v${APP_VERSION}`,
              onTap: () => {
                this.onNavigate('about');
              },
            })
          }
          .width('100%')
        }

        Text(t('所有修改即时生效并自动保存', 'Changes apply instantly and are saved'))
          .fontSize(this.tk().tiny)
          .fontColor(this.p().muted)
          .width('100%')
          .textAlign(TextAlign.Center)
          .padding({ top: 4 })
      }
    }
    .width('100%')
  }

  @Builder
  previewCard() {
    McCard({ tone: 'soft' }) {
      Column({ space: 8 }) {
        Row({ space: 6 }) {
          Column()
            .width(10)
            .height(10)
            .borderRadius(5)
            .backgroundColor(this.p().accent)
          Text(t('实时预览', 'Live preview'))
            .fontSize(this.tk().small)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().ink)
          Blank()
          Text(t('表面 / 强调色 / 密度 / 字号', 'Surface / accent / density / text'))
            .fontSize(this.tk().tiny)
            .fontColor(this.p().muted)
        }
        .width('100%')
        Column({ space: 6 }) {
          Text(t('示例卡片标题', 'Sample card title'))
            .fontSize(this.tk().sectionTitle)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().ink)
          Text(t('正文与辅助文字会随主题、强调色、密度和字号实时变化。',
            'Body and helper text follow theme, accent, density and text size.'))
            .fontSize(this.tk().body)
            .fontColor(this.p().inkSoft)
            .lineHeight(this.tk().body * 1.35 * this.tk().lineHeightScale)
          Row({ space: 8 }) {
            Text(t('主按钮', 'Primary'))
              .fontSize(this.tk().small)
              .fontColor(this.p().onAccent)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .backgroundColor(this.p().accent)
              .borderRadius(this.tk().chipRadius + 4)
            Text(t('柔和标签', 'Soft chip'))
              .fontSize(this.tk().small)
              .fontColor(this.p().accent)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .backgroundColor(this.p().accentSoft)
              .borderRadius(this.tk().chipRadius)
            Text(t('成功', 'OK'))
              .fontSize(this.tk().caption)
              .fontColor(this.p().success)
          }
        }
        .width('100%')
        .padding(this.tk().cardPadding)
        .backgroundColor(this.p().card)
        .borderRadius(this.tk().cardRadius)
        .border({ width: 1, color: this.s.edgeColor() })
      }
      .width('100%')
    }
  }

  @Builder
  themeTile(spec: ThemeSpec) {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        Column()
          .width('100%')
          .height(44)
          .backgroundColor(this.specBg(spec))
        Column()
          .width('100%')
          .height(20)
          .backgroundColor(this.specCard(spec))
          .borderRadius(6)
          .margin({ top: 8, left: 8, right: 8 })
        Row({ space: 4 }) {
          Column()
            .width(10)
            .height(10)
            .borderRadius(5)
            .backgroundColor(this.specAccent(spec))
          Column()
            .width(24)
            .height(4)
            .borderRadius(2)
            .backgroundColor(withAlpha(this.s.theme === spec.id ? this.specAccent(spec) : this.p().muted, 0.5))
        }
        .margin({ top: 15, left: 13 })
      }
      .width('100%')
      .height(44)
      .clip(true)
      .borderRadius(this.tk().chipRadius + 2)
      .border({
        width: this.s.theme === spec.id ? 2 : 1,
        color: this.s.theme === spec.id ? this.p().accent : this.p().line,
      })

      Text(this.s.resolvedLang() === 'en' ? spec.nameEn : spec.nameZh)
        .fontSize(this.tk().caption)
        .fontColor(this.s.theme === spec.id ? this.p().accent : this.p().inkSoft)
        .maxLines(1)
    }
    .width('31%')
    .margin({ right: '3.5%', bottom: 8 })
    .onClick(() => {
      this.s.theme = spec.id;
      this.s.saveSettings();
    })
  }

  @Builder
  themePage() {
    Column({ space: this.tk().sectionGap }) {
      this.previewCard()

      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({
            title: t('语言', 'Language'),
            desc: `${t('当前生效：', 'Active: ')}${this.s.resolvedLang() === 'zh' ? '简体中文' : 'English'}`,
          })
          Row({ space: 6 }) {
            McChip({
              label: t('跟随系统', 'Follow system'),
              active: this.s.lang === 'system',
              compactMode: true,
              onTap: () => {
                this.s.lang = 'system';
                this.s.saveSettings();
                syncMatchReminders();
              },
            })
            McChip({
              label: t('简体中文', '简体中文'),
              active: this.s.lang === 'zh',
              compactMode: true,
              onTap: () => {
                this.s.lang = 'zh';
                this.s.saveSettings();
                syncMatchReminders();
              },
            })
            McChip({
              label: 'English',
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
        }
        .width('100%')
      }

      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({
            title: t('外观模式', 'Appearance mode'),
            desc: t('跟随系统时，任意主题都会切换到对应的浅色/深色变体', 'Follow system switches every theme to its light or dark variant'),
          })
          McChoiceRow({
            items: this.appearanceItems(),
            selected: this.s.appearanceMode,
            onPick: (value: string) => {
              this.s.setAppearanceMode(value);
            },
          })
          McSectionHeader({
            title: t('配色主题', 'Theme'),
            desc: t('每套主题均提供浅色与深色配对调色板', 'Every theme ships paired light and dark palettes'),
          })
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(themeSpecs(), (spec: ThemeSpec) => {
              this.themeTile(spec)
            }, (spec: ThemeSpec) => spec.id)
          }
          .width('100%')

          this.swatchCard()
          this.wallCard()
        }
        .width('100%')
      }

      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({
            title: t('强调色', 'Accent colour'),
            desc: t('可从主题、预设色板、当前主队主色或壁纸取色中选择', 'Choose from theme, presets, home club colour or wallpaper'),
          })
          McChoiceRow({
            items: this.accentItems(),
            selected: this.s.accentMode,
            onPick: (value: string) => {
              this.s.setAccentMode(value);
            },
          })
          Row({ space: 8 }) {
            Column()
              .width(24)
              .height(24)
              .borderRadius(12)
              .backgroundColor(this.p().accent)
              .border({ width: 1, color: this.p().line })
            Text(`${t('当前强调色', 'Current accent')} ${this.p().accent}`)
              .fontSize(this.tk().small)
              .fontColor(this.p().inkSoft)
              .layoutWeight(1)
            if (this.s.accentMode === 'club') {
              Text(this.s.clubColorHex().length > 0 ? this.s.clubColorHex() : t('主队无配色，回退主题色', 'No club colour, theme fallback'))
                .fontSize(this.tk().caption)
                .fontColor(this.p().muted)
            }
          }
          .width('100%')

          if (this.s.accentMode === 'preset') {
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(accentPresets(), (preset: McAccentPreset) => {
                Column() {
                  Column()
                    .width(32)
                    .height(32)
                    .borderRadius(16)
                    .backgroundColor(preset.hex)
                    .border({
                      width: this.s.accentHex === sanitizeAccentHex(preset.hex) ? 2 : 1,
                      color: this.s.accentHex === sanitizeAccentHex(preset.hex) ? this.p().ink : this.p().line,
                    })
                }
                .width(44)
                .height(44)
                .justifyContent(FlexAlign.Center)
                .margin({ right: 4, bottom: 6 })
                .onClick(() => {
                  this.s.setAccentHex(preset.hex);
                })
              }, (preset: McAccentPreset) => preset.hex)
            }
            .width('100%')
          }
          if (this.s.accentMode === 'wall') {
            Row({ space: 8 }) {
              Column()
                .width(24)
                .height(24)
                .borderRadius(12)
                .backgroundColor(this.s.wallAccent)
                .border({ width: 1, color: this.p().line })
              Text(this.s.bgUri.length > 0
                ? t('将使用壁纸提取的主色', 'Uses the colour extracted from your wallpaper')
                : t('尚未选择壁纸，回退主题强调色', 'No wallpaper yet, falls back to the theme accent'))
                .fontSize(this.tk().caption)
                .fontColor(this.p().muted)
                .layoutWeight(1)
            }
            .width('100%')
          }
        }
        .width('100%')
      }

      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({
            title: t('字号', 'Text size'),
            desc: t('整页文字等比缩放，立即生效', 'Scales all text in the app instantly'),
          })
          Row({ space: 8 }) {
            this.sizeChip(0.9, t('小', 'Small'))
            this.sizeChip(1, t('标准', 'Default'))
            this.sizeChip(1.1, t('大', 'Large'))
            this.sizeChip(1.2, t('特大', 'Largest'))
          }
          .width('100%')
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  swatchCard() {
    Column({ space: 8 }) {
      Row() {
        Text(t('自定义底色', 'Custom background'))
          .fontSize(this.tk().body)
          .fontColor(this.s.theme === 'custom' ? this.p().accent : this.p().ink)
        Blank()
        if (this.s.theme === 'custom') {
          Text(t('使用中', 'Active'))
            .fontSize(this.tk().tiny)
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
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surfaceSoft())
    .borderRadius(this.tk().cardRadius - 4)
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
          .fontSize(this.tk().body)
          .fontColor(this.s.theme === 'wall' ? this.p().accent : this.p().ink)
        Text(t('从壁纸提取主色生成配色', 'Derive the palette from your wallpaper'))
          .fontSize(this.tk().tiny)
          .fontColor(this.p().muted)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (this.s.theme === 'wall') {
        Text(t('使用中', 'Active'))
          .fontSize(this.tk().tiny)
          .fontColor(this.p().accent)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(8)
      }
      if (this.s.bgUri.length === 0) {
        Text(t('未设壁纸', 'No wallpaper'))
          .fontSize(this.tk().tiny)
          .fontColor(this.p().muted)
      }
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 8, bottom: 8 })
    .borderRadius(this.tk().chipRadius + 2)
    .backgroundColor(this.s.surfaceSoft())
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
  bgPresetTile(preset: McBgPreset) {
    Column({ space: 6 }) {
      Column()
        .width('100%')
        .height(40)
        .borderRadius(this.tk().chipRadius + 2)
        .backgroundColor(preset.preview)
        .linearGradient({
          angle: preset.angle,
          colors: preset.kind === 'solid'
            ? [[preset.colors[0], 0.0], [preset.colors[0], 1.0]]
            : [[preset.colors[0], 0.0], [preset.colors[Math.min(1, preset.colors.length - 1)], 0.55],
              [preset.colors[Math.min(2, preset.colors.length - 1)], 1.0]],
        })
        .border({
          width: this.s.bgSource === 'preset' && this.s.bgPreset === preset.id ? 2 : 1,
          color: this.s.bgSource === 'preset' && this.s.bgPreset === preset.id ? this.p().accent : this.p().line,
        })
      Text(this.s.resolvedLang() === 'en' ? preset.nameEn : preset.nameZh)
        .fontSize(this.tk().tiny)
        .fontColor(this.s.bgSource === 'preset' && this.s.bgPreset === preset.id ? this.p().accent : this.p().inkSoft)
        .maxLines(1)
    }
    .width('31%')
    .margin({ right: '3.5%', bottom: 8 })
    .onClick(() => {
      this.s.setBgPreset(preset.id);
    })
  }

  @Builder
  wallpaperPage() {
    Column({ space: this.tk().sectionGap }) {
      McCard() {
        Column({ space: this.tk().sectionGap }) {
          Row({ space: 10 }) {
            Image($rawfile(this.s.logoPath(this.s.homeId)))
              .sourceSize({ width: 96, height: 96 })
              .width(34)
              .height(34)
              .objectFit(ImageFit.Contain)
            Column({ space: 2 }) {
              Text(this.s.displayName(this.s.homeId))
                .fontSize(this.tk().body)
                .fontColor(this.p().ink)
              Text(compLabel(this.s.leagueOfHome()))
                .fontSize(this.tk().tiny)
                .fontColor(this.p().muted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            Text(t('切换主队', 'Switch'))
              .fontSize(this.tk().small)
              .fontColor(this.p().accent)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .backgroundColor(this.p().accentSoft)
              .borderRadius(this.tk().chipRadius)
              .onClick(() => {
                this.s.teamPicker = true;
              })
          }
          .width('100%')

          McSectionHeader({
            title: t('背景来源', 'Background source'),
            desc: t('跟随主题、使用预设背景或选择自定义照片', 'Follow theme, use a preset, or pick a custom photo'),
          })
          McChoiceRow({
            items: this.bgSourceItems(),
            selected: this.s.bgSource,
            onPick: (value: string) => {
              this.s.setBgSource(value);
            },
          })
          if (this.s.bgSource === 'preset') {
            McSectionHeader({
              title: t('背景预设', 'Background presets'),
              desc: t('纯色、渐变与纹理三类预设', 'Solid, gradient and patterned presets'),
            })
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(bgPresets(), (preset: McBgPreset) => {
                this.bgPresetTile(preset)
              }, (preset: McBgPreset) => preset.id)
            }
            .width('100%')
          }
          if (this.s.bgSource === 'custom') {
            Row({ space: 8 }) {
              McButton({
                label: this.s.bgUri.length > 0 ? t('更换壁纸', 'Change wallpaper') : t('选择壁纸', 'Pick wallpaper'),
                kind: 'ghost',
                btnHeight: this.tk().inputHeight,
                onTap: () => {
                  this.pickBackground();
                },
              })
              if (this.s.bgUri.length > 0) {
                McButton({
                  label: t('清除壁纸', 'Clear'),
                  kind: 'danger',
                  btnHeight: this.tk().inputHeight,
                  onTap: () => {
                    this.s.clearBackground();
                    this.toast(t('已清除自定义壁纸', 'Custom wallpaper cleared'));
                  },
                })
              }
            }
            .width('100%')
            if (this.s.bgUri.length === 0) {
              Text(t('未选择照片，将自动回退到背景预设', 'No photo selected; falls back to the background preset'))
                .fontSize(this.tk().tiny)
                .fontColor(this.p().muted)
                .width('100%')
            }
          }

          if (this.s.bgSource !== 'theme') {
            McSliderRow({
              label: t('遮罩', 'Veil'),
              sliderValue: this.s.bgVeilStrength,
              minValue: 0,
              maxValue: 100,
              sliderStep: 2,
              valueText: `${this.s.bgVeilStrength}%`,
              onChanged: (value: number) => {
                this.s.bgVeilStrength = Math.round(value);
                this.s.saveSettingsLazy();
              },
            })
          }
          if (this.s.bgSource === 'theme') {
            Text(t('跟随主题时使用主题背景与氛围光；在主题页可调整氛围光。',
              'Theme background follows the selected theme; adjust ambient glow on the theme page.'))
              .fontSize(this.tk().tiny)
              .fontColor(this.p().muted)
              .width('100%')
          }
          McSwitchRow({
            label: t('氛围光', 'Ambient glow'),
            desc: t('背景上叠加柔和圆形光斑；默认关闭以保持画面干净',
              'Soft colour blobs over the background; off by default for a clean look'),
            rowValue: this.s.glow,
            onChanged: (checked: boolean) => {
              this.s.glow = checked;
              this.s.saveSettings();
            },
          })
        }
        .width('100%')
      }

      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({
            title: t('恢复默认外观', 'Reset appearance'),
            desc: t('仅重置主题、强调色、背景与材质参数，不影响布局、收藏、已读与缓存',
              'Resets theme, accent, background and material only; layout, saves, read state and cache are kept'),
          })
          McButton({
            label: t('恢复默认外观', 'Reset appearance'),
            kind: 'ghost',
            btnHeight: this.tk().inputHeight,
            onTap: () => {
              this.getUIContext().showAlertDialog({
                title: t('恢复默认外观', 'Reset appearance'),
                message: t('将重置主题、外观模式、强调色、背景、材质、字号、密度与动效偏好。',
                  'Resets theme, appearance mode, accent, background, material, text size, density and motion preferences.'),
                buttons: [
                  {
                    value: t('取消', 'Cancel'),
                    action: () => {
                    },
                  },
                  {
                    value: t('确认', 'Confirm'),
                    action: () => {
                      this.s.resetAppearance();
                      this.toast(t('已恢复默认外观', 'Appearance reset'));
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
  materialPage() {
    Column({ space: this.tk().sectionGap }) {
      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({ title: t('毛玻璃与材质', 'Glass & material'), desc: '' })
          McSwitchRow({
            label: t('磨玻璃界面', 'Frosted glass'),
            desc: '',
            rowValue: this.s.frosted,
            onChanged: (checked: boolean) => {
              this.s.frosted = checked;
              this.s.saveSettings();
            },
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
                .fontSize(this.tk().caption)
                .fontColor(this.p().muted)
            }
            .width('100%')

            McSliderRow({
              label: t('强度', 'Strength'),
              sliderValue: this.s.glassStrength,
              minValue: 0,
              maxValue: 100,
              sliderStep: 2,
              valueText: `${this.s.glassStrength}%`,
              onChanged: (value: number) => {
                this.applyStrength(value);
              },
            })
            Row({ space: 8 }) {
              Text(t('渲染路线', 'Render path'))
                .fontSize(this.tk().small)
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
            McSliderRow({
              label: t('卡片透明', 'Card alpha'),
              sliderValue: this.s.cardOpacity,
              minValue: 50,
              maxValue: 100,
              sliderStep: 2,
              valueText: `${this.s.cardOpacity}%`,
              onChanged: (value: number) => {
                this.s.cardOpacity = Math.round(value);
                this.s.saveSettingsLazy();
              },
            })
          }
        }
        .width('100%')
      }

      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({
            title: t('界面密度', 'Density'),
            desc: t('统一调整卡片内边距、列表行高与设置行间距', 'Scales card padding, list row height and setting row spacing'),
          })
          McChoiceRow({
            items: this.densityItems(),
            selected: this.s.density,
            onPick: (value: string) => {
              this.s.setDensity(value);
            },
          })
          McSectionHeader({
            title: t('读性', 'Readability'),
            desc: t('行高系数与字号共同作用于正文、标题与辅助文字', 'Line height and text size apply to body, titles and captions'),
          })
          McChoiceRow({
            items: this.lineHeightItems(),
            selected: this.lineHeightValue(),
            onPick: (value: string) => {
              const parsed = Number.parseFloat(value);
              this.s.setLineHeightScale(Number.isNaN(parsed) ? 1 : parsed);
            },
          })
          McSwitchRow({
            label: t('减弱动效', 'Reduce motion'),
            desc: t('减少或跳过页面切换、浮层与装饰动画', 'Shortens or skips page, overlay and decorative animations'),
            rowValue: this.s.reduceMotion,
            onChanged: (checked: boolean) => {
              this.s.setReduceMotion(checked);
            },
          })
          McSwitchRow({
            label: t('触感反馈', 'Haptic feedback'),
            desc: t('收藏、切换与确认操作时的震动反馈', 'Vibration feedback on save, switch and confirm actions'),
            rowValue: this.s.haptic,
            onChanged: (checked: boolean) => {
              this.s.setHaptic(checked);
            },
          })
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  immersiveCard() {
    McCard() {
      Column({ space: this.tk().sectionGap }) {
        McSectionHeader({
          title: t('沉浸光感', 'Immersive light'),
          desc: t('系统级光影材质：底栏与半模态面板自动获得透底折射、边缘高光与光感反馈。',
            'System light material for dock and sheets: refraction, edge highlight, light feedback.'),
        })
        Row({ space: 8 }) {
          Text(t('设备状态', 'Device'))
            .fontSize(this.tk().small)
            .fontColor(this.p().inkSoft)
            .width(56)
          Text(this.immersiveDeviceText())
            .fontSize(this.tk().caption)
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
          .fontSize(this.tk().tiny)
          .fontColor(this.p().muted)
          .width('100%')
      }
      .width('100%')
    }
  }

  @Builder
  header() {
    McPageHeader({
      title: this.pageTitle(),
      onBack: () => {
        if (this.page === 'root') {
          this.onClose();
        } else {
          this.onBack();
        }
      },
    })
  }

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
        label: t('背景与主队', 'Background'),
        active: this.lookAt === 1,
        compactMode: true,
        variant: 'segment',
        onTap: () => {
          this.lookAt = 1;
          this.s.lookAt = 1;
        },
      })
      McChip({
        label: t('材质与动效', 'Material'),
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
            Column({ space: this.tk().sectionGap }) {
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
      SettingsNotifyPage()
    } else if (this.page === 'dock') {
      SettingsDockPage()
    } else if (this.page === 'live') {
      SettingsLivePage()
    } else if (this.page === 'data') {
      SettingsDataPage({
        onCacheChanged: () => {
          this.refreshCacheText();
        },
        onNavigate: (next: string) => {
          this.onNavigate(next);
        },
      })
    } else if (this.page === 'names') {
      SettingsNamesPage()
    } else if (this.page === 'backup') {
      SettingsBackupPage()
    } else if (this.page === 'about') {
      SettingsAboutPage()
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
        Column({ space: this.tk().sectionGap }) {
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
