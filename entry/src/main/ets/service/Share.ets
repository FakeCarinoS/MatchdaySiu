import { common } from '@kit.AbilityKit';
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
import { AppStore } from '../model/Store';
import { McMatch } from '../model/Types';
import { compLabel, t, teamName } from '../common/I18n';

export function matchShareText(s: AppStore, m: McMatch): string {
  const home = teamName(m.home);
  const away = teamName(m.away);
  const comp = compLabel(m.competition ?? '');
  const when = `${m.date_cst ?? ''} ${m.time_cst ?? ''}`.trim();
  let status = '';
  if (s.matchIsLive(m)) {
    status = t('进行中', 'LIVE');
  } else if (s.matchIsFinal(m)) {
    status = t('已结束', 'FT');
  } else {
    status = (m.time_confirmed ?? false) ? t('已确认', 'Confirmed') : t('时间待定', 'TBD');
  }
  const score = (m.is_past ?? false) || s.matchIsLive(m) ? ` ${m.score_text ?? ''}` : ' vs ';
  return `${comp} · ${home}${score}${away}\n${when} · ${status}\nMatchdaySiu`;
}

export async function sharePlainText(s: AppStore, text: string): Promise<void> {
  const ctx = s.context();
  if (ctx === undefined) {
    return;
  }
  const data: systemShare.SharedData = new systemShare.SharedData({
    utd: utd.UniformDataType.PLAIN_TEXT,
    content: text,
  });
  const controller: systemShare.ShareController = new systemShare.ShareController(data);
  await controller.show(ctx as common.UIAbilityContext, {
    anchor: {
      windowOffset: { x: 0, y: 0 },
      size: { width: 0, height: 0 },
    },
  });
}
