import { uiMaterial } from '@kit.ArkUI';
import { AppStore, store } from '../../model/Store';
import { t } from '../../common/I18n';
import { McPalette } from '../../common/Theme';
import { immersiveMaterial } from '../../common/Immersive';
import { McButton } from '../../common/McButton';
import { pushNotice } from '../../service/Notify';
import { stopLiveView } from '../../service/LiveView';

@ComponentV2
export struct SettingsNotifyPage {
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private mat(): uiMaterial.ImmersiveMaterial {
    return immersiveMaterial(this.s.imStyle, false, false);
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

  build() {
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
      this.switchRow(t('比赛实况窗', 'Live match Live View'),
        t('主队比赛进行中在状态栏/锁屏展示比分（需先开通实况窗服务权益）',
          'Shows live score on status bar/lock screen while the home team plays (Live View service rights required)'),
        this.s.notifyLiveView, (value: boolean) => {
          this.s.notifyLiveView = value;
          this.s.saveSettings();
          if (!value) {
            stopLiveView();
          }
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
}
