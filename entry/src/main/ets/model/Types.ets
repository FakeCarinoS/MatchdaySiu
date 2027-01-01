export interface McCounts {
  total?: number;
  finished?: number;
  upcoming?: number;
  confirmed_time?: number;
  barcelona?: number;
  watch_big6?: number;
}

export interface McCompetition {
  key?: string;
  name?: string;
  full_name?: string;
  accent?: string;
  logo_path?: string;
}

export interface McNamed {
  name?: string;
  name_en?: string;
}

export interface McTeamRef extends McNamed {
  team_id?: string;
  id?: string;
  name?: string;
  name_en?: string;
  abbr?: string;
  color?: string;
  logo_path?: string;
  league?: string;
  rank?: number;
  gp?: number;
  w?: number;
  d?: number;
  l?: number;
  gf?: number;
  ga?: number;
  gd?: number;
  pts?: number;
}

export interface McStandingRow extends McNamed {
  rank?: number;
  team_id?: string;
  name?: string;
  name_en?: string;
  abbr?: string;
  color?: string;
  logo_path?: string;
  gp?: number;
  w?: number;
  d?: number;
  l?: number;
  gf?: number;
  ga?: number;
  gd?: number;
  pts?: number;
}

export interface McSide extends McTeamRef {
}

export interface McEvent {
  id?: string;
  kind?: string;
  minute?: string;
  side?: string;
  player?: string;
  player_id?: string;
  assist?: string;
  assist_id?: string;
  score_after?: string;
  raw_type?: string;
}

export interface McMatch {
  id?: string;
  event_id?: string;
  competition?: string;
  competition_name?: string;
  start_utc?: string;
  date_cst?: string;
  time_cst?: string;
  month_cst?: string;
  weekday_cst?: number;
  time_confirmed?: boolean;
  is_past?: boolean;
  match_status?: string;
  home_score?: number;
  away_score?: number;
  home_winner?: boolean;
  away_winner?: boolean;
  score_text?: string;
  source_detail?: string;
  venue?: string;
  home?: McSide;
  away?: McSide;
  is_big6_derby?: boolean;
  watch_big6?: boolean;
  tags?: string[];
  timeline?: McEvent[];
}

export interface McSnapshot {
  generator_version?: string;
  generated_at_utc?: string;
  generated_at_cst?: string;
  generated_local?: string;
  season?: string;
  default_home_id?: string;
  league_order?: string[];
  competitions?: Record<string, McCompetition>;
  standings?: Record<string, McStandingRow[]>;
  home_teams?: McTeamRef[];
  matches?: McMatch[];
  counts?: McCounts;
  big6_ids?: string[];
  months?: string[];
  month_counts?: Record<string, number>;
  total_matches?: number;
}

export interface McTimelineFile {
  version?: number;
  matches?: Record<string, McEvent[]>;
}

export interface McPlayer {
  id?: string;
  name?: string;
  jersey?: string;
  age?: number;
  position?: string;
  position_name?: string;
  foot?: string;
  photo_id?: string;
  appearances?: number;
  goals?: number;
  assists?: number;
  starts?: number;
  slot?: string;
  slot_name?: string;
  slot_code?: string;
  slot_minutes?: number;
  slot_starts?: number;
  slot_minutes_est?: boolean;
  x?: number;
  y?: number;
  came_on?: boolean;
}

export interface McLastMeta {
  event_id?: string;
  comp_key?: string;
  comp_name?: string;
  date_cst?: string;
  home_name?: string;
  away_name?: string;
  home_score?: number;
  away_score?: number;
  formation?: string;
  is_home?: boolean;
  opponent?: string;
  score?: string;
}

export interface McLastMatch {
  meta?: McLastMeta;
  formation?: string;
  starters?: McPlayer[];
  subs?: McPlayer[];
}

export interface McSquadTeam {
  id?: string;
  name?: string;
  league?: string;
  common_formation?: string;
  common_matches?: number;
  common_starters?: McPlayer[];
  last_match?: McLastMatch;
}

export interface McSquadsFile {
  teams?: Record<string, McSquadTeam>;
}

export interface McClubCoach {
  id?: string;
  name?: string;
  since?: string;
}

export interface McClubProfile {
  name?: string;
  official_name?: string;
  short_name?: string;
  abbreviation?: string;
  country?: string;
  city?: string;
  address?: string;
  stadium?: string;
  capacity?: number;
  website?: string;
  colors?: string[];
  market_value?: number;
  coach?: McClubCoach;
  squad?: McClubSquadInfo;
  league_name?: string;
}

export interface McClubSquadInfo {
  size?: number;
  averageAge?: number;
  foreigners?: number;
  nationalTeamPlayers?: number;
  domesticPlayers?: number;
  averageMarketValue?: number;
}

export interface McHonor {
  title?: string;
  count?: number;
  years?: string[];
}

export interface McClubTeam {
  name?: string;
  profile?: McClubProfile;
  honors?: McHonor[];
}

export interface McClubFile {
  teams?: Record<string, McClubTeam>;
}

export interface McTransfer {
  direction?: string;
  player?: string;
  player_id?: string;
  image?: string;
  position?: string;
  age?: number;
  market_value?: number;
  other_club?: string;
  date?: string;
  type?: string;
  fee?: number;
}

export interface McTransferTeam {
  name?: string;
  transfers?: McTransfer[];
}

export interface McTransfersFile {
  teams?: Record<string, McTransferTeam>;
}

export interface McMarketPlayer {
  value?: number;
  tm_id?: string;
  tm_name?: string;
  tm_club?: string;
  tm_position?: string;
  image?: string;
}

export interface McMarketClub {
  id?: string;
  name?: string;
  squad?: number;
}

export interface McMarketFile {
  clubs?: Record<string, McMarketClub>;
  players?: Record<string, McMarketPlayer>;
  source?: string;
  generated_at_local?: string;
}

export interface McCardEntry {
  yellow?: number;
  red?: number;
}

export interface McCardsFile {
  teams?: Record<string, Record<string, McCardEntry>>;
}

export interface McLeader {
  id?: string;
  name?: string;
  jersey?: string;
  position_name?: string;
  value?: number;
  market?: number;
  photo_id?: string;
}

export interface McTeamStanding {
  comp?: string;
  name?: string;
  rank?: number;
  pts?: number;
  gp?: number;
  w?: number;
  d?: number;
  l?: number;
  gf?: number;
  ga?: number;
  gd?: number;
  teams?: number;
  gf90?: number;
  ga90?: number;
  winRate?: number;
  avg?: McTeamAverage;
}

export interface McTeamAverage {
  gf90?: number;
  ga90?: number;
  winRate?: number;
  pts?: number;
}

export interface McTeamStats {
  name?: string;
  league?: string;
  standings?: Record<string, McTeamStanding>;
  leaders?: Record<string, McLeader[]>;
}

export interface McTeamStatsFile {
  teams?: Record<string, McTeamStats>;
}

export interface McNewsItem {
  id?: number;
  headline?: string;
  description?: string;
  published?: string;
  type?: string;
  label?: string;
  url?: string;
  byline?: string;
}

export interface McTeamNews {
  name?: string;
  header?: string;
  items?: McNewsItem[];
  updated_at?: string;
}

export interface McNewsFile {
  teams?: Record<string, McTeamNews>;
}

export interface McPhotosFile {
  photos?: Record<string, string>;
}

export interface McNameEntry {
  name?: string;
  short?: string;
}

export interface McNamesFile {
  players?: Record<string, McNameEntry>;
  aliases?: Record<string, string>;
}

export interface McZhNamesFile {
  players?: Record<string, string>;
  aliases?: Record<string, string>;
  coaches?: Record<string, string>;
  clubs?: Record<string, string>;
  countries?: Record<string, string>;
  stadiums?: Record<string, string>;
}

export interface CustomNameOverride {
  display: string;
  updatedAt: number;
  source?: string;
  aliasKey?: string;
}

export interface CustomNameOverrides {
  version: number;
  byId: Record<string, CustomNameOverride>;
  byAlias: Record<string, CustomNameOverride>;
}

export interface McCustomNameView {
  id: string;
  aliasKey: string;
  display: string;
  source: string;
  updatedAt: number;
}

export interface MacTeamRow {
  id: string;
  name: string;
  nameEn: string;
  abbr: string;
  league: string;
  rank: number;
  pts: number;
}

export interface McLiveCache {
  at?: string;
  at_ms?: number;
  provider?: string;
  matches?: Record<string, McMatch>;
  standings?: Record<string, McStandingRow[]>;
  news?: McNewsItem[];
}

export interface McCacheEntry {
  key: string;
  label: string;
  size: number;
}

export interface McStreamLink {
  url: string;
  title: string;
  addedAt: number;
}

export interface McExplorePlayer {
  id: string;
  rawName: string;
  name: string;
  subName: string;
  clubId: string;
  clubName: string;
  league: string;
  position: string;
  positionGroup: string;
  value: number;
  image: string;
  photoId: string;
  hasSeason: boolean;
  jersey: string;
  age: number;
  foot: string;
  appearances: number;
  goals: number;
  assists: number;
  starts: number;
  slotName: string;
}

export interface McExploreCoach {
  id: string;
  rawName: string;
  name: string;
  subName: string;
  clubId: string;
  clubName: string;
  league: string;
  since: string;
  clubValue: number;
}

export interface McExploreClub {
  id: string;
  name: string;
  rawName: string;
  officialName: string;
  league: string;
  city: string;
  country: string;
  stadium: string;
  marketValue: number;
  avgAge: number;
  squadSize: number;
  logo: string;
}

export interface McExploreRecent {
  kind: string;
  id: string;
}

export interface McExploreNav {
  kind: string;
  id: string;
}

export interface McLiveSummary {
  ok: boolean;
  state?: string;
  detail?: string;
  clock?: string;
  home_score?: number;
  away_score?: number;
  home_winner?: boolean;
  away_winner?: boolean;
  events?: McEvent[];
  home_id?: string;
  away_id?: string;
}

export interface McLiveDetail {
  event_id: string;
  comp: string;
  state: string;
  detail: string;
  clock: string;
  home_score: number;
  away_score: number;
  home_winner: boolean;
  away_winner: boolean;
  events: McEvent[];
  updated_ms: number;
  final_ms: number;
  retrying: boolean;
  error: string;
}

export interface McFeedManifest {
  version?: string;
  generated_at_utc?: string;
  generated_at_cst?: string;
  snapshot?: string;
  sha256?: string;
  size?: number;
  note?: string;
}

export interface McFeedSnapshot {
  version?: string;
  generated_at_utc?: string;
  generated_at_cst?: string;
  matches?: Record<string, McMatch>;
  standings?: Record<string, McStandingRow[]>;
  timelines?: Record<string, McEvent[]>;
}

export interface McCareerSeason {
  season?: string;
  club?: string;
  club_id?: string;
  appearances?: number;
  goals?: number;
  assists?: number;
  yellow?: number;
  red?: number;
  value?: number;
  value_date?: string;
  is_current?: boolean;
}

export interface McCareerPlayer {
  name?: string;
  seasons?: McCareerSeason[];
  source?: string;
}

export interface McCareerFile {
  generated_at?: string;
  source?: string;
  players?: Record<string, McCareerPlayer>;
}

export interface McRadarAxis {
  key: string;
  label: string;
  value: number;
  raw: string;
}

export interface McRadarData {
  axes: McRadarAxis[];
  note: string;
  accent: string;
}

export interface McWeatherInfo {
  temp: number;
  rain: number;
  wind: number;
  code: number;
  time: string;
}