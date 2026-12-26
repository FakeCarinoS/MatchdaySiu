/*
 * Copyright (c) 2026 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { applyBarStyle } from '../common/Window';
import { preferences } from '@kit.ArkData';
import { store } from '../model/Store';
import { stopLiveView } from '../service/LiveView';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  private handleDeepLink(want: Want): void {
    const params = want.parameters;
    if (params !== undefined) {
      const target = params['targetPage'];
      if (typeof target === 'string' && target === 'fixtures') {
        store().module = 'fixtures';
        const mid = params['matchId'];
        if (typeof mid === 'string' && mid.length > 0) {
          store().pendingMatchId = mid;
        }
        return;
      }
    }
    const uri = want.uri ?? '';
    if (!uri.startsWith('matchdaysiu://match')) {
      return;
    }
    let rest = uri.substring('matchdaysiu://match'.length);
    if (rest.startsWith('/')) {
      rest = rest.substring(1);
    }
    if (rest.startsWith('?id=')) {
      rest = rest.substring(4);
    }
    if (rest.indexOf('?') >= 0) {
      rest = rest.substring(0, rest.indexOf('?'));
    }
    if (rest.length === 0) {
      return;
    }
    store().pendingMatchId = decodeURIComponent(rest);
    store().module = 'fixtures';
  }

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.handleDeepLink(want);
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
  }

  private restoreFontScale(): void {
    const ctx = this.context;
    preferences.getPreferences(ctx, 'matchday').then((prefs) => {
      return prefs.get('settings', '{}');
    }).then((raw) => {
      const text = raw as string;
      if (text.length === 0) {
        store().applyFontScale();
        return;
      }
      const map = JSON.parse(text) as Record<string, string | number | boolean>;
      const value = map['fontScale'];
      const scale = typeof value === 'number' ? value : Number.parseFloat(`${value}`);
      store().fontScale = Number.isNaN(scale) ? 1 : Math.min(1.2, Math.max(0.9, scale));
      store().applyFontScale();
    }).catch(() => {
      store().applyFontScale();
    });
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.handleDeepLink(want);
  }

  onDestroy(): void {
    stopLiveView();
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    windowStage.getMainWindow().then((win: window.Window) => {
      applyBarStyle(win, false);
    }).catch((error: BusinessError) => {
      hilog.warn(DOMAIN, 'testTag', 'immersive setup failed: %{public}s', error.message);
    });

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
      this.restoreFontScale();
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}