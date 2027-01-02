import { AppStore, store } from '../../model/Store';
import { t } from '../../common/I18n';
import { McPalette } from '../../common/Theme';
import { McButton } from '../../common/McButton';
import { McCard } from '../../common/McCard';
import { McSectionHeader, McSliderRow, McSwitchRow } from '../../common/McSettingRows';
import { McVisualTokens, visualTokens } from '../../common/VisualTokens';
import { pushNotice } from '../../service/Notify';
import { stopLiveView } from '../../service/LiveView';

@ComponentV2
export struct SettingsNotifyPage {
  @Local s: AppStore = store();

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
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

  build() {
    Column({ space: this.tk().sectionGap }) {
      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({ title: t('通知开关', 'Notification switches'), desc: '' })
          McSwitchRow({
            label: t('主队赛程写入系统日历提醒', 'Home fixtures in system calendar'),
            desc: t('同步主队赛程到系统日历并设置开球提醒，需要日历权限',
              'Syncs home fixtures to the system calendar with kick-off reminders; needs calendar permission'),
            rowValue: this.s.notifyMatch,
            onChanged: (value: boolean) => {
              this.s.notifyMatch = value;
              this.s.saveSettings();
            },
          })
          McSwitchRow({
            label: t('比分变化通知', 'Score change alerts'),
            desc: t('应用在前台刷新时，主队比分或比赛状态变化会发送通知',
              'When refreshing in the foreground, alerts on home-team score or status changes'),
            rowValue: this.s.notifyScore,
            onChanged: (value: boolean) => {
              this.s.notifyScore = value;
              this.s.saveSettings();
            },
          })
          McSwitchRow({
            label: t('新闻推送', 'News alerts'),
            desc: t('应用在前台刷新时，发现新的主队动态会发送通知',
              'When refreshing in the foreground, alerts on new home-team stories'),
            rowValue: this.s.notifyNews,
            onChanged: (value: boolean) => {
              this.s.notifyNews = value;
              this.s.saveSettings();
            },
          })
          McSwitchRow({
            label: t('比赛实况窗', 'Live match Live View'),
            desc: t('主队比赛进行中在状态栏/锁屏展示比分（需先开通实况窗服务权益）',
              'Shows live score on status bar/lock screen while the home team plays (Live View service rights required)'),
            rowValue: this.s.notifyLiveView,
            onChanged: (value: boolean) => {
              this.s.notifyLiveView = value;
              this.s.saveSettings();
              if (!value) {
                stopLiveView();
              }
            },
          })
        }
        .width('100%')
      }

      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({
            title: t('免打扰', 'Quiet hours'),
            desc: `${this.s.quietStart}:00 - ${this.s.quietEnd}:00 · ${t('仅对应用内通知生效，不影响系统日历提醒',
              'Only affects in-app notifications, not system calendar reminders')}`,
          })
          McSliderRow({
            label: t('开始', 'Start'),
            sliderValue: this.s.quietStart,
            minValue: 0,
            maxValue: 23,
            sliderStep: 1,
            valueText: `${this.s.quietStart}:00`,
            onChanged: (value: number) => {
              this.s.quietStart = Math.round(value);
              this.s.saveSettingsLazy();
            },
          })
          McSliderRow({
            label: t('结束', 'End'),
            sliderValue: this.s.quietEnd,
            minValue: 0,
            maxValue: 23,
            sliderStep: 1,
            valueText: `${this.s.quietEnd}:00`,
            onChanged: (value: number) => {
              this.s.quietEnd = Math.round(value);
              this.s.saveSettingsLazy();
            },
          })
        }
        .width('100%')
      }

      McCard() {
        Row({ space: 8 }) {
          McButton({
            label: t('发送测试通知', 'Send test'),
            kind: 'ghost',
            btnHeight: this.tk().inputHeight,
            onTap: () => {
              this.testNotice();
            },
          })
          Text(t('通知权限需在系统弹窗中允许', 'Allow the system prompt'))
            .fontSize(this.tk().caption)
            .fontColor(this.p().muted)
            .layoutWeight(1)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding({ bottom: 12 + this.s.contentBottom })
  }
}
