import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { AppStore, store } from '../model/Store';
import { McNewsItem, McMatch, McTeamRef } from '../model/Types';
import { McPalette, withAlpha } from '../common/Theme';
import { McVisualTokens, visualTokens } from '../common/VisualTokens';
import { compLabel, moduleLabel, t } from '../common/I18n';
import { moduleIcon } from '../common/Icons';
import { scrollBarState } from '../common/Responsive';
import { McChip } from '../common/McChip';
import lazy { SettingsPage } from './SettingsPage';
import { StreamManagerPanel } from './StreamPanel';

interface McAvatarPreset {
  key: string;
  from: string;
  to: string;
}

const AVATAR_PRESETS: McAvatarPreset[] = [
  { key: 'p1', from: '#F06292', to: '#AD1457' },
  { key: 'p2', from: '#4FC3F7', to: '#1565C0' },
  { key: 'p3', from: '#81C784', to: '#1B5E20' },
  { key: 'p4', from: '#FFB74D', to: '#E65100' },
  { key: 'p5', from: '#B39DDB', to: '#4527A0' },
  { key: 'p6', from: '#90A4AE', to: '#263238' },
];

@ComponentV2
export struct ProfilePage {
  @Local s: AppStore = store();
  @Local editProfile: boolean = false;
  @Local nickDraft: string = '';
  @Local favTab: string = 'match';
  @Local picking: string = '';
  @Local followOpen: boolean = false;
  @Local avatarOpen: boolean = false;
  @Local sheetMode: string = 'avatar';
  @Local pendingAvatar: string = '';
  @Local avatarBusy: boolean = false;

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private presetOf(key: string): McAvatarPreset | undefined {
    for (let i = 0; i < AVATAR_PRESETS.length; i++) {
      if (AVATAR_PRESETS[i].key === key) {
        return AVATAR_PRESETS[i];
      }
    }
    return undefined;
  }

  private async cropSquare(uri: string, dest: string): Promise<boolean> {
    try {
      const srcFile = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      const source = image.createImageSource(srcFile.fd);
      const info = await source.getImageInfo();
      const w = info.size.width;
      const h = info.size.height;
      const side = Math.min(w, h);
      const region: image.Region = {
        x: Math.floor((w - side) / 2),
        y: Math.floor((h - side) / 2),
        size: { width: side, height: side },
      };
      const options: image.DecodingOptions = {
        desiredRegion: region,
        desiredSize: { width: 480, height: 480 },
      };
      const pixel = await source.createPixelMap(options);
      const packer = image.createImagePacker();
      const data = await packer.packToData(pixel, { format: 'image/jpeg', quality: 92 });
      const out = fileIo.openSync(dest, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(out.fd, data);
      fileIo.closeSync(out);
      fileIo.closeSync(srcFile);
      pixel.release();
      await source.release();
      packer.release();
      return true;
    } catch (error) {
      return false;
    }
  }

  async pickAvatar(): Promise<void> {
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
      this.avatarBusy = true;
      const dest = ctx.filesDir + '/avatar_pending.img';
      const ok = await this.cropSquare(result.photoUris[0], dest);
      this.avatarBusy = false;
      if (!ok) {
        this.toast(t('图片处理失败', 'Failed to process image'));
        return;
      }
      this.pendingAvatar = dest;
    } catch (error) {
      this.avatarBusy = false;
      this.toast(t('选择图片失败', 'Failed to pick image'));
    }
  }

  private commitAvatar(): void {
    const ctx = this.s.context();
    if (ctx === undefined || this.pendingAvatar.length === 0) {
      return;
    }
    try {
      const dest = ctx.filesDir + '/avatar.img';
      const src = fileIo.openSync(this.pendingAvatar, fileIo.OpenMode.READ_ONLY);
      const out = fileIo.openSync(dest, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
      fileIo.copyFileSync(src.fd, out.fd);
      fileIo.closeSync(src);
      fileIo.closeSync(out);
      this.s.avatarUri = dest;
      this.s.avatarPreset = '';
      this.s.saveSettings();
      this.pendingAvatar = '';
      this.avatarOpen = false;
      this.toast(t('头像已更新', 'Avatar updated'));
    } catch (error) {
      this.toast(t('保存失败', 'Failed to save'));
    }
  }

  private saveNick(): void {
    this.s.nickname = this.nickDraft.trim();
    this.s.saveSettings();
    this.avatarOpen = false;
    this.toast(t('昵称已保存', 'Nickname saved'));
  }

  private favMatches(): McMatch[] {
    const out: McMatch[] = [];
    const ids = this.s.favMatchIds();
    for (let i = 0; i < ids.length; i++) {
      const m = this.s.matchById(ids[i]);
      if (m !== undefined) {
        out.push(m);
      }
    }
    return out;
  }

  private favNews(): McNewsItem[] {
    const out: McNewsItem[] = [];
    const ids = this.s.favNewsIds();
    for (let i = 0; i < ids.length; i++) {
      const item = this.s.newsById(ids[i]);
      if (item !== undefined) {
        out.push(item);
      }
    }
    return out;
  }

  private syncOverlay(): void {
    this.s.overlayDepth = this.s.navStack.size();
  }

  private popOne(): void {
    this.s.flushPendingSettings();
    this.s.navStack.pop();
    this.syncOverlay();
  }

  private openSettings(target: string): void {
    if (target === 'theme') {
      this.s.lookAt = 0;
      this.s.navStack.pushPathByName('look', '');
      this.syncOverlay();
      return;
    }
    if (target === 'wallpaper') {
      this.s.lookAt = 1;
      this.s.navStack.pushPathByName('look', '');
      this.syncOverlay();
      return;
    }
    if (target === 'material') {
      this.s.lookAt = 2;
      this.s.navStack.pushPathByName('look', '');
      this.syncOverlay();
      return;
    }
    if (target === 'backup') {
      this.s.navStack.pushPathByName('backup', '');
      this.syncOverlay();
      return;
    }
    this.s.navStack.pushPathByName(target, '');
    this.syncOverlay();
  }

  @Builder
  settingsDest(name: string) {
    NavDestination() {
      Column() {
        ForEach([this.s.lang], (lang: string) => {
          SettingsPage({
            page: name,
            onBack: () => {
              this.popOne();
            },
            onClose: () => {
              this.popOne();
            },
            onNavigate: (next: string) => {
              this.openSettings(next);
            },
          })
        }, (lang: string) => lang)
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .systemTransition(NavigationSystemTransitionType.FADE)
    .backgroundColor(Color.Transparent)
    .onShown(() => {
      this.s.overlayDepth = this.s.navStack.size();
    })
    .onHidden(() => {
      this.s.overlayDepth = this.s.navStack.size();
    })
    .width('100%')
    .height('100%')
  }

  @Builder
  gear() {
    Row() {
      SymbolGlyph($r('sys.symbol.gearshape'))
        .fontSize(18)
        .fontColor([this.p().ink])
    }
    .width(42)
    .height(42)
    .justifyContent(FlexAlign.Center)
    .borderRadius(21)
    .backgroundColor(withAlpha(this.p().card, 0.55))
    .backgroundBlurStyle(this.s.cardBlur())
    .border({ width: 1, color: withAlpha(this.p().onAccent, 0.35) })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.92 })
    .onClick(() => {
      this.openSettings('root');
    })
  }

  @Builder
  avatar(uri: string, teamId: string, size: number) {
    Stack() {
      if (this.s.avatarPreset.length > 0 && this.presetOf(this.s.avatarPreset) !== undefined) {
        Column() {
          SymbolGlyph($r('sys.symbol.person_fill'))
            .fontSize(size * 0.5)
                .fontColor([this.p().onAccent])
        }
        .width(size)
        .height(size)
        .justifyContent(FlexAlign.Center)
        .linearGradient({
          angle: 145,
          colors: [[this.presetOf(this.s.avatarPreset)?.from ?? '#F06292', 0.0],
            [this.presetOf(this.s.avatarPreset)?.to ?? '#AD1457', 1.0]],
        })
      } else if (uri.length > 0) {
        Image(`file://${uri}`)
          .width(size)
          .height(size)
          .borderRadius(size / 2)
          .objectFit(ImageFit.Cover)
      } else {
        Column()
          .width(size)
          .height(size)
          .borderRadius(size / 2)
          .backgroundColor(this.p().accentSoft)
        Image($rawfile(this.s.logoPath(teamId)))
          .sourceSize({ width: 120, height: 120 })
          .width(size * 0.62)
          .height(size * 0.62)
          .objectFit(ImageFit.Contain)
      }
    }
    .width(size)
    .height(size)
    .borderRadius(size / 2)
    .border({ width: 2, color: withAlpha(this.p().onAccent, 0.5) })
    .clip(true)
  }

  @Builder
  profileCard() {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Column() {
          this.avatar(this.s.avatarUri, this.s.homeId, 62)
        }
        .onClick(() => {
          this.pendingAvatar = '';
          this.sheetMode = 'avatar';
          this.avatarOpen = true;
        })
        Column({ space: 3 }) {
          Text(this.s.displayNickname())
            .fontSize(19)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().ink)
            .maxLines(1)
          Text(`${compLabel(this.s.leagueOfHome())} · ${t('第', '#')}${this.s.rankOf(this.s.leagueOfHome(), this.s.homeId)} · ${this.s.displayName(this.s.homeId)}`)
            .fontSize(10)
            .fontColor(this.p().inkSoft)
            .maxLines(1)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .padding({ top: 4 })

      Row({ space: 8 }) {
        Text(t('换头像', 'Change avatar'))
          .fontSize(11)
          .fontColor(this.p().accent)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(12)
          .onClick(() => {
            this.pendingAvatar = '';
            this.avatarOpen = true;
          })
        Text(t('改昵称', 'Edit name'))
          .fontSize(11)
          .fontColor(this.p().accent)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(12)
          .onClick(() => {
            this.nickDraft = this.s.nickname;
            this.sheetMode = 'nick';
            this.avatarOpen = true;
          })
        Blank()
        Row({ space: 4 }) {
          Image($rawfile(this.s.logoPath(this.s.homeId)))
            .sourceSize({ width: 96, height: 96 })
            .width(22)
            .height(22)
            .objectFit(ImageFit.Contain)
          Text(t('主队', 'Club'))
            .fontSize(10)
            .fontColor(this.p().inkSoft)
        }
        .padding({ left: 8, right: 8, top: 4, bottom: 4 })
        .backgroundColor(withAlpha(this.p().card, 0.4))
        .borderRadius(12)
        .onClick(() => {
          this.s.teamPicker = true;
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(this.tk().cardRadius)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  sectionHead(title: string, action: string, onAction: () => void) {
    Row() {
      Text(title)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().ink)
      Blank()
      if (action.length > 0) {
        Text(action)
          .fontSize(11)
          .fontColor(this.p().accent)
          .onClick(onAction)
      }
    }
    .width('100%')
  }

  @Builder
  followSection() {
    Column({ space: 8 }) {
      this.sectionHead(t('我的关注 · 球队', 'Following · clubs'), t('管理', 'Manage'), () => {
        this.followOpen = !this.followOpen;
      })
      Scroll() {
        Row({ space: 8 }) {
          ForEach(this.s.followList(), (id: string) => {
            Column({ space: 4 }) {
              Image($rawfile(this.s.logoPath(id)))
                .sourceSize({ width: 96, height: 96 })
                .width(28)
                .height(28)
                .objectFit(ImageFit.Contain)
              Text(this.s.displayName(id))
                .fontSize(9)
                .fontColor(id === this.s.homeId ? this.p().accent : this.p().inkSoft)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .width(52)
                .textAlign(TextAlign.Center)
            }
            .height(64)
            .justifyContent(FlexAlign.Center)
            .padding({ left: 8, right: 8 })
            .borderRadius(14)
            .backgroundColor(id === this.s.homeId ? this.p().accentSoft : withAlpha(this.p().card, 0.35))
          }, (id: string) => `follow-${id}`)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .height(64)

      if (this.followOpen) {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.s.teams(), (team: McTeamRef) => {
            Column() {
              McChip({
                label: this.s.displayName(team.id ?? ''),
                active: this.s.followList().indexOf(team.id ?? '') >= 0,
                compactMode: true,
                onTap: () => {
                  if ((team.id ?? '') === this.s.homeId) {
                    this.toast(t('主队默认关注', 'Your club is always followed'));
                    return;
                  }
                  this.s.followToggle(team.id ?? '');
                },
              })
            }
            .margin({ right: 6, bottom: 6 })
          }, (team: McTeamRef) => `fchip-${team.id ?? ''}`)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(this.tk().cardRadius)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  exploreFollowSection() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text(t('探索关注', 'Explore follows'))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
          .layoutWeight(1)
        Text(t('查看', 'View'))
          .fontSize(11)
          .fontColor(this.p().accent)
      }
      .width('100%')
      Row({ space: 8 }) {
        this.exploreFollowCount(`${this.s.favPlayers.length}`, t('球员', 'Players'))
        this.exploreFollowCount(`${this.s.favCoaches.length}`, t('教练', 'Coaches'))
        this.exploreFollowCount(`${this.s.followList().length}`, t('俱乐部', 'Clubs'))
      }
      .width('100%')
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(this.tk().cardRadius)
    .border({ width: 1, color: this.s.edgeColor() })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.99 })
    .accessibilityGroup(true)
    .accessibilityText(t('探索关注', 'Explore follows'))
    .accessibilityLevel('yes')
    .onClick(() => {
      this.s.exploreTab = 'follow';
      this.s.module = 'explore';
    })
  }

  @Builder
  exploreFollowCount(value: string, label: string) {
    Column({ space: 2 }) {
      Text(value)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
      Text(label)
        .fontSize(11)
        .fontColor(this.p().muted)
    }
    .layoutWeight(1)
    .padding({ top: 8, bottom: 8 })
    .backgroundColor(this.s.surfaceSoft())
    .borderRadius(12)
  }

  @Builder
  favSection() {
    Column({ space: 8 }) {
      this.sectionHead(t('我的收藏', 'Saved'), '', () => {
      })
      Row({ space: 8 }) {
        McChip({
          label: t('比赛场次', 'Matches'),
          active: this.favTab === 'match',
          compactMode: true,
          onTap: () => {
            this.favTab = 'match';
          },
        })
        McChip({
          label: t('动态', 'News'),
          active: this.favTab === 'news',
          compactMode: true,
          onTap: () => {
            this.favTab = 'news';
          },
        })
      }
      .width('100%')

      if (this.favTab === 'match') {
        if (this.favMatches().length === 0) {
          Text(t('在赛程里左滑任意一场，或长按选择「收藏本场」', 'Swipe left on any fixture, or long-press to save it'))
            .fontSize(10)
            .fontColor(this.p().muted)
        } else {
          Column({ space: 4 }) {
            ForEach(this.favMatches(), (m: McMatch) => {
              Row({ space: 6 }) {
                Text(m.is_past ? t('已结束', 'FT') : (m.time_cst ?? ''))
                  .fontSize(10)
                  .fontColor(this.p().muted)
                  .width(52)
                Text(`${this.s.teamLabel(m.home ?? { id: '', name: '' })} ${m.home_score ?? ''}:${m.away_score ?? ''} ${this.s.teamLabel(m.away ?? { id: '', name: '' })}`)
                  .fontSize(11)
                  .fontColor(this.p().ink)
                  .layoutWeight(1)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text('×')
                  .fontSize(12)
                  .fontColor(this.p().muted)
                  .onClick(() => {
                    this.s.favMatchToggle(m.id ?? '');
                  })
              }
              .width('100%')
              .padding({ top: 6, bottom: 6 })
              .onClick(() => {
                this.s.pendingMatchId = m.id ?? '';
                this.s.module = 'fixtures';
              })
            }, (m: McMatch) => `fav-${m.id ?? ''}`)
          }
          .width('100%')
        }
      } else {
        if (this.favNews().length === 0) {
          Text(t('在动态页长按一条新闻即可收藏', 'Long-press a headline in News to save it'))
            .fontSize(10)
            .fontColor(this.p().muted)
        } else {
          Column({ space: 4 }) {
            ForEach(this.favNews(), (item: McNewsItem, index: number) => {
              Row({ space: 6 }) {
                Text(item.headline ?? '')
                  .fontSize(11)
                  .fontColor(this.p().ink)
                  .layoutWeight(1)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text('×')
                  .fontSize(12)
                  .fontColor(this.p().muted)
                  .onClick(() => {
                    this.s.favNewsToggle(`${item.id ?? index}`);
                  })
              }
              .width('100%')
              .padding({ top: 6, bottom: 6 })
              .onClick(() => {
                const ctx = this.s.context();
                const url = item.url ?? '';
                if (ctx !== undefined && url.length > 0) {
                  ctx.openLink(url).catch(() => {
                    this.toast(t('无法打开链接', 'Cannot open link'));
                  });
                }
              })
            }, (item: McNewsItem, index: number) => `fnews-${item.id ?? index}`)
          }
          .width('100%')
        }
      }
    }
    .width('100%')
    .padding(this.tk().cardPadding)
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(this.tk().cardRadius)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  menuRow(icon: string, title: string, desc: string, page: string) {
    Row({ space: 10 }) {
      Column() {
        if (icon === 'stream') {
          Text('📺')
            .fontSize(14)
        } else {
          SymbolGlyph(moduleIcon(icon, true))
            .fontSize(16)
            .fontColor([this.p().accent])
        }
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
      Text(desc)
        .fontSize(10)
        .fontColor(this.p().muted)
        .maxLines(1)
      Text('›')
        .fontSize(this.tk().sectionTitle)
        .fontColor(this.p().muted)
    }
    .width('100%')
    .padding({ top: 9, bottom: 9 })
    .onClick(() => {
      if (page === 'streams') {
        this.sheetMode = 'streams';
        this.avatarOpen = true;
      } else {
        this.openSettings(page);
      }
    })
  }

  @Builder
  menuSection() {
    Column({ space: 2 }) {
      this.menuRow('settings', t('设置中心', 'Settings'), t('外观 · 布局 · 通知 · 数据', 'Look · layout · alerts · data'), 'root')
      this.menuRow('stream', t('直播链接', 'Live stream links'),
        `${t('已保存', 'Saved')} ${this.s.streamCount()} ${t('条', '')} · ${t('粘贴或管理', 'paste / manage')}`, 'streams')
      this.menuRow('club', t('主队与背景', 'Club & wallpaper'), t('壁纸、主队、光晕', 'Wallpaper, club, glow'), 'wallpaper')
      this.menuRow('dock', t('布局与导航', 'Layout & navigation'), t('预设、首页卡片、快捷入口', 'Presets, home cards, shortcuts'), 'dock')
      this.menuRow('teamdata', t('数据与缓存', 'Data & cache'), t('缓存、导出、联网', 'Cache, export, live'), 'data')
      this.menuRow('news', t('通知与提醒', 'Notifications'), t('开赛、比分、免打扰', 'Kickoff, score, quiet'), 'notify')
      this.menuRow('backup', t('配置备份与恢复', 'Backup & restore'), t('导出或导入可移植设置', 'Export or import portable settings'), 'backup')
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 6, bottom: 6 })
    .backgroundColor(this.s.surface())
    .backgroundEffect(this.s.cardEffect())
    .backgroundBlurStyle(this.s.cardBlur())
    .borderRadius(this.tk().cardRadius)
    .border({ width: 1, color: this.s.edgeColor() })
  }

  @Builder
  nicknameSheet() {
    Column({ space: 12 }) {
      Text(t('修改昵称', 'Edit nickname'))
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
      TextInput({ text: this.nickDraft, placeholder: t('输入昵称', 'Your nickname') })
        .height(42)
        .fontSize(13)
        .maxLength(16)
        .backgroundColor(this.p().cardSoft)
        .onChange((value: string) => {
          this.nickDraft = value;
        })
      Row({ space: 10 }) {
        Button(t('取消', 'Cancel'))
          .layoutWeight(1)
          .height(40)
          .fontSize(13)
          .backgroundColor(this.p().cardSoft)
          .fontColor(this.p().ink)
          .onClick(() => {
            this.avatarOpen = false;
          })
        Button(t('保存', 'Save'))
          .layoutWeight(1)
          .height(40)
          .fontSize(13)
          .backgroundColor(this.p().accent)
          .fontColor(this.p().onAccent)
          .onClick(() => {
            this.saveNick();
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(20)
  }

  @Builder
  sheetBody() {
    if (this.sheetMode === 'nick') {
      this.nicknameSheet()
    } else if (this.sheetMode === 'streams') {
      StreamManagerPanel({
        onClose: () => {
          this.avatarOpen = false;
        },
      })
    } else {
      this.avatarSheet()
    }
  }

  @Builder
  avatarSheet() {
    Column({ space: 12 }) {
      Text(t('头像', 'Avatar'))
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)

      Column({ space: 6 }) {
        if (this.pendingAvatar.length > 0) {
          Image(`file://${this.pendingAvatar}`)
            .width(96)
            .height(96)
            .borderRadius(48)
            .objectFit(ImageFit.Cover)
            .border({ width: 2, color: withAlpha(this.p().onAccent, 0.6) })
          Text(t('圆形裁剪预览', 'Circular crop preview'))
            .fontSize(9)
            .fontColor(this.p().muted)
        } else {
          this.avatar(this.s.avatarUri, this.s.homeId, 96)
          Text(t('当前头像', 'Current avatar'))
            .fontSize(9)
            .fontColor(this.p().muted)
        }
      }
      .width('100%')

      if (this.pendingAvatar.length > 0) {
        Row({ space: 10 }) {
          Button(t('重选', 'Pick again'))
            .layoutWeight(1)
            .height(40)
            .fontSize(13)
            .backgroundColor(this.p().cardSoft)
            .fontColor(this.p().ink)
            .onClick(() => {
              this.pickAvatar();
            })
          Button(t('保存头像', 'Save avatar'))
            .layoutWeight(1)
            .height(40)
            .fontSize(13)
            .backgroundColor(this.p().accent)
            .fontColor(this.p().onAccent)
            .onClick(() => {
              this.commitAvatar();
            })
        }
        .width('100%')
      } else {
        Text(t('内置头像', 'Built-in'))
          .fontSize(11)
          .fontColor(this.p().inkSoft)
          .width('100%')
        Row({ space: 8 }) {
          ForEach(AVATAR_PRESETS, (preset: McAvatarPreset) => {
            Column() {
              SymbolGlyph($r('sys.symbol.person_fill'))
                .fontSize(20)
            .fontColor([this.p().onAccent])
            }
            .width(44)
            .height(44)
            .justifyContent(FlexAlign.Center)
            .borderRadius(22)
            .linearGradient({
              angle: 145,
              colors: [[preset.from, 0.0], [preset.to, 1.0]],
            })
            .border({
              width: this.s.avatarPreset === preset.key ? 2 : 0,
              color: withAlpha(this.p().onAccent, 0.9),
            })
            .onClick(() => {
              this.s.avatarPreset = preset.key;
              this.s.avatarUri = '';
              this.s.saveSettings();
              this.avatarOpen = false;
            })
          }, (preset: McAvatarPreset) => preset.key)
          Column() {
            Image($rawfile(this.s.logoPath(this.s.homeId)))
              .sourceSize({ width: 96, height: 96 })
              .width(28)
              .height(28)
              .objectFit(ImageFit.Contain)
          }
          .width(44)
          .height(44)
          .justifyContent(FlexAlign.Center)
          .borderRadius(22)
          .backgroundColor(this.p().accentSoft)
          .border({
            width: this.s.avatarUri.length === 0 && this.s.avatarPreset.length === 0 ? 2 : 0,
            color: withAlpha(this.p().onAccent, 0.9),
          })
          .onClick(() => {
            this.s.avatarPreset = '';
            this.s.avatarUri = '';
            this.s.saveSettings();
            this.avatarOpen = false;
          })
        }
        .width('100%')

        Row({ space: 10 }) {
          Button(t('从相册选择（圆形裁剪）', 'Pick from gallery (circular crop)'))
            .layoutWeight(1)
            .height(40)
            .fontSize(12)
            .backgroundColor(this.p().cardSoft)
            .fontColor(this.p().ink)
            .onClick(() => {
              this.pickAvatar();
            })
          Button(t('关闭', 'Close'))
            .height(40)
            .fontSize(12)
            .backgroundColor(this.p().accent)
            .fontColor(this.p().onAccent)
            .onClick(() => {
              this.avatarOpen = false;
            })
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(20)
  }

  build() {
    Navigation(this.s.navStack) {
      ForEach([this.s.lang], (lang: string) => {
        this.navBarBody()
      }, (lang: string) => lang)
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .hideToolBar(true)
    .navDestination(this.settingsDest)
    .width('100%')
    .height('100%')
    .bindSheet($$this.avatarOpen, this.sheetBody(), {
      height: SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.setSheetBg(),
    })
  }

  @Builder
  navBarBody() {
    Stack({ alignContent: Alignment.TopStart }) {
        Scroll() {
          Column({ space: 10 }) {
            Row() {
              Text(t('我的', 'Me'))
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.p().ink)
              Blank()
              Row().width(42).height(42)
            }
            .width('100%')
            .padding({ top: 2 })

            this.profileCard()
            this.followSection()
            if (this.s.favPlayers.length > 0 || this.s.favCoaches.length > 0) {
              this.exploreFollowSection()
            }
            this.favSection()
            this.menuSection()

            Text(t('数据为编译期快照，联网可更新', 'Bundled snapshot, refreshable online'))
              .fontSize(9)
              .fontColor(this.p().muted)
              .width('100%')
              .textAlign(TextAlign.Center)
              .padding({ top: 6 })

            Blank().height(16)
          }
          .width('100%')
          .constraintSize({ maxWidth: 760 })
          .padding({ left: 16, right: 16, top: 8 + this.s.contentTop, bottom: 12 + this.s.contentBottom })
        }
        .scrollBar(scrollBarState(this.s.layout))
        .onDidScroll((xOffset: number, yOffset: number, state: ScrollState) => {
          if (Math.abs(xOffset) + Math.abs(yOffset) > 0.3) {
            this.s.noteScrollStart();
          }
        })
        .onScrollStop(() => {
          this.s.noteScrollStop();
        })
        .width('100%')
        .height('100%')

        Row() {
          Blank()
          this.gear()
        }
        .width('100%')
        .padding({ right: 16, top: this.s.contentTop + 6 })
        .hitTestBehavior(HitTestMode.Transparent)
    }
    .width('100%')
    .height('100%')
    .opacity(this.s.overlayDepth > 0 ? 0 : 1)
    .animation({ duration: 140, curve: Curve.FastOutLinearIn })
  }

  aboutToDisappear(): void {
    if (this.s.navStack.size() === 0 && this.s.overlayDepth !== 0) {
      this.s.overlayDepth = 0;
    }
  }

  private setSheetBg(): ResourceColor {
    return this.p().card;
  }
}
