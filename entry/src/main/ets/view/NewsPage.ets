import { McNewsItem } from '../model/Types';
import { AppStore, store } from '../model/Store';
import { t } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { isExpanded, scrollBarState } from '../common/Responsive';
import { McChip } from '../common/McChip';
import { ClubHero } from '../view/ClubHero';

@ComponentV2
export struct NewsPage {
  @Local s: AppStore = store();
  @Local filter: string = 'all';

  private p(): McPalette {
    return this.s.themePalette();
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
    const ctx = this.s.context();
    if (ctx !== undefined) {
      ctx.openLink(url).catch(() => {
        this.getUIContext().getPromptAction().showToast({ message: t('无法打开链接', 'Cannot open link') });
      });
    }
  }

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
      MenuItem({ content: t('打开原文', 'Open article') })
        .onClick(() => {
          this.open(item);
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
              .fontColor(['#E0B23C'])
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
      this.open(item);
    })
  }

  build() {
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
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          if (this.s.unreadCount() > 0) {
            Text(`${this.s.unreadCount()} ${t('未读', 'unread')}`)
              .fontSize(9)
              .fontColor(Color.White)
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
              .height(this.s.contentBottom - 48)
          }
        }
        .lanes(this.expanded() ? 2 : 1, 8)
        .cachedCount(6)
        .layoutWeight(1)
        .scrollBar(scrollBarState(this.s.layout)).onTouch((event: TouchEvent) => { if (event.type === TouchType.Move) { this.s.noteScrollStart(); } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) { this.s.noteScrollStop(); } })
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 10 + this.s.contentTop, bottom: 10 })
  }
}
