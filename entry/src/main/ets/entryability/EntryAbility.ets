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
import { systemShare } from '@kit.ShareKit';
import { store } from '../model/Store';
import { stopLiveView } from '../service/LiveView';
import { extractHttpUrl } from '../service/Stream';
import { MODULES } from '../model/StoreConfig';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  private decodeSafe(text: string): string {
    try {
      return decodeURIComponent(text);
    } catch (error) {
      return text;
    }
  }

  private queryParam(uri: string, key: string): string {
    const q = uri.indexOf('?');
    if (q < 0) {
      return '';
    }
    const parts = uri.substring(q + 1).split('&');
    for (let i = 0; i < parts.length; i++) {
      const pair = parts[i];
      const eq = pair.indexOf('=');
      const name = eq >= 0 ? pair.substring(0, eq) : pair;
      if (name === key) {
        return eq >= 0 ? pair.substring(eq + 1) : '';
      }
    }
    return '';
  }

  private applySharedText(want: Want): void {
    systemShare.getSharedData(want).then((data: systemShare.SharedData) => {
      const records = data.getRecords();
      for (let i = 0; i < records.length; i++) {
        const record = records[i];
        const url = extractHttpUrl(record.content ?? '');
        if (url.length > 0) {
          const title = record.title ?? '';
          store().pendingStreamTitle = title.length > 0 && title !== url ? title : '';
          store().pendingStreamUrl = url;
          return;
        }
      }
    }).catch((error: BusinessError) => {
      hilog.warn(DOMAIN, 'testTag', 'shared data parse failed: %{public}s', error.message);
    });
  }

  private handleDeepLink(want: Want): void {
    if (want.action === 'ohos.want.action.sendData') {
      this.applySharedText(want);
      return;
    }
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
    if (!uri.startsWith('matchdaysiu://')) {
      return;
    }
    const body = uri.substring('matchdaysiu://'.length);
    const qIndex = body.indexOf('?');
    let path = qIndex >= 0 ? body.substring(0, qIndex) : body;
    if (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    if (path === 'stream' || path.startsWith('stream/')) {
      const url = this.decodeSafe(this.queryParam(uri, 'url'));
      if (url.startsWith('http')) {
        store().pendingStreamTitle = '';
        store().pendingStreamUrl = url;
      }
      return;
    }
    if (path.startsWith('tab/')) {
      const target = path.substring(4);
      if (MODULES.indexOf(target) >= 0) {
        store().module = target;
      }
      return;
    }
    let entityKind = '';
    let entityId = '';
    if (path === 'explore' || path === 'player' || path === 'club' || path === 'coach') {
      entityKind = path === 'explore' ? this.decodeSafe(this.queryParam(uri, 'kind')) : path;
      entityId = this.decodeSafe(this.queryParam(uri, 'id'));
    } else if (path.startsWith('player/') || path.startsWith('club/')
      || path.startsWith('coach/') || path.startsWith('explore/')) {
      const slash = path.indexOf('/');
      entityKind = path.substring(0, slash);
      const rest = path.substring(slash + 1);
      if (entityKind === 'explore') {
        const sub = rest.indexOf('/');
        if (sub > 0) {
          entityKind = rest.substring(0, sub);
          entityId = decodeURIComponent(rest.substring(sub + 1));
        } else {
          entityId = decodeURIComponent(rest);
        }
      } else {
        entityId = decodeURIComponent(rest);
      }
    }
    if (entityKind.length > 0) {
      if (entityKind === 'players') {
        entityKind = 'player';
      } else if (entityKind === 'clubs') {
        entityKind = 'club';
      } else if (entityKind === 'coaches') {
        entityKind = 'coach';
      }
      if ((entityKind === 'player' || entityKind === 'club' || entityKind === 'coach') && entityId.length > 0) {
        store().pendingExploreKind = entityKind;
        store().pendingExploreId = entityId;
        store().module = 'explore';
      }
      return;
    }
    if (path.startsWith('match')) {
      let rest = path.startsWith('match/') ? path.substring(6) : '';
      if (rest.length === 0) {
        rest = this.decodeSafe(this.queryParam(uri, 'id'));
      }
      if (rest.length === 0) {
        return;
      }
      store().pendingMatchId = this.decodeSafe(rest);
      store().module = 'fixtures';
    }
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
    store().flushPendingSettings();
  }
}