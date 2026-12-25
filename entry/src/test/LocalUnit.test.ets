import { describe, expect, it } from '@ohos/hypium';
import { icsAlarm, icsDayAfter, icsEscape, icsFold, icsParse, icsPlus, icsStamp } from '../main/ets/service/IcsFormat';

export default function localUnitTest(): void {
  describe('IcsFormatTest', () => {
    it('escapes special characters', 0, () => {
      expect(icsEscape('a;b,c\\d\ne')).assertEqual('a\\;b\\,c\\\\d\\ne');
    });

    it('formats UTC timestamp', 0, () => {
      expect(icsStamp(Date.UTC(2026, 11, 24, 13, 5, 9))).assertEqual('20261224T130509Z');
    });

    it('parses and adds hours', 0, () => {
      expect(icsParse('20261224T130000Z')).assertEqual(Date.UTC(2026, 11, 24, 13, 0, 0));
      expect(icsParse('bad')).assertEqual(0);
      expect(icsPlus('20261224T130000Z', 2)).assertEqual('20261224T150000Z');
    });

    it('computes the next day across month end', 0, () => {
      expect(icsDayAfter('20261231')).assertEqual('20270101');
      expect(icsDayAfter('202612')).assertEqual('202612');
    });

    it('skips alarms for past matches', 0, () => {
      expect(icsAlarm('20200101T000000Z')).assertEqual('');
      expect(icsAlarm('')).assertEqual('');
    });

    it('folds long lines with continuation space', 0, () => {
      const short = 'SUMMARY:short';
      expect(icsFold(short)).assertEqual(short);
      const long = `SUMMARY:${'x'.repeat(200)}`;
      const folded = icsFold(long);
      expect(folded.length > long.length).assertTrue();
      expect(folded.includes('\r\n ')).assertTrue();
    });
  });
}
