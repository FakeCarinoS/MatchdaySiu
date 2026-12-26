import { liveViewManager } from '@kit.LiveViewKit';
import { Want, WantAgent, wantAgent } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppStore } from '../model/Store';
import { McMatch } from '../model/Types';
import { compLabel, t, teamName } from '../common/I18n';

const DOMAIN: number = 0xB0000;
const LIVE_VIEW_ID: number = 10001;

let activeView: liveViewManager.LiveView | undefined = undefined;
let activeKey: string = '';

function findLiveHomeMatch(s: AppStore): McMatch | undefined {
  const list = s.homeMatches;
  for (let i = 0; i < list.length; i++) {
    if (s.matchIsLive(list[i])) {
      return list[i];
    }
  }
  return undefined;
}

async function buildClickAction(matchId: string): Promise<WantAgent> {
  const target: Want = {
    bundleName: 'com.fctools.matchday',
    abilityName: 'EntryAbility',
    parameters: {
      targetPage: 'fixtures',
      matchId: matchId,
    },
  };
  const info: wantAgent.WantAgentInfo = {
    wants: [target],
    actionType: wantAgent.OperationType.START_ABILITIES,
    requestCode: 0,
    actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG],
  };
  return await wantAgent.getWantAgent(info);
}

async function buildScoreView(s: AppStore, m: McMatch): Promise<liveViewManager.LiveView> {
  const home = teamName(m.home);
  const away = teamName(m.away);
  const comp = compLabel(m.competition ?? '');
  const homeId = m.home?.id ?? '';
  const awayId = m.away?.id ?? '';
  const clickAction = await buildClickAction(m.id ?? m.event_id ?? '');
  const homeScore = `${m.home_score ?? 0}`;
  const awayScore = `${m.away_score ?? 0}`;
  return {
    id: LIVE_VIEW_ID,
    event: 'SCORE',
    isMute: false,
    liveViewData: {
      primary: {
        title: t('比赛进行中', 'Match live'),
        content: [
          { text: home, textColor: '#FF0A59F7' },
          { text: ` ${homeScore} - ${awayScore} ` },
          { text: away, textColor: '#FF0A59F7' },
          { text: ' | ' },
          { text: comp, textColor: '#FF0A59F7' },
        ],
        keepTime: 0,
        clickAction: clickAction,
        layoutData: {
          layoutType: liveViewManager.LayoutType.LAYOUT_TYPE_SCORE,
          hostName: home,
          hostIcon: homeId.length > 0 ? `logos_small/${homeId}.png` : '',
          hostScore: homeScore,
          guestName: away,
          guestIcon: awayId.length > 0 ? `logos_small/${awayId}.png` : '',
          guestScore: awayScore,
          competitionDesc: [
            { text: '●', textColor: '#FFFF0000' },
            { text: `${t('进行中', 'LIVE')} · ${comp}` },
          ],
          competitionTime: m.time_cst ?? '',
          isHorizontalLineDisplayed: true,
        },
      },
    },
  };
}

export async function stopLiveView(): Promise<void> {
  if (activeView === undefined) {
    return;
  }
  try {
    await liveViewManager.stopLiveView(activeView);
  } catch (error) {
    const err = error as BusinessError;
    hilog.warn(DOMAIN, 'liveview', 'stopLiveView failed %{public}d %{public}s', err.code, err.message);
  }
  activeView = undefined;
  activeKey = '';
}

export async function syncLiveView(s: AppStore): Promise<void> {
  const match = findLiveHomeMatch(s);
  if (!s.notifyLiveView || match === undefined) {
    await stopLiveView();
    return;
  }
  const matchId = match.id ?? match.event_id ?? '';
  const key = `${matchId}|${match.score_text ?? ''}|${match.match_status ?? ''}|${s.resolvedLang()}`;
  if (activeView !== undefined && activeKey === key) {
    return;
  }
  let enabled = false;
  try {
    enabled = await liveViewManager.isLiveViewEnabled();
  } catch (error) {
    const err = error as BusinessError;
    hilog.warn(DOMAIN, 'liveview', 'isLiveViewEnabled failed %{public}d %{public}s', err.code, err.message);
    return;
  }
  if (!enabled) {
    return;
  }
  try {
    const next = await buildScoreView(s, match);
    if (activeView === undefined) {
      await liveViewManager.startLiveView(next);
    } else {
      await liveViewManager.updateLiveView(next);
    }
    activeView = next;
    activeKey = key;
  } catch (error) {
    const err = error as BusinessError;
    hilog.warn(DOMAIN, 'liveview', 'syncLiveView failed %{public}d %{public}s', err.code, err.message);
    activeView = undefined;
    activeKey = '';
  }
}
