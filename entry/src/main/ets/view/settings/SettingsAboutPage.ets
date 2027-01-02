import { AppStore, store } from '../../model/Store';
import { t } from '../../common/I18n';
import { McPalette } from '../../common/Theme';
import { McCard } from '../../common/McCard';
import { McSectionHeader } from '../../common/McSettingRows';
import { McVisualTokens, visualTokens } from '../../common/VisualTokens';
import {
  APP_AUTHOR,
  APP_BUILD,
  APP_DESIGN_PROJECT,
  APP_DESIGN_URL,
  APP_DESIGNER,
  APP_ISSUES_URL,
  APP_LICENSE,
  APP_LICENSE_URL,
  APP_NAME,
  APP_RELEASES_URL,
  APP_REPO_URL,
  APP_VERSION,
} from '../../common/AppInfo';

@ComponentV2
export struct SettingsAboutPage {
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

  private openUrl(url: string): void {
    const ctx = this.s.context();
    if (ctx === undefined) {
      return;
    }
    ctx.openLink(url).catch(() => {
      this.toast(t('无法打开链接', 'Cannot open link'));
    });
  }

  @Builder
  aboutRow(label: string, value: string) {
    Row({ space: 8 }) {
      Text(label)
        .fontSize(this.tk().small)
        .fontColor(this.p().muted)
      Blank()
      Text(value)
        .fontSize(this.tk().small)
        .fontColor(this.p().ink)
        .textAlign(TextAlign.End)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .constraintSize({ minHeight: this.tk().rowMinHeight })
  }

  @Builder
  aboutLink(label: string, value: string, url: string) {
    Column({ space: 2 }) {
      Text(label)
        .fontSize(this.tk().small)
        .fontColor(this.p().muted)
      Text(value)
        .fontSize(this.tk().small)
        .fontColor(this.p().accent)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .copyOption(CopyOptions.LocalDevice)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: this.tk().rowPaddingY, bottom: this.tk().rowPaddingY })
    .onClick(() => {
      this.openUrl(url);
    })
  }

  build() {
    Column({ space: this.tk().sectionGap }) {
      McCard() {
        Column({ space: 8 }) {
          Row({ space: 10 }) {
            Image($rawfile(this.s.logoPath(this.s.homeId)))
              .sourceSize({ width: 120, height: 120 })
              .width(48)
              .height(48)
              .objectFit(ImageFit.Contain)
            Column({ space: 2 }) {
              Text(APP_NAME)
                .fontSize(this.tk().sectionTitle)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.p().ink)
              Text(`${t('HarmonyOS 原生版', 'HarmonyOS native')} · ${t('足球赛程与主队中心', 'football fixtures & club hub')}`)
                .fontSize(this.tk().caption)
                .fontColor(this.p().inkSoft)
              Text(`v${APP_VERSION} (${APP_BUILD})`)
                .fontSize(this.tk().caption)
                .fontColor(this.p().muted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          Divider()
            .color(this.s.edgeColor())
            .strokeWidth(1)
          this.aboutRow(t('版本', 'Version'), `v${APP_VERSION} · build ${APP_BUILD}`)
          this.aboutRow(t('数据快照', 'Snapshot'),
            `${this.s.snapshot.generator_version ?? ''} · ${this.s.snapshot.season ?? ''}`)
          this.aboutRow(t('生成时间', 'Generated'), `${this.s.snapshot.generated_local ?? ''} (UTC+8)`)
          this.aboutRow(t('赛程总数', 'Total fixtures'), `${this.s.snapshot.total_matches ?? 0}`)
          this.aboutRow(t('数据来源', 'Data source'), 'ESPN')
          this.aboutRow(t('开源协议', 'License'), APP_LICENSE)
          Row() {
            Text(t('查看许可证全文 ›', 'View license ›'))
              .fontSize(this.tk().small)
              .fontColor(this.p().accent)
              .copyOption(CopyOptions.LocalDevice)
              .onClick(() => {
                this.openUrl(APP_LICENSE_URL);
              })
          }
          .width('100%')
        }
        .width('100%')
      }

      McCard() {
        Column({ space: 6 }) {
          McSectionHeader({ title: t('项目信息', 'Project'), desc: '' })
          this.aboutRow(t('作者', 'Author'), APP_AUTHOR)
          this.aboutLink(t('界面与交互设计参考', 'UI & interaction design reference'),
            `${APP_DESIGNER} · ${APP_DESIGN_PROJECT}`, APP_DESIGN_URL)
          this.aboutLink(t('项目地址', 'Repository'), APP_REPO_URL, APP_REPO_URL)
          this.aboutLink(t('问题反馈', 'Issues'), APP_ISSUES_URL, APP_ISSUES_URL)
          this.aboutLink(t('检查更新', 'Releases'), APP_RELEASES_URL, APP_RELEASES_URL)
        }
        .width('100%')
      }

      McCard() {
        Column({ space: 6 }) {
          McSectionHeader({ title: t('数据与声明', 'Data & disclaimer'), desc: '' })
          Text(t('内嵌数据为 2026/27 赛季编译期快照，联网更新通过 ESPN 公开接口获取，结果仅保存在本机沙箱。',
            'Bundled data is a 2026/27 season snapshot; live updates use public ESPN endpoints and stay in local storage.'))
            .fontSize(this.tk().caption)
            .fontColor(this.p().inkSoft)
          Text(t('球队名称、队徽、联赛标志、球员照片与新闻内容版权归 ESPN、各俱乐部、联赛及相关权利人所有，本应用仅用于学习与个人使用。',
            'Team names, crests, league logos, player photos and news remain the property of ESPN, clubs, leagues and their rights holders. This app is for learning and personal use only.'))
            .fontSize(this.tk().caption)
            .fontColor(this.p().muted)
          Text(t('界面与交互设计参考自 HyperPML 的 MatchdaySiuuu（HTML 版），感谢原作者的工作。',
            'UI and interaction design are inspired by MatchdaySiuuu (HTML version) by HyperPML. Many thanks to the original author.'))
            .fontSize(this.tk().caption)
            .fontColor(this.p().muted)
          Text(t('本应用为学习与个人使用项目，数据可能随赛季更新而变化。',
            'A learning and personal-use project; data may change as the season progresses.'))
            .fontSize(this.tk().caption)
            .fontColor(this.p().muted)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding({ bottom: 12 + this.s.contentBottom })
  }
}
