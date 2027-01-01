import { McLiveSummary, McMatch, McNewsItem, McStandingRow } from '../../model/Types';

export interface ProviderLeague {
  key: string;
  slug: string;
}

export interface FixtureFetchResult {
  ok: boolean;
  patches: Record<string, McMatch>;
}

export interface StandingsFetchResult {
  rows: McStandingRow[];
}

export interface MatchProvider {
  readonly id: string;

  fetchFixtures(league: ProviderLeague): Promise<FixtureFetchResult>;

  fetchStandings(league: ProviderLeague, existingCount: number): Promise<StandingsFetchResult>;

  fetchNews(homeId: string, leagueKey: string, leagueSlug: string, limit: number): Promise<McNewsItem[]>;

  fetchSummary(league: ProviderLeague, eventId: string): Promise<McLiveSummary>;

  abort(): void;
}
