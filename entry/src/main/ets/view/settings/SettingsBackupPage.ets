import { BusinessError, pasteboard } from '@kit.BasicServicesKit';
import { AppStore, store } from '../../model/Store';
import { t } from '../../common/I18n';
import { McPalette } from '../../common/Theme';
import { McButton } from '../../common/McButton';
import { McCard } from '../../common/McCard';
import { McImportResult } from '../../model/SettingsCodec';

@ComponentV2
export struct SettingsBackupPage {
  @Local s: AppStore = store();
  @Local draft: string = '';
  @Local feedback: string = '';
  @Local feedbackKind: string = 'info';

  private p(): McPalette {
    return this.s.themePalette();
  }

  aboutToAppear(): void {
    this.draft = this.s.exportPortableText();
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private errorText(error: string): string {
    if (error === 'empty') {
      return t('配置文本为空', 'Configuration text is empty');
    }
    if (error === 'invalid_json') {
      return t('不是有效的 JSON 文本', 'Not valid JSON text');
    }
    if (error === 'wrong_kind') {
      return t('不是 MatchdaySiu 配置文本', 'Not a MatchdaySiu configuration');
    }
    if (error === 'unsupported_version') {
      return t('配置版本过新，请更新应用后再导入', 'Configuration version is newer than this app');
    }
    if (error === 'apply_failed') {
      return t('应用配置时出错', 'Failed to apply configuration');
    }
    if (error === 'invalid_format') {
      return t('配置格式不完整', 'Configuration format is incomplete');
    }
    return error;
  }

  private copyExport(): void {
    if (this.draft.length === 0) {
      this.draft = this.s.exportPortableText();
    }
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.draft);
    pasteboard.getSystemPasteboard().setData(data).then(() => {
      this.feedbackKind = 'ok';
      this.feedback = t('已复制到剪贴板，可粘贴到另一台设备导入',
        'Copied to clipboard; paste on another device to import');
      this.toast(this.feedback);
    }).catch((error: BusinessError) => {
      this.feedbackKind = 'error';
      this.feedback = t('写入剪贴板失败', 'Failed to write clipboard');
    });
  }

  private regenerate(): void {
    this.draft = this.s.exportPortableText();
    this.feedbackKind = 'info';
    this.feedback = t('已生成当前可移植配置文本', 'Generated the current portable configuration');
  }

  private applyImport(result: McImportResult): void {
    if (!result.ok) {
      this.feedbackKind = 'error';
      this.feedback = this.errorText(result.error);
      this.toast(this.feedback);
      return;
    }
    const ignoredPart = result.ignored.length > 0
      ? t(`，忽略 ${result.ignored.length} 项`, `, ignored ${result.ignored.length}`) : '';
    const adjustedPart = result.adjusted.length > 0
      ? t(`，修正 ${result.adjusted.length} 项`, `, adjusted ${result.adjusted.length}`) : '';
    this.feedbackKind = 'ok';
    this.feedback = `${t('已应用', 'Applied')} ${result.applied} ${t('项设置', 'settings')}${adjustedPart}${ignoredPart}`;
    this.toast(this.feedback);
  }

  private importDraft(): void {
    const result = this.s.importPortableText(this.draft);
    this.applyImport(result);
  }

  private async importClipboard(): Promise<void> {
    try {
      const data = await pasteboard.getSystemPasteboard().getData();
      const text = data.getPrimaryText();
      if (text.length === 0) {
        this.feedbackKind = 'error';
        this.feedback = t('剪贴板中没有文本', 'No text in clipboard');
        return;
      }
      this.draft = text;
      const result = this.s.importPortableText(text);
      this.applyImport(result);
    } catch (error) {
      this.feedbackKind = 'error';
      this.feedback = t('读取剪贴板失败', 'Failed to read clipboard');
    }
  }

  private feedbackColor(): string {
    if (this.feedbackKind === 'error') {
      return this.p().danger;
    }
    if (this.feedbackKind === 'ok') {
      return this.p().success;
    }
    return this.p().muted;
  }

  @Builder
  explainCard() {
    McCard() {
      Column({ space: 6 }) {
        Text(t('配置备份与恢复', 'Backup & restore'))
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.p().ink)
        Text(t('导出外观、布局、通知与数据偏好等可移植设置。不包含缓存、已读记录、收藏、搜索历史、自定义名称、直播链接、个人资料、头像、壁纸文件与快照数据。',
          'Exports portable appearance, layout, notification and data preferences. Cache, read state, saves, search history, custom names, stream links, profile, avatar, wallpaper files and snapshots are excluded.'))
          .fontSize(10)
          .fontColor(this.p().muted)
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
  }

  @Builder
  editorCard() {
    McCard() {
      Column({ space: 10 }) {
        Text(t('可移植配置文本', 'Portable configuration text'))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.p().ink)
          .width('100%')
        TextArea({ text: this.draft, placeholder: t('在此粘贴配置文本或点击导出生成', 'Paste configuration text here or tap Export') })
          .height(180)
          .fontSize(11)
          .backgroundColor(this.p().cardSoft)
          .borderRadius(12)
          .onChange((value: string) => {
            this.draft = value;
          })
        Row({ space: 8 }) {
          McButton({
            label: t('生成导出文本', 'Generate export'),
            kind: 'ghost',
            onTap: () => {
              this.regenerate();
            },
          })
          McButton({
            label: t('复制导出文本', 'Copy export'),
            onTap: () => {
              this.copyExport();
            },
          })
        }
        .width('100%')
        Row({ space: 8 }) {
          McButton({
            label: t('导入文本区', 'Import text'),
            onTap: () => {
              this.importDraft();
            },
          })
          PasteButton({ icon: PasteIconStyle.LINES, text: PasteDescription.PASTE })
            .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            .onClick((event: ClickEvent, result: PasteButtonOnClickResult) => {
              if (result === PasteButtonOnClickResult.SUCCESS) {
                this.importClipboard();
                return;
              }
              this.feedbackKind = 'error';
              this.feedback = t('读取剪贴板失败', 'Failed to read clipboard');
            })
        }
        .width('100%')
        if (this.feedback.length > 0) {
          Text(this.feedback)
            .fontSize(10)
            .fontColor(this.feedbackColor())
            .width('100%')
        }
      }
      .width('100%')
    }
  }

  build() {
    Column({ space: 10 }) {
      this.explainCard()
      this.editorCard()
    }
    .width('100%')
    .padding({ bottom: 12 + this.s.contentBottom })
  }
}
