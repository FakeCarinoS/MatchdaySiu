import { McPlayer } from '../model/Types';
import { AppStore, store } from '../model/Store';
import { t } from '../common/I18n';
import { McPalette } from '../common/Theme';

@ComponentV2
export struct PlayerRenamePanel {
  @Param player: McPlayer = {};
  @Event onClose: () => void = () => {
  };
  @Local s: AppStore = store();
  @Local nameDraft: string = '';

  aboutToAppear(): void {
    this.nameDraft = this.s.playerName(this.player.id ?? '', this.player.name ?? '');
  }

  private p(): McPalette {
    return this.s.themePalette();
  }

  private saveName(): void {
    this.s.setCustomPlayerName(this.player.id ?? '', this.player.name ?? '', this.nameDraft);
    this.getUIContext().getPromptAction().showToast({ message: t('已保存叫法', 'Display name saved') });
    this.onClose();
  }

  private resetName(): void {
    this.s.clearCustomPlayerName(this.player.id ?? '', this.player.name ?? '');
    this.getUIContext().getPromptAction().showToast({ message: t('已恢复默认叫法', 'Default name restored') });
    this.onClose();
  }

  build() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text(t('自定义叫法', 'Custom display name'))
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().ink)
          .layoutWeight(1)
        Text(t('取消', 'Cancel'))
          .fontSize(12)
          .fontColor(this.p().muted)
          .padding({ left: 8, right: 8, top: 6, bottom: 6 })
          .onClick(() => {
            this.onClose();
          })
        Text(t('保存', 'Save'))
          .fontSize(12)
          .fontColor(this.p().onAccent)
          .padding({ left: 14, right: 14, top: 6, bottom: 6 })
          .backgroundColor(this.p().accent)
          .borderRadius(12)
          .onClick(() => {
            this.saveName();
          })
      }
      .width('100%')
      Text(`${t('原英文名', 'English name')} · ${this.player.name ?? ''}`)
        .fontSize(10)
        .fontColor(this.p().muted)
        .width('100%')
      TextInput({ text: this.nameDraft, placeholder: t('输入显示名称', 'Enter display name') })
        .height(42)
        .fontSize(14)
        .maxLength(24)
        .backgroundColor(this.p().cardSoft)
        .onChange((value: string) => {
          this.nameDraft = value;
        })
      Text(t('仅保存在本机，中英文界面都会使用该叫法；留空保存会恢复默认名称。',
        'Saved locally and used in both Chinese and English UI; save empty to restore the default name.'))
        .fontSize(9)
        .fontColor(this.p().muted)
        .width('100%')
      if (this.s.customNameFor(this.player.id ?? '', this.player.name ?? '').length > 0) {
        Text(t('恢复默认叫法', 'Use default name'))
          .fontSize(10)
          .fontColor(this.p().accent)
          .padding({ top: 2, bottom: 2 })
          .onClick(() => {
            this.resetName();
          })
      }
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 8, bottom: 14 })
  }
}
