import { uiMaterial } from '@kit.ArkUI';
import { AppStore, store } from '../../model/Store';
import { t } from '../../common/I18n';
import { McPalette } from '../../common/Theme';
import { immersiveMaterial } from '../../common/Immersive';
import { refreshLive, testLiveSource } from '../../service/Live';
import { checkDailyFeed } from '../../service/DataFeed';
import { McChip } from '../../common/McChip';
import { McButton } from '../../common/McButton';

@ComponentV2
export struct SettingsLivePage {
  @Local s: AppStore = store();
  @Local testState: string = '';

  private p(): McPalette {
    return this.s.themePalette();
  }

  private mat(): uiMaterial.ImmersiveMaterial {
    return immersiveMaterial(this.s.imStyle, false, false);
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  @Builder
  sectionTitle(title: string, desc: string) {
    Column({ space: 3 }) {
      Text(title)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.p().ink)
      if (desc.length > 0) {
        Text(desc)
          .fontSize(10)
          .fontColor(this.p().muted)
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }

  @Builder
  inputRow(label: string, value: string, hint: string, onChanged: (text: string) => void) {
    Row({ space: 8 }) {
      Text(label)
        .fontSize(11)
        .fontColor(this.p().inkSoft)
        .width(78)
      TextInput({ text: value, placeholder: hint })
        .height(36)
        .fontSize(12)
        .layoutWeight(1)
        .backgroundColor(this.p().cardSoft)
        .onChange(onChanged)
    }
    .width('100%')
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
      this.switchRow(t('启动时自动更新', 'Update on launch'),
        t('仅在前台启动/手动刷新时请求数据，失败自动保留内嵌快照', 'Requests data on foreground launch or manual refresh; falls back to the snapshot on failure'),
        this.s.netRefresh, (value: boolean) => {
          this.s.netRefresh = value;
          this.s.saveSettings();
        })
      this.sectionTitle(t('数据源', 'Source'),
        t('切换数据源会清除实时缓存；自动与镜像优先会在失败时切换候选地址',
          'Switching clears the live cache; auto and mirror-first fall back to the other candidate'))
      Row({ space: 8 }) {
        McChip({
          label: t('自动降级', 'Auto fallback'),
          active: this.s.provider === 'auto',
          onTap: () => {
            this.s.switchProvider('auto');
          },
        })
        McChip({
          label: t('仅 ESPN', 'ESPN only'),
          active: this.s.provider === 'espn',
          onTap: () => {
            this.s.switchProvider('espn');
          },
        })
        McChip({
          label: t('镜像优先', 'Mirror first'),
          active: this.s.provider === 'mirror',
          onTap: () => {
            this.s.switchProvider('mirror');
          },
        })
      }
      .width('100%')
      if (this.s.provider !== 'espn') {
        this.inputRow(
          this.s.provider === 'mirror' ? t('镜像根地址', 'Mirror root') : t('备用镜像根地址', 'Fallback mirror root'),
          this.s.mirror,
          'https://your-mirror.example.com',
          (value: string) => {
            this.s.mirror = value;
            this.s.saveSettings();
          })
      }
      Row({ space: 8 }) {
        McButton({
          label: t('测试连接', 'Test connection'),
          kind: 'ghost',
          onTap: () => {
            this.testState = t('测试中…', 'Testing…');
            testLiveSource().then((result: string) => {
              this.testState = result === 'ok' ? t('连接成功', 'Connection OK') : t('连接失败', 'Connection failed');
              this.toast(this.testState);
            });
          },
        })
        Text(this.testState.length > 0 ? this.testState : t('使用当前数据源检查一次积分榜接口', 'Check one standings request with the current source'))
          .fontSize(10)
          .fontColor(this.p().muted)
          .layoutWeight(1)
      }
      .width('100%')
      Row({ space: 8 }) {
        Text(t('刷新间隔', 'Interval'))
          .fontSize(11)
          .fontColor(this.p().inkSoft)
        Slider({ value: this.s.refreshMinutes, min: 5, max: 60, step: 5 })
          .layoutWeight(1)
          .systemMaterial(this.mat())
          .selectedColor(this.p().accent)
          .onChange((value: number) => {
            this.s.refreshMinutes = Math.round(value);
            this.s.saveSettings();
          })
        Text(`${this.s.refreshMinutes}${t(' 分钟', ' min')}`)
          .fontSize(10)
          .fontColor(this.p().muted)
      }
      .width('100%')
      Text(this.s.dataStampText())
        .fontSize(9)
        .fontColor(this.p().muted)
        .width('100%')
      Row({ space: 8 }) {
        McButton({
          label: this.s.refreshing ? t('更新中…', 'Updating…') : t('立即刷新', 'Refresh now'),
          btnEnabled: !this.s.refreshing,
          onTap: () => {
            refreshLive(true);
          },
        })
        Text(this.s.liveNote.length > 0 ? this.s.liveNote : t('使用内嵌快照', 'Bundled snapshot'))
          .fontSize(10)
          .fontColor(this.p().muted)
          .layoutWeight(1)
      }
      .width('100%')

      this.sectionTitle(t('每日快照更新', 'Daily snapshot update'),
        t('每天首次启动自动检查公开快照，失败静默保留当前数据；也可在此手动检查并查看结果',
          'Checks the public snapshot once per day on first launch; failures stay silent and keep current data'))
      Row({ space: 8 }) {
        McButton({
          label: this.s.feedState === 'checking' ? t('检查中…', 'Checking…') : t('检查快照', 'Check snapshot'),
          btnEnabled: this.s.feedState !== 'checking',
          kind: 'ghost',
          onTap: () => {
            checkDailyFeed(false, true).then((result: string) => {
              this.toast(this.s.feedMessage);
            });
          },
        })
        Text(this.s.feedMessage.length > 0 ? this.s.feedMessage : this.s.feedStampText())
          .fontSize(10)
          .fontColor(this.p().muted)
          .layoutWeight(1)
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      Text(this.s.feedStampText())
        .fontSize(9)
        .fontColor(this.p().muted)
        .width('100%')
      Text(this.s.fxNote())
        .fontSize(9)
        .fontColor(this.p().muted)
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
