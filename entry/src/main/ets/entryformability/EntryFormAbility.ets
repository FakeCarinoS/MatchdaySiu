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
      'bg': '#F1F3F5',
      'card': '#FFFFFF',
      'ink': '#182431',
      'inkSoft': '#4E5969',
      'muted': '#8A9199',
      'line': '#E6E8EB',
      'accent': '#0A59F7',
      'accentSoft': '#E8F0FE',
      'onAccent': '#FFFFFF',
      'dark': '0',
    };
    try {
      const prefs = preferences.getPreferencesSync(this.context, { name: 'matchday' });
      const raw = prefs.getSync('card_cache', '') as string;
      if (raw.length > 0) {
        const map = JSON.parse(raw) as Record<string, string>;
        const keys: string[] = ['home', 'away', 'score', 'meta', 'matchId', 'bg', 'card', 'ink', 'inkSoft',
          'muted', 'line', 'accent', 'accentSoft', 'onAccent', 'dark'];
        for (let i = 0; i < keys.length; i++) {
          const key = keys[i];
          const value = map[key];
          if (value !== undefined && value.length > 0) {
            out[key] = value;
          }
        }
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
