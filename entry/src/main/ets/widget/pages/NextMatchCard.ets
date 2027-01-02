let cardStorage = new LocalStorage();

@Entry(cardStorage)
@Component
struct NextMatchCard {
  @LocalStorageProp('home') home: string = 'MatchdaySiu';
  @LocalStorageProp('away') away: string = '';
  @LocalStorageProp('score') score: string = 'VS';
  @LocalStorageProp('meta') meta: string = '';
  @LocalStorageProp('matchId') matchId: string = '';
  @LocalStorageProp('bg') cardBg: string = '#F1F3F5';
  @LocalStorageProp('card') cardSurface: string = '#FFFFFF';
  @LocalStorageProp('ink') cardInk: string = '#182431';
  @LocalStorageProp('inkSoft') cardInkSoft: string = '#4E5969';
  @LocalStorageProp('muted') cardMuted: string = '#8A9199';
  @LocalStorageProp('line') cardLine: string = '#E6E8EB';
  @LocalStorageProp('accent') cardAccent: string = '#0A59F7';
  @LocalStorageProp('accentSoft') cardAccentSoft: string = '#E8F0FE';
  @LocalStorageProp('onAccent') cardOnAccent: string = '#FFFFFF';

  build() {
    Column({ space: 6 }) {
      Row() {
        Text($r('app.string.next_match_card_title'))
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.cardAccent)
        Blank()
        Text(this.score)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.cardInk)
      }
      .width('100%')

      Row({ space: 6 }) {
        Text(this.home)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.cardInk)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Text('VS')
          .fontSize(11)
          .fontColor(this.cardMuted)
        Text(this.away.length > 0 ? this.away : '—')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.cardInk)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }
      .width('100%')

      if (this.meta.length > 0) {
        Text(this.meta)
          .fontSize(10)
          .fontColor(this.cardInkSoft)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      } else {
        Text($r('app.string.next_match_card_empty'))
          .fontSize(10)
          .fontColor(this.cardInkSoft)
          .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .padding(14)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.cardSurface)
    .border({ width: 1, color: this.cardLine })
    .borderRadius(18)
    .onClick(() => {
      postCardAction(this, {
        action: 'router',
        abilityName: 'EntryAbility',
        params: {
          targetPage: 'fixtures',
          matchId: this.matchId,
        },
      });
    })
  }
}
