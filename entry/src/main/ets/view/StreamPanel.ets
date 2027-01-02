import { webview } from '@kit.ArkWeb';
import { McMatch, McStreamLink } from '../model/Types';
import { AppStore, store } from '../model/Store';
import { compLabel, t, teamName } from '../common/I18n';
import { McPalette, withAlpha } from '../common/Theme';
import { hostOf, normalizeStreamUrl, streamTitleOf, extractHttpUrl, MOBILE_CHROME_UA } from '../service/Stream';

@ComponentV2
export struct StreamPlayerOverlay {
  @Local s: AppStore = store();
  @Local loading: boolean = true;
  @Local videoFull: boolean = false;
  private webCtrl: webview.WebviewController = new webview.WebviewController();
  private attached: boolean = false;

  private target(): string {
    return normalizeStreamUrl(this.s.playingStreamUrl);
  }

  private title(): string {
    return this.s.playingStreamTitle.length > 0 ? this.s.playingStreamTitle : t('直播', 'Live stream');
  }

  private openExternal(): void {
    const ctx = this.s.context();
    if (ctx === undefined) {
      return;
    }
    ctx.openLink(this.s.playingStreamUrl).catch(() => {
      this.getUIContext().getPromptAction().showToast({ message: t('无法打开链接', 'Cannot open link') });
    });
  }

  private loadCurrent(): void {
    if (!this.attached) {
      return;
    }
    const url = this.target();
    if (url.length === 0) {
      return;
    }
    try {
      this.webCtrl.loadUrl(url);
    } catch (error) {
      this.loading = false;
    }
  }

  @Monitor('s.playingStreamUrl')
  onStreamChanged(): void {
    if (this.s.playingStreamUrl.length > 0) {
      this.loading = true;
      this.videoFull = false;
      this.loadCurrent();
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Web({ src: '', controller: this.webCtrl })
        .width('100%')
        .height('100%')
        .backgroundColor('#000000')
        .javaScriptAccess(true)
        .domStorageAccess(true)
        .mixedMode(MixedMode.All)
        .zoomAccess(false)
        .onControllerAttached(() => {
          try {
            this.webCtrl.setCustomUserAgent(MOBILE_CHROME_UA);
          } catch (error) {
          }
          this.attached = true;
          this.loadCurrent();
        })
        .onPageBegin(() => {
          this.loading = true;
        })
        .onPageEnd(() => {
          this.loading = false;
        })
        .onErrorReceive(() => {
          this.loading = false;
        })
        .onFullScreenEnter(() => {
          this.videoFull = true;
        })
        .onFullScreenExit(() => {
          this.videoFull = false;
        })

      if (this.loading) {
        Column() {
          LoadingProgress()
            .width(38)
            .height(38)
            .color(Color.White)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .hitTestBehavior(HitTestMode.None)
      }

      if (!this.videoFull) {
        Row({ space: 8 }) {
          Text('‹')
            .fontSize(26)
            .fontColor(Color.White)
            .width(34)
            .height(34)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.s.stopStream();
            })
          Column({ space: 1 }) {
            Text(this.title())
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(Color.White)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(hostOf(this.s.playingStreamUrl))
              .fontSize(9)
              .fontColor('#B8C2CC')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          Text(t('浏览器', 'Browser'))
            .fontSize(10)
            .fontColor(Color.White)
            .padding({ left: 9, right: 9, top: 5, bottom: 5 })
            .backgroundColor(withAlpha('#FFFFFF', 0.18))
            .borderRadius(10)
            .onClick(() => {
              this.openExternal();
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: this.s.contentTop + 4, bottom: 6 })
        .backgroundColor(withAlpha('#000000', 0.62))
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}

@ComponentV2
export struct StreamImportSheet {
  @Local s: AppStore = store();
  @Local query: string = '';

  private p(): McPalette {
    return this.s.themePalette();
  }

  private distance(m: McMatch, now: number): number {
    const parsed = Date.parse(m.start_utc ?? '');
    const time = Number.isNaN(parsed) ? now : parsed;
    return Math.abs(time - now);
  }

  private candidates(): McMatch[] {
    const now = Date.now();
    const list = this.s.homeMatches.slice();
    list.sort((a: McMatch, b: McMatch): number => {
      return this.distance(a, now) - this.distance(b, now);
    });
    return list;
  }

  private filtered(): McMatch[] {
    const all = this.candidates();
    const q = this.query.trim().toLowerCase();
    if (q.length === 0) {
      return all;
    }
    const out: McMatch[] = [];
    for (let i = 0; i < all.length; i++) {
      const m = all[i];
      const home = teamName(m.home).toLowerCase();
      const away = teamName(m.away).toLowerCase();
      const date = m.date_cst ?? '';
      const comp = compLabel(m.competition ?? '').toLowerCase();
      if (home.indexOf(q) >= 0 || away.indexOf(q) >= 0 || date.indexOf(q) >= 0 || comp.indexOf(q) >= 0) {
        out.push(m);
      }
    }
    return out;
  }

  private listHeight(): number {
    const n = this.filtered().length;
    return Math.min(380, Math.max(66, n * 68));
  }

  private dismiss(): void {
    this.s.clearPendingStream();
  }

  private importFor(m: McMatch): void {
    const url = this.s.pendingStreamUrl;
    const title = this.s.pendingStreamTitle.length > 0 ? this.s.pendingStreamTitle : streamTitleOf(url);
    const mid = m.id ?? '';
    if (mid.length === 0 || url.length === 0) {
      return;
    }
    this.s.setStream(mid, url, title);
    this.s.clearPendingStream();
    this.s.module = 'fixtures';
    this.s.playStream(url, title);
  }

  @Builder
  candidateRow(m: McMatch) {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text(`${teamName(m.home)} vs ${teamName(m.away)}`)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(`${m.date_cst ?? ''} ${m.time_cst ?? ''} · ${compLabel(m.competition ?? '')}`)
          .fontSize(10)
          .fontColor(this.p().muted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(this.hasStream(m) ? t('替换并观看', 'Replace & watch') : t('导入并观看', 'Import & watch'))
        .fontSize(10)
        .fontColor(this.p().accent)
        .padding({ left: 8, right: 8, top: 5, bottom: 5 })
        .backgroundColor(this.p().accentSoft)
        .borderRadius(9)
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 9, bottom: 9 })
    .backgroundColor(this.s.surface())
    .borderRadius(12)
    .border({ width: 1, color: this.s.edgeColor() })
    .onClick(() => {
      this.importFor(m);
    })
  }

  private hasStream(m: McMatch): boolean {
    return this.s.streamOf(m.id ?? '') !== undefined;
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(this.p().scrim)
        .onClick(() => {
          this.dismiss();
        })

      Column({ space: 8 }) {
        Row({ space: 8 }) {
          Text(t('导入直播链接', 'Import stream link'))
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.p().ink)
            .layoutWeight(1)
          Text(t('取消', 'Cancel'))
            .fontSize(12)
            .fontColor(this.p().muted)
            .padding({ left: 8, right: 8, top: 5, bottom: 5 })
            .onClick(() => {
              this.dismiss();
            })
        }
        .width('100%')

        Column({ space: 2 }) {
          Text(hostOf(this.s.pendingStreamUrl).length > 0 ? hostOf(this.s.pendingStreamUrl) : this.s.pendingStreamUrl)
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.p().ink)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.s.pendingStreamUrl)
            .fontSize(10)
            .fontColor(this.p().muted)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding(10)
        .backgroundColor(this.s.surfaceSoft())
        .borderRadius(12)

        Text(t('选择要关联的比赛，点选后保存并在应用内打开直播。之后也可在比赛详情里观看或更换链接。',
          'Pick the match this stream is for. It is saved and opened in the in-app player; you can replay or change it from the match details later.'))
          .fontSize(10)
          .fontColor(this.p().muted)
          .width('100%')

        TextInput({ text: this.query, placeholder: t('搜索主队 / 对手 / 日期', 'Search team or date') })
          .height(40)
          .fontSize(12)
          .backgroundColor(this.p().cardSoft)
          .onChange((value: string) => {
            this.query = value;
          })

        if (this.filtered().length === 0) {
          Text(this.candidates().length === 0
            ? t('暂无可选比赛，请稍后再试', 'No matches available, try again shortly')
            : t('没有匹配的比赛', 'No matching matches'))
            .fontSize(12)
            .fontColor(this.p().muted)
            .padding({ top: 14, bottom: 14 })
        } else {
          List({ space: 6 }) {
            ForEach(this.filtered(), (m: McMatch) => {
              ListItem() {
                this.candidateRow(m)
              }
            }, (m: McMatch) => m.id ?? `${m.date_cst ?? ''}-${m.time_cst ?? ''}`)
          }
          .width('100%')
          .height(this.listHeight())
          .scrollBar(BarState.Off)
        }

        if (this.s.pendingStreamTitle.length > 0) {
          Text(`${t('分享标题', 'Shared title')}: ${this.s.pendingStreamTitle}`)
            .fontSize(9)
            .fontColor(this.p().muted)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
        }
      }
      .width('100%')
      .constraintSize({ maxHeight: '86%' })
      .padding({ left: 18, right: 18, top: 14, bottom: this.s.contentBottom + 12 })
      .backgroundColor(this.p().bg)
      .borderRadius({ topLeft: 22, topRight: 22 })
    }
    .width('100%')
    .height('100%')
  }
}

export interface McStreamRow {
  matchId: string;
  link: McStreamLink;
}

@ComponentV2
export struct StreamManagerPanel {
  @Param onClose: () => void = () => {
  };
  @Local s: AppStore = store();
  @Local urlText: string = '';
  @Local error: string = '';

  private p(): McPalette {
    return this.s.themePalette();
  }

  private entries(): McStreamRow[] {
    const out: McStreamRow[] = [];
    const keys = Object.keys(this.s.streamLinks);
    for (let i = 0; i < keys.length; i++) {
      out.push({ matchId: keys[i], link: this.s.streamLinks[keys[i]] });
    }
    out.sort((a: McStreamRow, b: McStreamRow): number => b.link.addedAt - a.link.addedAt);
    return out;
  }

  private listHeight(): number {
    const n = this.entries().length;
    return Math.min(340, Math.max(72, n * 68));
  }

  private importFromInput(): void {
    const clean = extractHttpUrl(this.urlText.trim());
    if (clean.length === 0) {
      this.error = t('请输入 http(s) 开头的直播链接', 'Enter a live-stream link starting with http(s)');
      return;
    }
    this.s.pendingStreamUrl = clean;
    this.s.pendingStreamTitle = streamTitleOf(clean);
    this.urlText = '';
    this.error = '';
    this.onClose();
  }

  @Builder
  entryRow(row: McStreamRow) {
    Row({ space: 6 }) {
      Column({ space: 2 }) {
        Text(this.entryTitle(row))
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.entrySubtitle(row))
          .fontSize(10)
          .fontColor(this.p().muted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(t('播放', 'Play'))
        .fontSize(10)
        .fontColor(this.p().accent)
        .padding({ left: 8, right: 8, top: 5, bottom: 5 })
        .backgroundColor(this.p().accentSoft)
        .borderRadius(9)
        .onClick(() => {
          this.onClose();
          this.s.playStream(row.link.url, row.link.title);
        })
      Text(t('删除', 'Delete'))
        .fontSize(10)
        .fontColor(this.p().danger)
        .padding({ left: 6, right: 6, top: 5, bottom: 5 })
        .onClick(() => {
          this.s.removeStream(row.matchId);
        })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 9, bottom: 9 })
    .backgroundColor(this.s.surface())
    .borderRadius(12)
    .border({ width: 1, color: this.s.edgeColor() })
    .onClick(() => {
      this.onClose();
      this.s.playStream(row.link.url, row.link.title);
    })
  }

  private entryTitle(row: McStreamRow): string {
    const m = this.s.matchById(row.matchId);
    if (m === undefined) {
      return row.matchId;
    }
    return `${teamName(m.home)} vs ${teamName(m.away)}`;
  }

  private entrySubtitle(row: McStreamRow): string {
    const m = this.s.matchById(row.matchId);
    const parts: string[] = [];
    if (m !== undefined) {
      if ((m.date_cst ?? '').length > 0) {
        parts.push(m.date_cst ?? '');
      }
      if ((m.time_cst ?? '').length > 0) {
        parts.push(m.time_cst ?? '');
      }
    }
    parts.push(hostOf(row.link.url).length > 0 ? hostOf(row.link.url) : row.link.url);
    return parts.join(' · ');
  }

  build() {
    Column({ space: 8 }) {
      Text(t('直播链接', 'Live stream links'))
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
        .width('100%')
      Text(t('在浏览器里分享直播页链接到 MatchdaySiu，或在这里粘贴链接后选择比赛。',
        'Share a live page from your browser to MatchdaySiu, or paste a link here and pick the match.'))
        .fontSize(10)
        .fontColor(this.p().muted)
        .width('100%')
      TextInput({ text: this.urlText, placeholder: t('粘贴直播链接（http/https）', 'Paste a stream link (http/https)') })
        .height(44)
        .fontSize(12)
        .maxLength(2000)
        .backgroundColor(this.p().cardSoft)
        .onChange((value: string) => {
          this.urlText = value;
          this.error = '';
        })
      if (this.error.length > 0) {
        Text(this.error)
          .fontSize(10)
          .fontColor(this.p().danger)
          .width('100%')
      }
      Row() {
        Blank()
        Text(t('选择比赛并导入…', 'Pick a match and import…'))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().accent)
          .padding({ left: 12, right: 12, top: 7, bottom: 7 })
          .backgroundColor(this.p().accentSoft)
          .borderRadius(12)
          .onClick(() => {
            this.importFromInput();
          })
      }
      .width('100%')

      Text(`${t('已保存', 'Saved')} ${this.s.streamCount()} ${t('条', '')}`)
        .fontSize(11)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.p().inkSoft)
        .width('100%')
        .padding({ top: 4 })

      if (this.entries().length === 0) {
        Text(t('还没有直播链接。可以点击某场比赛的详情面板，在「导入直播链接」里添加。',
          'No stream links yet. Open any match detail and use Import live stream link.'))
          .fontSize(11)
          .fontColor(this.p().muted)
          .width('100%')
          .padding({ top: 8, bottom: 8 })
      } else {
        List({ space: 6 }) {
          ForEach(this.entries(), (row: McStreamRow) => {
            ListItem() {
              this.entryRow(row)
            }
          }, (row: McStreamRow) => row.matchId)
        }
        .width('100%')
        .height(this.listHeight())
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 10, bottom: 18 })
  }
}
