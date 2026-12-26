import { describe, expect, it } from '@ohos/hypium';
import { icsAlarm, icsDayAfter, icsEscape, icsFold, icsParse, icsPlus, icsStamp } from '../main/ets/service/IcsFormat';
import {
  cleanCustomDisplay,
  customNameFor,
  listCustomNames,
  nameKey,
  playerNameFrom,
  putCustomName,
  removeCustomName,
} from '../main/ets/model/NameCatalog';
import { CustomNameOverrides, McNamesFile, McZhNamesFile } from '../main/ets/model/Types';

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

  describe('NameCatalogTest', () => {
    it('normalizes accents and punctuation', 0, () => {
      expect(nameKey('Pedro González-López')).assertEqual('pedro gonzalez lopez');
      expect(nameKey('  O\'Neil.  ')).assertEqual('o neil');
    });

    it('sanitizes custom display names', 0, () => {
      expect(cleanCustomDisplay('  a\nb\tc  ')).assertEqual('a b c');
      expect(cleanCustomDisplay('123456789012345678901234567890')).assertEqual('123456789012345678901234');
    });

    it('prefers id override then alias override', 0, () => {
      const empty: CustomNameOverrides = { version: 1, byId: {}, byAlias: {} };
      const withId = putCustomName(empty, 'p1', 'Pedro González', '佩德罗', 100);
      expect(customNameFor(withId, 'p1', 'Pedro González')).assertEqual('佩德罗');
      expect(customNameFor(withId, '', 'pedro gonzalez')).assertEqual('佩德罗');
      expect(customNameFor(withId, 'p2', 'Other')).assertEqual('');
      const removed = removeCustomName(withId, 'p1', 'Pedro González');
      expect(customNameFor(removed, 'p1', 'Pedro González')).assertEqual('');
      expect(listCustomNames(withId).length).assertEqual(1);
    });

    it('resolves player names with fallback chain', 0, () => {
      const overrides: CustomNameOverrides = { version: 1, byId: {}, byAlias: {} };
      const names: McNamesFile = { players: {}, aliases: {} };
      const zh: McZhNamesFile = { players: { 'p1': '佩德里' }, aliases: {}, coaches: {}, clubs: {} };
      expect(playerNameFrom('p1', 'Pedri', overrides, names, zh, true)).assertEqual('佩德里');
      expect(playerNameFrom('p1', 'Pedri', overrides, names, zh, false)).assertEqual('Pedri');
      const custom = putCustomName(overrides, 'p1', 'Pedri', '小佩', 1);
      expect(playerNameFrom('p1', 'Pedri', custom, names, zh, false)).assertEqual('小佩');
    });
  });
}
