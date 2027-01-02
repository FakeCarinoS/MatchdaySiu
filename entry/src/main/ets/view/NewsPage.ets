import { webview } from '@kit.ArkWeb';
import { McNewsItem } from '../model/Types';
import { AppStore, store } from '../model/Store';
import { t } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { McVisualTokens, visualTokens } from '../common/VisualTokens';
import { isExpanded, scrollBarState } from '../common/Responsive';
import { McChip } from '../common/McChip';
import { ClubHero } from '../view/ClubHero';
import { FirstHint } from '../common/FirstHint';

@ComponentV2
export struct NewsPage {
  @Local s: AppStore = store();
  @Local filter: string = 'all';
  @Local readerUrl: string = '';
  @Local readerTitle: string = '';
  @Local readerLoading: boolean = true;
  private webCtrl: webview.WebviewController = new webview.WebviewController();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private expanded(): boolean {
    return isExpanded(this.s.layout);
  }

  private listKey: string = '';
  private listCache: McNewsItem[] = [];

  private list(): McNewsItem[] {
    const key = `${this.filter}|${this.s.newsItems.length}|${this.s.liveAt}|${this.s.homeId}`;
    if (key === this.listKey) {
      return this.listCache;
    }
    const all = this.s.newsItems;
    const out: McNewsItem[] = [];
    for (let i = 0; i < all.length; i++) {
      if (this.filter === 'all' || (all[i].type ?? '') === this.filter) {
        out.push(all[i]);
      }
    }
    this.listKey = key;
    this.listCache = out;
    return out;
  }

  private day(value: string): string {
    return value.length >= 10 ? value.substring(5, 10) : value;
  }

  private open(item: McNewsItem): void {
    this.s.markRead(`${item.id ?? 0}`);
    const url = item.url ?? '';
    if (url.length === 0) {
      return;
    }
    this.readerUrl = url;
    this.readerTitle = item.headline ?? '';
    this.readerLoading = true;
    this.s.newsReaderOpen = true;
  }

  private openExternal(url: string): void {
    if (url.length === 0) {
      return;
    }
    const ctx = this.s.context();
    if (ctx !== undefined) {
      ctx.openLink(url).catch(() => {
        this.getUIContext().getPromptAction().showToast({ message: t('无法打开链接', 'Cannot open link') });
      });
    }
  }

  private closeReader(): void {
    this.s.newsReaderOpen = false;
    this.readerTitle = '';
    this.readerLoading = true;
  }

  private applyReaderStyle(): void {
    const scale = Math.min(1.3, Math.max(0.9, this.s.fontScale));
    const js = `(function(){var old=document.getElementById('mc-reader-style');if(old){old.remove();}`
      + `var s=document.createElement('style');s.id='mc-reader-style';`
      + `s.innerHTML='header,nav,aside,footer,[role="navigation"],[class*="cookie"],[class*="Cookie"],[class*="newsletter"]{display:none!important;}`
      + `body{font-size:calc(16px * ${scale})!important;line-height:1.7!important;padding:12px!important;background:#f7faf2!important;color:#1b2a20!important;}`
      + `img,video{max-width:100%!important;height:auto!important;}a{color:#1f6f4a!important;}';`
      + `document.head.appendChild(s);})();`;
    this.webCtrl.runJavaScript(js).catch(() => {
    });
  }

  @Builder
  readerView() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text('‹')
          .fontSize(24)
          .fontColor(this.p().ink)
          .width(34)
          .height(34)
          .textAlign(TextAlign.Center)
          .backgroundColor(withAlpha(this.p().card, 0.6))
          .borderRadius(17)
          .onClick(() => {
            this.closeReader();
          })
        Column({ space: 2 }) {
          Text(this.readerTitle.length > 0 ? this.readerTitle : t('阅读原文', 'Read article'))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().ink)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(t('浏览器', 'Browser'))
          .fontSize(10)
          .fontColor(this.p().accent)
          .padding({ left: 8, right: 8, top: 5, bottom: 5 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(10)
          .onClick(() => {
            this.openExternal(this.readerUrl);
          })
      }
      .width('100%')

      Stack({ alignContent: Alignment.Center }) {
        Web({ src: this.readerUrl, controller: this.webCtrl })
          .width('100%')
          .height('100%')
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .onPageBegin(() => {
            this.readerLoading = true;
          })
          .onPageEnd(() => {
            this.readerLoading = false;
            this.applyReaderStyle();
          })
        if (this.readerLoading) {
          LoadingProgress()
            .width(36)
            .height(36)
            .color(this.p().accent)
        }
      }
      .layoutWeight(1)
      .width('100%')
      .borderRadius(14)
      .clip(true)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 10 + this.s.contentTop, bottom: 10 })
  }

  private favTapAt: number = 0;

  private favId(item: McNewsItem): string {
    return `${item.id ?? 0}`;
  }

  private isFav(item: McNewsItem): boolean {
    return this.s.favNewsIds().indexOf(this.favId(item)) >= 0;
  }

  @Builder
  newsMenu(item: McNewsItem) {
    Menu() {
      MenuItem({ content: this.isFav(item) ? t('取消收藏', 'Remove from saved') : t('收藏动态', 'Save this story') })
        .onClick(() => {
          this.s.favNewsToggle(this.favId(item));
        })
      MenuItem({ content: t('用浏览器打开', 'Open in browser') })
        .onClick(() => {
          this.openExternal(item.url ?? '');
        })
    }
  }

  @Builder
  newsRow(item: McNewsItem) {
    Row({ space: 8 }) {
      Column() {
        if (!this.s.isRead(`${item.id ?? 0}`)) {
          Rect().width(6).height(6).radius(3).fill(this.p().accent)
        }
      }
      .width(8)
      .height(18)
      .justifyContent(FlexAlign.Start)

      Column({ space: 3 }) {
        Row({ space: 6 }) {
          Text((item.type ?? 'Story').toUpperCase())
            .fontSize(10)
            .fontColor(this.p().accent)
            .padding({ left: 5, right: 5, top: 1, bottom: 1 })
            .backgroundColor(this.p().accentSoft)
            .borderRadius(4)
          Text(item.label ?? '')
            .fontSize(10)
            .fontColor(this.p().muted)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.day(item.published ?? ''))
            .fontSize(10)
            .fontColor(this.p().muted)
          if (this.isFav(item)) {
            SymbolGlyph($r('sys.symbol.star_fill'))
              .fontSize(10)
              .fontColor([this.p().warning])
          }
        }
        .width('100%')

        Text(item.headline ?? '')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.s.isRead(`${item.id ?? 0}`) ? this.p().muted : this.p().ink)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        if ((item.description ?? '').length > 0) {
          Text(item.description ?? '')
            .fontSize(10)
            .fontColor(this.p().muted)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(this.isFav(item) ? '★' : '☆')
        .width(32)
        .height(36)
        .fontSize(this.tk().sectionTitle)
        .fontColor(this.isFav(item) ? this.p().warning : this.p().muted)
        .textAlign(TextAlign.Center)
        .accessibilityGroup(true)
        .accessibilityText(this.isFav(item) ? t('取消收藏', 'Remove from saved') : t('收藏动态', 'Save story'))
        .accessibilityLevel('yes')
        .onClick(() => {
          this.favTapAt = Date.now();
          this.s.favNewsToggle(this.favId(item));
        })
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 8, bottom: 8 })
    .backgroundColor(this.s.surface())
    .borderRadius(10)
    .border({ width: 1, color: this.p().line })
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .hoverEffect(HoverEffect.Auto)
    .bindContextMenu(this.newsMenu(item), ResponseType.LongPress)
    .onClick(() => {
      if (Date.now() - this.favTapAt < 300) {
        return;
      }
      this.open(item);
    })
  }

  build() {
    if (this.s.newsReaderOpen) {
      this.readerView()
    } else {
    Column({ space: 8 }) {
      ClubHero()
      Column({ space: 8 }) {
        Row({ space: 8 }) {
          Column({ space: 2 }) {
            Text(t('主队动态', 'Team news'))
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.p().ink)
            Text(`${this.s.displayName(this.s.homeId)} · ${this.list().length} ${t('条', 'articles')}`)
              .fontSize(10)
              .fontColor(this.p().muted)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(this.s.text('news_source_note', '新闻内容为 ESPN 原文，界面文案随应用语言',
              'News content is ESPN original text; UI labels follow the app language'))
              .fontSize(9)
              .fontColor(this.p().muted)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          if (this.s.unreadCount() > 0) {
            Text(`${this.s.unreadCount()} ${t('未读', 'unread')}`)
              .fontSize(9)
              .fontColor(this.p().onAccent)
              .padding({ left: 8, right: 8, top: 2, bottom: 2 })
              .backgroundColor(this.p().accent)
              .borderRadius(10)
          }
        }
        .width('100%')

        Row({ space: 6 }) {
          McChip({
            label: t('全部', 'All'),
            active: this.filter === 'all',
            compactMode: true,
            onTap: () => {
              this.filter = 'all';
            },
          })
          McChip({
            label: t('报道', 'Story'),
            active: this.filter === 'Story',
            compactMode: true,
            onTap: () => {
              this.filter = 'Story';
            },
          })
          McChip({
            label: t('视频', 'Media'),
            active: this.filter === 'Media',
            compactMode: true,
            onTap: () => {
              this.filter = 'Media';
            },
          })
          McChip({
            label: t('复盘', 'Recap'),
            active: this.filter === 'Recap',
            compactMode: true,
            onTap: () => {
              this.filter = 'Recap';
            },
          })
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 14, bottom: 14 })
      .backgroundColor(this.s.surface())
      .backgroundEffect(this.s.cardEffect())
      .backgroundBlurStyle(this.s.cardBlur())
      .borderRadius(16)
      .border({ width: 1, color: this.s.edgeColor() })

      FirstHint({ hintId: 'news', text: t('提示：点右侧 ☆ 可收藏，长按新闻可用浏览器打开', 'Tip: tap ☆ to save; long-press a story to open it in the browser') })

      if (this.list().length === 0) {
        Column({ space: 6 }) {
          Text(t('暂无新闻', 'No news yet'))
            .fontSize(13)
            .fontColor(this.p().inkSoft)
          Text(t('可在设置中开启联网更新，或切换有新闻的主队。', 'Enable live updates in settings or switch to a covered club.'))
            .fontSize(10)
            .fontColor(this.p().muted)
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .padding(28)
        .backgroundColor(this.s.surface())
        .backgroundEffect(this.s.cardEffect())
        .backgroundBlurStyle(this.s.cardBlur())
        .borderRadius(14)
        .border({ width: 1, color: this.s.edgeColor() })
      } else {
        List({ space: 6 }) {
          ForEach(this.list(), (item: McNewsItem) => {
            ListItem() {
              this.newsRow(item)
            }
          }, (item: McNewsItem) => `${item.id ?? 0}`)
          ListItem() {
            Column()
              .width('100%')
              .height(this.s.contentBottom + 16)
          }
        }
        .lanes(this.expanded() ? 2 : 1, 8)
        .cachedCount(6)
        .layoutWeight(1)
        .scrollBar(scrollBarState(this.s.layout))
        .onDidScroll((scrollOffset: number, state: ScrollState) => {
          if (Math.abs(scrollOffset) > 0.3) {
            this.s.noteScrollStart();
          }
        })
        .onScrollStop(() => {
          this.s.noteScrollStop();
        })
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 10 + this.s.contentTop })
    }
  }
}
