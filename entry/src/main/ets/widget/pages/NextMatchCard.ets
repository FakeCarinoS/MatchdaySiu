let cardStorage = new LocalStorage();

@Entry(cardStorage)
@Component
struct NextMatchCard {
  @LocalStorageProp('home') home: string = 'MatchdaySiu';
  @LocalStorageProp('away') away: string = '';
  @LocalStorageProp('score') score: string = 'VS';
  @LocalStorageProp('meta') meta: string = '';
  @LocalStorageProp('matchId') matchId: string = '';

  build() {
    Column({ space: 6 }) {
      Row() {
        Text($r('app.string.next_match_card_title'))
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0A59F7')
        Blank()
        Text(this.score)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor('#182431')
      }
      .width('100%')

      Row({ space: 6 }) {
        Text(this.home)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#182431')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Text('VS')
          .fontSize(11)
          .fontColor('#8A9199')
        Text(this.away.length > 0 ? this.away : '—')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#182431')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }
      .width('100%')

      if (this.meta.length > 0) {
        Text(this.meta)
          .fontSize(10)
          .fontColor('#4E5969')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      } else {
        Text($r('app.string.next_match_card_empty'))
          .fontSize(10)
          .fontColor('#4E5969')
          .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .padding(14)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#FFFFFF')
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
