import { formBindingData, FormExtensionAbility, formProvider } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN: number = 0xFF00;
const TAG: string = 'EntryFormAbility';

export default class EntryFormAbility extends FormExtensionAbility {
  private readCardData(): Record<string, string> {
    const out: Record<string, string> = {
      'home': 'MatchdaySiu',
      'away': '',
      'score': 'VS',
      'meta': '',
      'matchId': '',
    };
    try {
      const prefs = preferences.getPreferencesSync(this.context, { name: 'matchday' });
      const raw = prefs.getSync('card_cache', '') as string;
      if (raw.length > 0) {
        const map = JSON.parse(raw) as Record<string, string>;
        out['home'] = map['home'] ?? out['home'];
        out['away'] = map['away'] ?? out['away'];
        out['score'] = map['score'] ?? out['score'];
        out['meta'] = map['meta'] ?? out['meta'];
        out['matchId'] = map['matchId'] ?? out['matchId'];
      }
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'read card cache failed');
    }
    return out;
  }

  onAddForm(want: Want): formBindingData.FormBindingData {
    return formBindingData.createFormBindingData(this.readCardData());
  }

  onUpdateForm(formId: string): void {
    const data = formBindingData.createFormBindingData(this.readCardData());
    formProvider.updateForm(formId, data).catch((error: BusinessError) => {
      hilog.warn(DOMAIN, TAG, 'update form failed %{public}s', error.message);
    });
  }

  onFormEvent(formId: string, message: string): void {
    this.onUpdateForm(formId);
  }
}
