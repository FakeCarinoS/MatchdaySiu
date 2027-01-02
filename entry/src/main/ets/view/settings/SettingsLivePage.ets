import { AppStore, store } from '../../model/Store';
import { t } from '../../common/I18n';
import { McPalette } from '../../common/Theme';
import { refreshLive, testLiveSource } from '../../service/Live';
import { checkDailyFeed } from '../../service/DataFeed';
import { McChip } from '../../common/McChip';
import { McButton } from '../../common/McButton';
import { McCard } from '../../common/McCard';
import { McInputRow, McSectionHeader, McSliderRow, McSwitchRow } from '../../common/McSettingRows';
import { McVisualTokens, visualTokens } from '../../common/VisualTokens';

@ComponentV2
export struct SettingsLivePage {
  @Local s: AppStore = store();
  @Local testState: string = '';

  private p(): McPalette {
    return this.s.themePalette();
  }

  private tk(): McVisualTokens {
    return visualTokens(this.s.density, this.s.lineHeightScale, this.s.fontScale);
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  build() {
    Column({ space: this.tk().sectionGap }) {
      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({ title: t('联网更新', 'Network updates'), desc: '' })
          McSwitchRow({
            label: t('启动时自动更新', 'Update on launch'),
            desc: t('仅在前台启动/手动刷新时请求数据，失败自动保留内嵌快照',
              'Requests data on foreground launch or manual refresh; falls back to the snapshot on failure'),
            rowValue: this.s.netRefresh,
            onChanged: (value: boolean) => {
              this.s.netRefresh = value;
              this.s.saveSettings();
            },
          })
          McSliderRow({
            label: t('刷新间隔', 'Interval'),
            sliderValue: this.s.refreshMinutes,
            minValue: 5,
            maxValue: 60,
            sliderStep: 5,
            valueText: `${this.s.refreshMinutes}${t(' 分钟', ' min')}`,
            onChanged: (value: number) => {
              this.s.refreshMinutes = Math.round(value);
              this.s.saveSettingsLazy();
            },
          })
          McSectionHeader({
            title: t('数据源', 'Source'),
            desc: t('切换数据源会清除实时缓存；自动与镜像优先会在失败时切换候选地址',
              'Switching clears the live cache; auto and mirror-first fall back to the other candidate'),
          })
          Row({ space: 8 }) {
            McChip({
              label: t('自动降级', 'Auto fallback'),
              active: this.s.provider === 'auto',
              compactMode: true,
              onTap: () => {
                this.s.switchProvider('auto');
              },
            })
            McChip({
              label: t('仅 ESPN', 'ESPN only'),
              active: this.s.provider === 'espn',
              compactMode: true,
              onTap: () => {
                this.s.switchProvider('espn');
              },
            })
            McChip({
              label: t('镜像优先', 'Mirror first'),
              active: this.s.provider === 'mirror',
              compactMode: true,
              onTap: () => {
                this.s.switchProvider('mirror');
              },
            })
          }
          .width('100%')
          if (this.s.provider !== 'espn') {
            McInputRow({
              label: this.s.provider === 'mirror' ? t('镜像根地址', 'Mirror root') : t('备用镜像根地址', 'Fallback mirror root'),
              inputValue: this.s.mirror,
              hint: 'https://your-mirror.example.com',
              onChanged: (value: string) => {
                this.s.mirror = value;
                this.s.saveSettingsLazy();
              },
            })
          }
          McInputRow({
            label: t('代理地址', 'Proxy'),
            inputValue: this.s.proxy,
            hint: t('可选，如 http://127.0.0.1:7890', 'Optional, e.g. http://127.0.0.1:7890'),
              onChanged: (value: string) => {
                this.s.proxy = value;
                this.s.saveSettingsLazy();
              },
          })
          Row({ space: 8 }) {
            McButton({
              label: t('测试连接', 'Test connection'),
              kind: 'ghost',
              btnHeight: this.tk().inputHeight,
              onTap: () => {
                this.testState = t('测试中…', 'Testing…');
                testLiveSource().then((result: string) => {
                  this.testState = result === 'ok' ? t('连接成功', 'Connection OK') : t('连接失败', 'Connection failed');
                  this.toast(this.testState);
                });
              },
            })
            Text(this.testState.length > 0 ? this.testState : t('使用当前数据源检查一次积分榜接口', 'Check one standings request with the current source'))
              .fontSize(this.tk().caption)
              .fontColor(this.p().muted)
              .layoutWeight(1)
          }
          .width('100%')
          Text(this.s.dataStampText())
            .fontSize(this.tk().tiny)
            .fontColor(this.p().muted)
            .width('100%')
          Row({ space: 8 }) {
            McButton({
              label: this.s.refreshing ? t('更新中…', 'Updating…') : t('立即刷新', 'Refresh now'),
              btnEnabled: !this.s.refreshing,
              btnHeight: this.tk().inputHeight,
              onTap: () => {
                refreshLive(true);
              },
            })
            Text(this.s.liveNote.length > 0 ? this.s.liveNote : t('使用内嵌快照', 'Bundled snapshot'))
              .fontSize(this.tk().caption)
              .fontColor(this.p().muted)
              .layoutWeight(1)
          }
          .width('100%')
        }
        .width('100%')
      }

      McCard() {
        Column({ space: this.tk().sectionGap }) {
          McSectionHeader({
            title: t('每日快照更新', 'Daily snapshot update'),
            desc: t('每天首次启动自动检查公开快照，失败静默保留当前数据；也可在此手动检查并查看结果',
              'Checks the public snapshot once per day on first launch; failures stay silent and keep current data'),
          })
          Row({ space: 8 }) {
            McButton({
              label: this.s.feedState === 'checking' ? t('检查中…', 'Checking…') : t('检查快照', 'Check snapshot'),
              btnEnabled: this.s.feedState !== 'checking',
              kind: 'ghost',
              btnHeight: this.tk().inputHeight,
              onTap: () => {
                checkDailyFeed(false, true).then((result: string) => {
                  this.toast(this.s.feedMessage);
                });
              },
            })
            Text(this.s.feedMessage.length > 0 ? this.s.feedMessage : this.s.feedStampText())
              .fontSize(this.tk().caption)
              .fontColor(this.p().muted)
              .layoutWeight(1)
              .maxLines(3)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          Text(this.s.feedStampText())
            .fontSize(this.tk().tiny)
            .fontColor(this.p().muted)
            .width('100%')
          Text(this.s.fxNote())
            .fontSize(this.tk().tiny)
            .fontColor(this.p().muted)
            .width('100%')
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding({ bottom: 12 + this.s.contentBottom })
  }
}
